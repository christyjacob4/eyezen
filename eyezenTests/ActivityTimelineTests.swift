import Foundation
import Testing
@testable import eyezen

@MainActor
@Suite("Activity timeline")
struct ActivityTimelineTests {
    private let calendar = Calendar.current
    private var base: Date { calendar.date(from: DateComponents(year: 2026, month: 3, day: 2, hour: 9))! }

    /// A record from `start` to `end`, in seconds after 9:00.
    private func r(_ start: TimeInterval, _ end: TimeInterval, _ app: String, domain: String? = nil,
                   context: String? = nil, title: String? = nil, category: ActivityCategory = .coding) -> SegmentRecord {
        SegmentRecord(start: base + start, end: base + end, bundleID: app, appName: app.capitalized,
                      title: title, domain: domain, context: context, category: category)
    }

    private func stretches(_ timeline: ActivityTimeline) -> [ActivityTimeline.Stretch] {
        timeline.items.compactMap { if case .stretch(let s) = $0 { s } else { nil } }
    }

    @Test func theSameAppAndSubjectMergeAcrossShortGaps() {
        let timeline = ActivityTimeline.make([
            r(0, 600, "xcode", title: "A.swift"),
            r(660, 1200, "xcode", title: "B.swift"),     // one minute later: same stretch
            r(1500, 2100, "xcode", title: "C.swift"),    // five minutes later: a new stretch
        ])
        let found = stretches(timeline)
        #expect(found.count == 2)
        #expect(found[0].entries.count == 2 && found[0].active == 1140)
        #expect(found[0].titles.map(\.text) == ["A.swift", "B.swift"])
    }

    @Test func aDifferentSiteOrProjectIsADifferentStretch() {
        let timeline = ActivityTimeline.make([
            r(0, 300, "chrome", domain: "github.com"),
            r(300, 600, "chrome", domain: "youtube.com", category: .entertainment),
            r(600, 900, "ghostty", context: "Claude Code · eyezen"),
            r(900, 1200, "ghostty", context: "Claude Code · infra"),
        ])
        #expect(stretches(timeline).map { $0.domain ?? $0.context ?? "" }
                == ["github.com", "youtube.com", "Claude Code · eyezen", "Claude Code · infra"])
    }

    @Test func aBriefDetourFoldsIntoTheStretchAroundIt() {
        let timeline = ActivityTimeline.make([
            r(0, 600, "xcode"),
            r(602, 615, "slack", category: .communication),
            r(617, 640, "chatgpt", category: .ai),
            r(642, 1200, "xcode"),
        ])
        let found = stretches(timeline)
        #expect(timeline.items.count == 1)
        #expect(found[0].bundleID == "xcode")
        #expect(found[0].active == 1158)
        #expect(found[0].detours.map(\.bundleID) == ["slack", "chatgpt"])
        #expect(timeline.foldedCount == 2)
    }

    @Test func aLongDetourIsItsOwnStretch() {
        let timeline = ActivityTimeline.make([
            r(0, 600, "xcode"),
            r(600, 700, "slack", category: .communication),  // over a minute
            r(700, 1200, "xcode"),
        ])
        #expect(stretches(timeline).map(\.bundleID) == ["xcode", "slack", "xcode"])
    }

    @Test func quickSwitchesBetweenTasksGatherIntoOneRow() {
        let timeline = ActivityTimeline.make([
            r(0, 600, "xcode"),
            r(610, 630, "slack", category: .communication),
            r(632, 650, "comet", category: .communication),
            r(652, 670, "finder", category: .utilities),
            r(680, 1300, "figma", category: .design),
            // Much later, an isolated glance starts a separate row.
            r(4000, 4020, "slack", category: .communication),
        ])
        #expect(timeline.items.count == 4)
        guard case .switches(let burst) = timeline.items[1], case .switches(let later) = timeline.items[3] else {
            Issue.record("expected quick-switch rows"); return
        }
        #expect(burst.entries.count == 3)
        #expect(burst.apps.map(\.bundleID) == ["slack", "comet", "finder"])
        #expect(burst.total == 56)
        #expect(later.entries.count == 1)
        #expect(timeline.stretchCount == 2)
    }

    @Test func filtersKeepMatchingStretchesAndSwitches() {
        let timeline = ActivityTimeline.make([
            r(0, 600, "xcode", title: "FocusEngine.swift"),
            r(610, 630, "slack", title: "#design", category: .communication),
            r(632, 650, "comet", domain: "mail.google.com", category: .communication),
            r(660, 1300, "chrome", domain: "youtube.com", title: "Lo-fi", category: .entertainment),
        ])
        let communication = timeline.filtered(category: .communication, search: "")
        #expect(communication.count == 1)
        if case .switches(let row) = communication.first { #expect(row.entries.count == 2) }

        let searched = timeline.filtered(category: nil, search: "focusengine")
        #expect(searched.count == 1)
        if case .stretch(let s) = searched.first { #expect(s.bundleID == "xcode") }

        #expect(timeline.filtered(category: nil, search: "mail.google").count == 1)
        #expect(timeline.filtered(category: .design, search: "").isEmpty)
    }

    @Test func itemsGroupByHourNewestFirst() {
        let timeline = ActivityTimeline.make([
            r(0, 1200, "xcode"),
            r(1800, 3000, "figma", category: .design),
            r(3700, 4500, "slack", category: .communication),  // 10:01
        ])
        let hours = ActivityTimeline.hours(timeline.items, calendar: calendar)
        #expect(hours.count == 2)
        #expect(hours[0].start == base + 3600)
        #expect(hours[1].items.map(\.id).count == 2)
        if case .stretch(let first) = hours[1].items[0] { #expect(first.bundleID == "figma") }
    }

    @Test func theRibbonFindsWhatWasHappening() {
        let timeline = ActivityTimeline.make([r(0, 600, "xcode"), r(900, 1500, "figma", category: .design)])
        if case .stretch(let s) = timeline.item(at: base + 300) { #expect(s.bundleID == "xcode") }
        #expect(timeline.item(at: base + 700) == nil)
        #expect(timeline.items.map(\.duration).max() == 600)
    }
}
