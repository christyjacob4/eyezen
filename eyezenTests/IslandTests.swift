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

    @Test func closedPillIsTheNotchWithTheBadgeOnTheLeftOnly() {
        let collapsed = layout.pillRect(expanded: false, ears: false)
        #expect(collapsed == layout.notch)
        #expect(layout.collapsedOffset(ears: false) == 0)

        let withBadge = layout.pillRect(expanded: false, ears: true)
        #expect(withBadge.width == 185 + IslandLayout.earWidth)
        #expect(withBadge.minX == layout.notch.minX - IslandLayout.earWidth)
        // Nothing right of the notch: that's where the status items are.
        #expect(withBadge.maxX == layout.notch.maxX)
        #expect(withBadge.maxY == 1117)
        // The view draws it by shifting the centred pill left by this much.
        #expect(withBadge.midX == layout.notch.midX + layout.collapsedOffset(ears: true))
    }

    @Test func openPillHangsFromTheTopOfTheScreenCentredOnTheNotch() {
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

    @Test func onlyTheBadgeRespondsOnTheClosedIsland() {
        let notch = layout.notch
        let decide = { (point: CGPoint, ears: Bool) in
            IslandHover.decide(pointer: point, layout: layout, expanded: false, ears: ears)
        }

        // Over the badge, all the way to its outer edge, and on the very top row.
        #expect(decide(CGPoint(x: notch.minX - 20, y: notch.midY), true).inside)
        #expect(decide(CGPoint(x: notch.minX - IslandLayout.earWidth + 1, y: notch.midY), true).inside)
        #expect(decide(CGPoint(x: notch.minX - 20, y: 1117), true).inside)
        // Passing over the notch itself doesn't open it while the badge is there.
        #expect(!decide(CGPoint(x: notch.midX, y: notch.midY), true).inside)
        // Past the badge, or right of the notch, is the menu bar.
        #expect(!decide(CGPoint(x: notch.minX - IslandLayout.earWidth - 10, y: notch.midY), true).inside)
        #expect(!decide(CGPoint(x: notch.maxX + 20, y: notch.midY), true).inside)
        // Just below the badge doesn't open it.
        #expect(!decide(CGPoint(x: notch.minX - 20, y: notch.minY - 4), true).inside)

        // With no badge (the timer is off), the notch opens it instead.
        #expect(decide(CGPoint(x: notch.midX, y: notch.midY), false).inside)
        #expect(!decide(CGPoint(x: notch.minX - 20, y: notch.midY), false).inside)

        // Closed, the window takes the click that opens it on the badge, and nowhere else.
        #expect(decide(CGPoint(x: notch.minX - 20, y: notch.midY), true).acceptsMouse)
        #expect(!decide(CGPoint(x: notch.midX, y: notch.midY), true).acceptsMouse)
        #expect(!decide(CGPoint(x: notch.maxX + 20, y: notch.midY), true).acceptsMouse)
        #expect(decide(CGPoint(x: notch.midX, y: notch.midY), false).acceptsMouse)
    }

    @Test func openIslandTakesClicksOnlyOnThePill() {
        let open = layout.pillRect(expanded: true, ears: true)
        let decide = { (point: CGPoint) in IslandHover.decide(pointer: point, layout: layout, expanded: true, ears: true) }

        let onPill = decide(CGPoint(x: open.midX, y: open.minY + 10))
        #expect(onPill.inside && onPill.acceptsMouse)

        // In the panel's shadow margin, below the pill: clicks fall through and the island starts to close.
        let inShadow = decide(CGPoint(x: open.midX, y: open.minY - 12))
        #expect(!inShadow.inside && !inShadow.acceptsMouse)

        // Beside the pill, still inside the panel.
        let beside = decide(CGPoint(x: open.maxX + 10, y: open.midY))
        #expect(!beside.inside && !beside.acceptsMouse)
    }

    @Test func badgeShowsOnlyWhileTheTimerIsOn() {
        #expect(IslandState.earsVisible(setting: true, phase: .focus))
        #expect(!IslandState.earsVisible(setting: true, phase: .idle))
        #expect(!IslandState.earsVisible(setting: false, phase: .focus))
    }

    @Test func badgeStartsQuietAndWarmsUpAsTheBreakNears() {
        let tone = { (remaining: TimeInterval) in
            BadgeTone.make(phase: .focus, paused: false, remaining: remaining, duration: 1200)
        }
        // Plenty of time: faint green, all through the first half.
        #expect(tone(1200) == BadgeTone(hue: .focus(warmth: 0), opacity: BadgeTone.quiet))
        #expect(tone(600) == BadgeTone(hue: .focus(warmth: 0), opacity: BadgeTone.quiet))
        // Three quarters in: halfway to amber, still faint.
        #expect(tone(300).hue == .focus(warmth: 0.5))
        #expect(tone(300).opacity < 0.6)
        // The last minute brightens it; at zero it's amber at full strength.
        #expect(tone(30).opacity > BadgeTone.quiet && tone(30).opacity < BadgeTone.bright)
        #expect(tone(0) == BadgeTone(hue: .focus(warmth: 1), opacity: BadgeTone.bright))
    }

    @Test func badgeIsGreyWhilePausedAndTealOnABreak() {
        #expect(BadgeTone.make(phase: .focus, paused: true, remaining: 30, duration: 1200).hue == .paused)
        #expect(BadgeTone.make(phase: .rest(.micro), paused: false, remaining: 10, duration: 20).hue == .rest)
    }

    @Test func notchSettingsDefaultOnAndPersist() {
        let defaults = UserDefaults(suiteName: "eyezen.tests.island")!
        defaults.removePersistentDomain(forName: "eyezen.tests.island")
        let prefs = Preferences(defaults: defaults)
        #expect(prefs.notchIslandEnabled)
        #expect(prefs.timerPlacement == .notch)
        #expect(!prefs.notchIslandWithoutNotch)

        prefs.timerPlacement = .menuBar
        prefs.notchIslandWithoutNotch = true
        let reloaded = Preferences(defaults: defaults)
        #expect(reloaded.timerPlacement == .menuBar)
        #expect(reloaded.notchIslandWithoutNotch)

        reloaded.resetToDefaults()
        #expect(reloaded.timerPlacement == .notch)
        #expect(!reloaded.notchIslandWithoutNotch)
    }

    @Test func theTimeShowsInOnePlaceCarriedOverFromTheOldToggles() {
        let name = "eyezen.tests.placement"
        let defaults = UserDefaults(suiteName: name)!
        defer { defaults.removePersistentDomain(forName: name) }
        // Someone who had turned the timer beside the notch off keeps it in the menu bar.
        defaults.removePersistentDomain(forName: name)
        defaults.set(false, forKey: Preferences.Key.notchIslandEars.rawValue)
        #expect(Preferences(defaults: defaults).timerPlacement == .menuBar)
        // With the island off altogether, the menu bar too.
        defaults.removePersistentDomain(forName: name)
        defaults.set(false, forKey: Preferences.Key.notchIslandEnabled.rawValue)
        #expect(Preferences(defaults: defaults).timerPlacement == .menuBar)
        // Both on (the old default): the notch.
        defaults.removePersistentDomain(forName: name)
        #expect(Preferences(defaults: defaults).timerPlacement == .notch)
    }

    @Test func theMenuBarItemStaysNextToTheSystemIcons() {
        // Never placed, or pushed far to the left where macOS hides it first: next to the system icons.
        #expect(StatusItemPosition.adjusted(nil) == StatusItemPosition.preferred)
        #expect(StatusItemPosition.adjusted(900) == StatusItemPosition.preferred)
        // Somewhere near the right edge that the person chose: left alone.
        #expect(StatusItemPosition.adjusted(300) == nil)
        #expect(StatusItemPosition.adjusted(StatusItemPosition.keepWithin) == nil)
    }
}
