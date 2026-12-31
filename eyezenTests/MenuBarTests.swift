import AppKit
import Foundation
import SwiftUI
import Testing
@testable import eyezen

@MainActor
@Suite("Menu bar item")
struct MenuBarTests {
    // MARK: The mark

    @Test func theMarksLinesAreTheTimeLeft() {
        #expect(TimerMark.make(phase: .focus, paused: false, remaining: 1200, duration: 1200).solid == 1)
        #expect(TimerMark.make(phase: .focus, paused: false, remaining: 900, duration: 1200).solid == 0.75)
        #expect(TimerMark.make(phase: .focus, paused: false, remaining: 0, duration: 1200).solid == 0)
    }

    @Test func aBreakStartsAsDotsAndGathersBackIntoLines() {
        #expect(TimerMark.make(phase: .rest(.short), paused: false, remaining: 20, duration: 20).solid == 0)
        #expect(TimerMark.make(phase: .rest(.short), paused: false, remaining: 5, duration: 20).solid == 0.75)
    }

    @Test func pausingFadesTheMarkWhereItIs() {
        let paused = TimerMark.make(phase: .focus, paused: true, remaining: 300, duration: 1200)
        #expect(paused.power == .paused)
        #expect(paused.solid == 0.25)
    }

    @Test func theMarkIsTheLogoBeforeTheTimerStarts() {
        #expect(TimerMark.make(phase: .idle, paused: false, remaining: 0, duration: 0) == .logo)
    }

    @Test func theItemKeepsItsWidthWhileTheTimeCountsDown() {
        // Only gaining or losing a digit may move the icons beside it.
        let widths = Set(["20:00", "11:11", "08:47", "00:01"].map { StatusItemArt.size(time: $0).width })
        #expect(widths.count == 1)
        #expect(StatusItemArt.size(time: "1:05:00").width > widths.first!)
        #expect(StatusItemArt.size(time: nil).width == StatusItemArt.markWidth + StatusItemArt.inset.width * 2)
    }

    @Test(arguments: [0, 0.05, 0.3, 0.55, 0.8, 1]) func theDrawingFillsItsSizeAndNoMore(solid: Double) {
        for time in [nil, "12:20", "1:05:00"] {
            let bounds = StatusItemArt.path(TimerMark(solid: solid, power: .on), time: time).boundingRect
            let size = StatusItemArt.size(time: time), inset = StatusItemArt.inset
            #expect(abs(bounds.minX - inset.width) < 0.01 && abs(bounds.minY - inset.height) < 0.01)
            #expect(abs(bounds.maxX - (size.width - inset.width)) < 0.01 && abs(bounds.maxY - (size.height - inset.height)) < 0.01)
        }
    }

    @Test func theItemHasItsDarkPillOnlyWhileTheTimerIsOn() {
        let on = StatusItemImage.make(.make(phase: .focus, paused: false, remaining: 740, duration: 1200), time: "12:20")
        let rest = StatusItemImage.make(.make(phase: .rest(.short), paused: false, remaining: 12, duration: 20), time: "0:12")
        let paused = StatusItemImage.make(.make(phase: .focus, paused: true, remaining: 740, duration: 1200), time: "12:20")
        // The pill brings its own colours; without it the menu bar picks one.
        #expect(!on.isTemplate && !rest.isTemplate)
        #expect(paused.isTemplate && StatusItemImage.make(.logo, time: nil).isTemplate)
        // Pausing doesn't move the icons next door, and it all fits the shortest menu bar.
        #expect(on.size == paused.size)
        #expect(on.size.height <= 22)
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
        // Where earlier versions put it, which macOS 27 takes to mean the far left.
        #expect(StatusItemPosition.adjusted(StatusItemPosition.outdated) == StatusItemPosition.preferred)
        #expect(StatusItemPosition.preferred < 400)
        // Somewhere near the right edge that the person chose: left alone.
        #expect(StatusItemPosition.adjusted(300) == nil)
        #expect(StatusItemPosition.adjusted(StatusItemPosition.keepWithin) == nil)
    }

    /// macOS pads the item, and fills the padding with grey, unless it's told not to.
    @Test func theItemIsOnlyAsWideAsItsPill() throws {
        let name = "eyezen.menubar.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        StatusItemFit.apply(to: defaults)
        #expect(defaults.object(forKey: "NSStatusItemSpacing") as? Int == 0)
        #expect(defaults.object(forKey: "NSStatusItemSelectionPadding") as? Int == 0)
        // Nothing is saved, and spacing someone chose for themselves stays.
        #expect(defaults.persistentDomain(forName: name)?["NSStatusItemSpacing"] == nil)
        defaults.set(12, forKey: "NSStatusItemSpacing")
        StatusItemFit.apply(to: defaults)
        #expect(defaults.integer(forKey: "NSStatusItemSpacing") == 12)
    }
}
