import CoreGraphics
import Foundation
import Testing
@testable import eyezen

@MainActor
@Suite("Notch island")
struct IslandTests {
    /// What a 14-inch MacBook Pro reports: 1728 × 1117 points, a 185-point notch, 32-point menu bar.
    private let screen = CGRect(x: 0, y: 0, width: 1728, height: 1117)
    private let topLeft = CGRect(x: 0, y: 1085, width: 771, height: 32)
    private let topRight = CGRect(x: 956, y: 1085, width: 772, height: 32)

    private var layout: IslandLayout {
        IslandLayout(notch: NotchGeometry.notch(screenFrame: screen, safeAreaTop: 32, topLeft: topLeft, topRight: topRight)!,
                     hasNotch: true)
    }

    @Test func findsTheNotchBetweenTheTwoMenuBarAreas() {
        let notch = NotchGeometry.notch(screenFrame: screen, safeAreaTop: 32, topLeft: topLeft, topRight: topRight)
        #expect(notch == CGRect(x: 771, y: 1085, width: 185, height: 32))
    }

    @Test func noNotchWithoutASafeAreaOrBothAreas() {
        #expect(NotchGeometry.notch(screenFrame: screen, safeAreaTop: 0, topLeft: topLeft, topRight: topRight) == nil)
        #expect(NotchGeometry.notch(screenFrame: screen, safeAreaTop: 32, topLeft: nil, topRight: topRight) == nil)
        #expect(NotchGeometry.notch(screenFrame: screen, safeAreaTop: 32, topLeft: topRight, topRight: topLeft) == nil)
    }

    @Test func handlesABuiltInDisplayThatIsntTheMainOne() {
        // The MacBook to the right of an external display, areas reported relative to its own origin.
        let secondary = CGRect(x: 2560, y: 0, width: 1728, height: 1117)
        let notch = NotchGeometry.notch(screenFrame: secondary, safeAreaTop: 32, topLeft: topLeft, topRight: topRight)
        #expect(notch == CGRect(x: 2560 + 771, y: 1085, width: 185, height: 32))

        // The same display with areas in global coordinates.
        let global = NotchGeometry.notch(screenFrame: secondary, safeAreaTop: 32,
                                         topLeft: topLeft.offsetBy(dx: 2560, dy: 0), topRight: topRight.offsetBy(dx: 2560, dy: 0))
        #expect(global == notch)
    }

    @Test func stripSitsAtTheTopCentreOfDisplaysWithoutANotch() {
        let display = CGRect(x: 0, y: 0, width: 2560, height: 1440)
        let strip = NotchGeometry.strip(screenFrame: display, menuBarHeight: 25)
        #expect(strip == CGRect(x: 1180, y: 1415, width: 200, height: 25))
        #expect(NotchGeometry.strip(screenFrame: display, menuBarHeight: 0).height == 24)
    }

    @Test func pillHangsFromTheTopOfTheScreenCentredOnTheNotch() {
        let collapsed = layout.pillRect(expanded: false, ears: false)
        #expect(collapsed == layout.notch)

        let withEars = layout.pillRect(expanded: false, ears: true)
        #expect(withEars.width == 185 + 2 * IslandLayout.earWidth)
        #expect(withEars.midX == layout.notch.midX)
        #expect(withEars.maxY == 1117)

        let open = layout.pillRect(expanded: true, ears: true)
        #expect(open.size == CGSize(width: IslandLayout.expandedWidth, height: 32 + IslandLayout.expandedBodyHeight))
        #expect(open.midX == layout.notch.midX)
        #expect(open.maxY == 1117)
        #expect(open.contains(layout.notch))
    }

    @Test func panelHoldsTheOpenPillAndItsShadow() {
        let panel = layout.panelFrame
        let open = layout.pillRect(expanded: true, ears: true)
        #expect(panel.contains(open))
        #expect(panel.maxY == 1117)
        #expect(panel.midX == layout.notch.midX)
        #expect(panel.width == open.width + 2 * IslandLayout.shadowPadding)
    }

    @Test func onlyTheNotchOpensTheIsland() {
        let notch = layout.notch
        let decide = { (point: CGPoint) in IslandHover.decide(pointer: point, layout: layout, expanded: false) }

        #expect(decide(CGPoint(x: notch.midX, y: notch.midY)).inside)
        // The very top row of the screen counts.
        #expect(decide(CGPoint(x: notch.midX, y: 1117)).inside)
        // Over an ear: that's a menu bar item, so it doesn't open the island.
        #expect(!decide(CGPoint(x: notch.minX - 20, y: notch.midY)).inside)
        // Just below the notch doesn't either.
        #expect(!decide(CGPoint(x: notch.midX, y: notch.minY - 4)).inside)
        // Collapsed, the window never takes clicks.
        #expect(!decide(CGPoint(x: notch.midX, y: notch.midY)).acceptsMouse)
    }

    @Test func openIslandTakesClicksOnlyOnThePill() {
        let open = layout.pillRect(expanded: true, ears: true)
        let decide = { (point: CGPoint) in IslandHover.decide(pointer: point, layout: layout, expanded: true) }

        let onPill = decide(CGPoint(x: open.midX, y: open.minY + 10))
        #expect(onPill.inside && onPill.acceptsMouse)

        // In the panel's shadow margin, below the pill: clicks fall through and the island starts to close.
        let inShadow = decide(CGPoint(x: open.midX, y: open.minY - 12))
        #expect(!inShadow.inside && !inShadow.acceptsMouse)

        // Beside the pill, still inside the panel.
        let beside = decide(CGPoint(x: open.maxX + 10, y: open.midY))
        #expect(!beside.inside && !beside.acceptsMouse)
    }

    @Test func notchSettingsDefaultOnAndPersist() {
        let defaults = UserDefaults(suiteName: "eyezen.tests.island")!
        defaults.removePersistentDomain(forName: "eyezen.tests.island")
        let prefs = Preferences(defaults: defaults)
        #expect(prefs.notchIslandEnabled)
        #expect(prefs.notchIslandEars)
        #expect(!prefs.notchIslandWithoutNotch)

        prefs.notchIslandEars = false
        prefs.notchIslandWithoutNotch = true
        let reloaded = Preferences(defaults: defaults)
        #expect(!reloaded.notchIslandEars)
        #expect(reloaded.notchIslandWithoutNotch)

        reloaded.resetToDefaults()
        #expect(reloaded.notchIslandEars)
        #expect(!reloaded.notchIslandWithoutNotch)
    }
}
