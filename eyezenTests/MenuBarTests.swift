import AppKit
import CoreGraphics
import Foundation
import Testing
@testable import eyezen

@MainActor
@Suite("Menu bar item and panel")
struct MenuBarTests {
    /// A 14-inch MacBook Pro: 1728 × 1117 points with a 37-point menu bar, and Eyezen's item,
    /// 62 points wide, in its usual spot next to the system icons.
    private let screen = CGRect(x: 0, y: 0, width: 1728, height: 1117)
    private let item = CGRect(x: 1226, y: 1080, width: 62, height: 37)

    private func layout(item: CGRect? = nil, screen: CGRect? = nil) -> MenuPanelLayout {
        MenuPanelLayout(item: item ?? self.item, screen: screen ?? self.screen, menuBarHeight: 37)
    }

    // MARK: Where the panel goes

    @Test func panelDropsDownJustBelowTheMenuBarCentredUnderTheItem() {
        let layout = layout()
        #expect(layout.panelMinX + MenuPanelLayout.width / 2 == item.midX)
        #expect(layout.panelTop == screen.maxY - 37 - MenuPanelLayout.gap)
        // The panel sits in its window with room for the shadow, at the right place on screen.
        let window = layout.windowFrame(height: 480)
        let panel = layout.panel(height: 480)
        #expect(window.minX + panel.minX == layout.panelMinX)
        #expect(window.maxY - panel.minY == layout.panelTop)
        #expect(window.maxY - panel.maxY == layout.panelTop - 480)
        #expect(panel.width == MenuPanelLayout.width)
        // It grows from under the middle of the item.
        #expect(layout.anchorX == 0.5)
    }

    @Test func theWindowNeverCoversTheMenuBar() {
        // So the item underneath still takes its own clicks, to close the panel again.
        let window = layout().windowFrame(height: 480)
        #expect(window.maxY <= screen.maxY - 37)
    }

    @Test func theWindowFollowsThePanelsHeight() {
        let layout = layout()
        let short = layout.windowFrame(height: 120)
        let tall = layout.windowFrame(height: 600)
        #expect(short.maxY == tall.maxY)
        #expect(tall.height - short.height == 480)
    }

    @Test func panelStaysOnScreenNearItsEdges() {
        // An item near the right edge: the panel shifts left and grows from nearer its right end.
        let right = layout(item: CGRect(x: 1690, y: 1080, width: 30, height: 37))
        #expect(right.panelMinX + MenuPanelLayout.width == screen.maxX - MenuPanelLayout.screenMargin)
        #expect(right.anchorX > 0.8)
        // And near the left edge of a second display to the left of this one.
        let other = CGRect(x: -1440, y: 0, width: 1440, height: 900)
        let left = layout(item: CGRect(x: -1430, y: 863, width: 62, height: 37), screen: other)
        #expect(left.panelMinX == other.minX + MenuPanelLayout.screenMargin)
        #expect(left.anchorX < 0.2)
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

    // MARK: Clicks

    @Test func onlyEscClosesThePanelFromTheKeyboardAndClicksAreLeftAlone() throws {
        // A click must be told apart without asking it for a key code: that raises, and AppKit
        // then drops the click, which is how the panel's buttons once stopped working.
        let click = try #require(NSEvent.mouseEvent(with: .leftMouseDown, location: .zero, modifierFlags: [], timestamp: 0,
                                                    windowNumber: 0, context: nil, eventNumber: 0, clickCount: 1, pressure: 1))
        #expect(!StatusBarController.isEscape(click))
        let esc = try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0,
                                                context: nil, characters: "\u{1b}", charactersIgnoringModifiers: "\u{1b}",
                                                isARepeat: false, keyCode: 53))
        #expect(StatusBarController.isEscape(esc))
        let space = try #require(NSEvent.keyEvent(with: .keyDown, location: .zero, modifierFlags: [], timestamp: 0, windowNumber: 0,
                                                  context: nil, characters: " ", charactersIgnoringModifiers: " ",
                                                  isARepeat: false, keyCode: 49))
        #expect(!StatusBarController.isEscape(space))
    }

    @Test func aClickOnTheItemIsLeftToTheItem() {
        // Control Center draws the item, so its clicks reach the "click elsewhere" monitor too.
        #expect(StatusBarController.isOnItem(CGPoint(x: item.midX, y: item.midY), item: item))
        #expect(StatusBarController.isOnItem(CGPoint(x: item.minX, y: item.maxY), item: item))
        #expect(!StatusBarController.isOnItem(CGPoint(x: item.minX - 5, y: item.midY), item: item))
        #expect(!StatusBarController.isOnItem(CGPoint(x: item.midX, y: 500), item: item))
        #expect(!StatusBarController.isOnItem(CGPoint(x: item.midX, y: item.midY), item: nil))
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
