import AppKit
import Foundation
import Testing
@testable import eyezen

@MainActor
@Suite("Menu bar item")
struct MenuBarTests {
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

    @Test func theMenuBarGetsATemplateImageOfTheEye() {
        let pose = EyePose.make(phase: .focus, paused: false, remaining: 900, duration: 1200)
        let image = EyeImage.image(for: pose)
        // One colour, which the menu bar picks, at the size it sits beside text.
        #expect(image.isTemplate)
        #expect(image.size == EyeGlyph.size)
        // Seconds apart, the same ring step: drawn once, not every second.
        let later = EyePose.make(phase: .focus, paused: false, remaining: 899, duration: 1200)
        #expect(EyeImage.image(for: later) === image)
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
