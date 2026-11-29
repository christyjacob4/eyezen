import CoreGraphics
import Foundation
import Testing
@testable import eyezen

@MainActor
@Suite("Menu bar item and island")
struct StatusBarTests {
    /// A 14-inch MacBook Pro: 1728 × 1117 points with a 37-point menu bar, and Eyezen's item,
    /// 70 points wide, in its usual spot next to the system icons.
    private let screen = CGRect(x: 0, y: 0, width: 1728, height: 1117)
    private let item = CGRect(x: 1218, y: 1080, width: 70, height: 37)

    private func layout(item: CGRect? = nil, screen: CGRect? = nil) -> StatusIslandLayout {
        StatusIslandLayout(item: item ?? self.item, screen: screen ?? self.screen, menuBarHeight: 37)
    }

    // MARK: Where the island goes

    @Test func islandHangsFromTheTopOfTheScreenCentredUnderTheItem() {
        let layout = layout()
        let window = layout.windowFrame
        #expect(window.maxY == screen.maxY)
        #expect(layout.islandMinX + StatusIslandLayout.width / 2 == item.midX)
        // The island sits in its window with room for the shadow either side.
        let island = layout.island(height: 480)
        #expect(window.minX + island.minX == layout.islandMinX)
        #expect(island.minY == 0)
        #expect(island.width == StatusIslandLayout.width)
        #expect(window.width == StatusIslandLayout.width + 2 * StatusIslandLayout.shadowPadding)
    }

    @Test func islandStaysOnScreenNearItsEdges() {
        // An item near the right edge: the island shifts left, its shoulder clear of the edge.
        let right = layout(item: CGRect(x: 1690, y: 1080, width: 30, height: 37))
        #expect(right.islandMinX + StatusIslandLayout.width
                == screen.maxX - StatusIslandLayout.screenMargin - StatusIslandLayout.shoulder)
        // And near the left edge of a second display to the left of this one.
        let other = CGRect(x: -1440, y: 0, width: 1440, height: 900)
        let left = layout(item: CGRect(x: -1430, y: 863, width: 70, height: 37), screen: other)
        #expect(left.islandMinX == other.minX + StatusIslandLayout.screenMargin + StatusIslandLayout.shoulder)
    }

    @Test func closedIslandIsAPillExactlyOverTheItem() {
        let layout = layout()
        let window = layout.windowFrame
        let itemInWindow = layout.itemInWindow
        // Window coordinates have their origin at the top left.
        #expect(window.minX + itemInWindow.minX == item.minX)
        #expect(window.maxY - itemInWindow.minY == item.maxY)
        #expect(itemInWindow.size == item.size)
        let pill = layout.pill
        #expect(pill.minX == itemInWindow.minX && pill.width == item.width)
        #expect(pill.height == StatusIslandLayout.pillHeight)
        #expect(pill.midY == itemInWindow.midY)
    }

    @Test func theItemKeepsItsPlaceInTheIslandsTopRow() {
        let layout = layout()
        let inIsland = layout.itemInIsland
        #expect(layout.islandMinX + inIsland.minX == item.minX)
        // Centred, so there's the same room for the status on one side and the buttons on the other.
        #expect(abs(inIsland.minX - (StatusIslandLayout.width - inIsland.maxX)) < 0.5)
    }

    @Test func islandNeverOutgrowsItsWindow() {
        let layout = layout()
        #expect(layout.island(height: 5000).height == StatusIslandLayout.maxHeight)
        #expect(layout.windowFrame.height == StatusIslandLayout.maxHeight + StatusIslandLayout.shadowPadding)
    }

    // MARK: The eye

    @Test func eyeIsOpenWithTheTimeLeftAsItsIris() {
        let pose = EyePose.make(phase: .focus, paused: false, remaining: 900, duration: 1200)
        #expect(pose.openness == 1)
        #expect(pose.remaining == 0.75)
        #expect(pose.tint == .plain)
        #expect(!pose.dimmed)
    }

    @Test func eyeWarmsUpInTheLastMinuteBeforeABreak() {
        #expect(EyePose.make(phase: .focus, paused: false, remaining: 61, duration: 1200).tint == .plain)
        #expect(EyePose.make(phase: .focus, paused: false, remaining: 60, duration: 1200).tint == .warning)
        // The warning wins over the rings' colour: it's the more useful thing to see.
        #expect(EyePose.make(phase: .focus, paused: false, remaining: 30, duration: 1200, ringsClosed: true).tint == .warning)
        #expect(EyePose.make(phase: .focus, paused: false, remaining: 600, duration: 1200, ringsClosed: true).tint == .rings)
    }

    @Test func eyeShutsForABreakAndDroopsWhilePaused() {
        let rest = EyePose.make(phase: .rest(.short), paused: false, remaining: 10, duration: 20)
        #expect(rest.openness == 0)
        let paused = EyePose.make(phase: .focus, paused: true, remaining: 30, duration: 1200)
        #expect(paused.openness == EyePose.pausedOpenness)
        #expect(paused.dimmed)
        // Paused in the last minute is still just paused.
        #expect(paused.tint == .plain)
    }

    @Test func eyeIsWideOpenWithAFullRingBeforeTheTimerStarts() {
        let idle = EyePose.make(phase: .idle, paused: false, remaining: 0, duration: 0)
        #expect(idle.openness == 1)
        #expect(idle.remaining == 1)
    }

    @Test func blinkingShutsTheEyeWithoutChangingTheRest() {
        let pose = EyePose.make(phase: .focus, paused: false, remaining: 900, duration: 1200)
        let blink = pose.blinking
        #expect(blink.openness < 0.1)
        #expect(blink.remaining == pose.remaining && blink.tint == pose.tint)
    }

    // MARK: Settings

    @Test func theTimeShowsInTheMenuBarUnlessTurnedOff() {
        let name = "eyezen.tests.menubar"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        defer { defaults.removePersistentDomain(forName: name) }
        let prefs = Preferences(defaults: defaults)
        #expect(prefs.menuBarShowsTime)

        prefs.menuBarShowsTime = false
        #expect(!Preferences(defaults: defaults).menuBarShowsTime)

        prefs.resetToDefaults()
        #expect(prefs.menuBarShowsTime)

        // Someone who turned the time off in an earlier version keeps it off.
        defaults.removePersistentDomain(forName: name)
        defaults.set(false, forKey: Preferences.Key.showTimeInMenuBar.rawValue)
        #expect(!Preferences(defaults: defaults).menuBarShowsTime)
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
