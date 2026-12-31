import Foundation
import Testing
@testable import eyezen

@MainActor
@Suite("Day insights")
struct DayInsightsTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        return calendar
    }()

    private func at(_ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 11, day: 20, hour: hour, minute: minute))!
    }

    private func record(_ from: (Int, Int), _ to: (Int, Int), _ app: String, _ category: ActivityCategory,
                        domain: String? = nil) -> SegmentRecord {
        SegmentRecord(start: at(from.0, from.1), end: at(to.0, to.1), bundleID: "app.\(app)", appName: app,
                      domain: domain, category: category)
    }

    @Test func joinsFocusAcrossShortGapsButNotAcrossDistractions() {
        let runs = DayInsights.focusRuns([
            record((9, 0), (9, 30), "Xcode", .coding),
            record((9, 31), (10, 0), "Docs", .writing),      // 1-minute gap: same run
            record((10, 0), (10, 10), "YouTube", .entertainment),
            record((10, 10), (10, 20), "Xcode", .coding),
        ])
        #expect(runs == [59 * 60, 10 * 60])
    }

    @Test func quickGlancesDontEndAStretchButDontCountEither() {
        let start = at(9)
        func record(_ from: Double, _ to: Double, _ app: String, _ category: ActivityCategory) -> SegmentRecord {
            SegmentRecord(start: start + from, end: start + to, bundleID: "app.\(app)", appName: app, category: category)
        }
        let glanced = [
            record(0, 1200, "Xcode", .coding),
            record(1200, 1230, "Slack", .communication),      // 30 s: a glance
            record(1230, 1275, "Finder", .utilities),         // and 45 s somewhere else
            record(1275, 2400, "Xcode", .coding),
        ]
        #expect(DayInsights.focusRuns(glanced) == [2325])
        // The Activity page's own stretch of Xcode is the same length.
        #expect(ActivityTimeline.make(glanced).items.map(\.duration) == [2325])

        let detoured = [
            record(0, 1200, "Xcode", .coding),
            record(1200, 1235, "Slack", .communication),
            record(1235, 1270, "Slack", .communication),      // 70 s in one place: a detour
            record(1270, 2400, "Xcode", .coding),
        ]
        #expect(DayInsights.focusRuns(detoured) == [1200, 1130])

        // A glance, then away from the Mac for longer than a detour lasts.
        let left = [
            record(0, 1200, "Xcode", .coding),
            record(1200, 1230, "Slack", .communication),
            record(1600, 2400, "Xcode", .coding),
        ]
        #expect(DayInsights.focusRuns(left) == [1200, 800])
    }

    @Test func usesTheDaysOwnStretchesWhenGiven() {
        let records = [record((9, 0), (9, 30), "Xcode", .coding)]
        let insight = DayInsights.make(.init(records: records, focusRuns: [600, 5400]), calendar: calendar)
            .first { $0.kind == .longestRun }
        #expect(insight?.value == Format.duration(5400))
    }

    @Test func findsThePeakHourAndSplitsSegmentsAcrossHours() {
        let records = [
            record((9, 40), (10, 40), "Xcode", .coding),     // 20 min at 9, 40 min at 10
            record((14, 0), (14, 30), "Figma", .design),
        ]
        let hourly = DayInsights.hourlyFocusMinutes(records, calendar: calendar)
        #expect(hourly[9] == 20)
        #expect(hourly[10] == 40)
        #expect(hourly[14] == 30)

        let insights = DayInsights.make(.init(records: records), calendar: calendar)
        let peak = insights.first { $0.kind == .peakHour }
        #expect(peak?.highlight == 10)
        #expect(peak?.value == DayInsights.hourRange(10))
    }

    @Test func deepWorkCountsOnlyLongStretches() {
        let records = [
            record((9, 0), (9, 30), "Xcode", .coding),       // 30 min: deep
            record((9, 30), (9, 40), "Slack", .communication),
            record((9, 40), (9, 50), "Xcode", .coding),       // 10 min: shallow
        ]
        let deep = DayInsights.make(.init(records: records), calendar: calendar).first { $0.kind == .deepWork }
        #expect(deep?.value == Format.percent(0.75))
    }

    @Test func reportsTheTopDistractionBySite() {
        let records = [
            record((12, 0), (12, 30), "Chrome", .entertainment, domain: "youtube.com"),
            record((13, 0), (13, 10), "Chrome", .entertainment, domain: "reddit.com"),
        ]
        #expect(DayInsights.topDistraction(records)?.label == "youtube.com")
        let insight = DayInsights.make(.init(records: records), calendar: calendar).first { $0.kind == .distraction }
        #expect(insight?.value == "youtube.com")
    }

    /// A day in Word with Mail kept open beside it, a long lunch and a second in Preview.
    private var ordinaryDay: [SegmentRecord] {
        var records = [record((9, 0), (9, 5), "Mail", .communication)]
        for index in 0..<6 {
            records.append(record((10, index * 10), (10, index * 10 + 8), "Word", .writing))
            records.append(record((10, index * 10 + 8), (10, index * 10 + 9), "Mail", .communication))
        }
        records.append(record((12, 30), (13, 0), "Word", .writing))
        records.append(SegmentRecord(start: at(13), end: at(13) + 7, bundleID: "app.Preview", appName: "Preview", category: .research))
        records.append(record((13, 10), (13, 20), "Keynote", .design))
        return records
    }

    @Test func tellsAnyonesDayByTheAppsInIt() {
        let insights = DayInsights.make(.init(records: ordinaryDay), calendar: calendar)
        func insight(_ kind: DayInsight.Kind) -> DayInsight? { insights.first { $0.kind == kind } }
        #expect(insight(.topApp)?.value == "Word")
        #expect(insight(.topApp)?.detail.hasPrefix(Format.duration(78 * 60)) == true)
        #expect(insight(.topApp)?.highlight == 10)
        #expect(insight(.mostChecked)?.value == "Mail")
        #expect(insight(.mostChecked)?.detail.contains("7 times") == true)
        #expect(insight(.timeAway)?.value == Format.duration(91 * 60))
        // Mail was also the first thing opened, but it has a card already.
        #expect(insight(.firstThing) == nil)
        #expect(insight(.barelyUsed)?.value == "Preview")
        #expect(insight(.barelyUsed)?.detail == "7s all day")
    }

    @Test func theMostCheckedAppIsntTheOneYouWereInAllDay() {
        let records = (0..<8).flatMap { index in
            [record((9, index * 5), (9, index * 5 + 4), "Word", .writing), record((9, index * 5 + 4), (9, index * 5 + 5), "App\(index)", .other)]
        }
        #expect(!DayInsights.make(.init(records: records), calendar: calendar).contains { $0.kind == .mostChecked })
    }

    @Test func theDaysFirstAppGetsACardOfItsOwn() {
        let records = [record((8, 50), (9, 0), "Music", .entertainment), record((9, 0), (10, 0), "Word", .writing),
                       record((10, 0), (10, 30), "Keynote", .design)]
        let first = DayInsights.make(.init(records: records), calendar: calendar).first { $0.kind == .firstThing }
        #expect(first?.value == nil) // Music is the day's top distraction, so it has one.
        let quiet = [record((8, 50), (8, 54), "Calendar", .planning)] + records.dropFirst()
        #expect(DayInsights.make(.init(records: quiet), calendar: calendar).first { $0.kind == .firstThing }?.value == "Calendar")
    }

    @Test func hourlyChartsShowTheNightWhenThereWasOne() {
        var hourly = Array(repeating: 0.0, count: 24)
        hourly[10] = 40
        #expect(DayInsights.hoursShown(hourly) == 6..<22)
        hourly[1] = 44
        #expect(DayInsights.hoursShown(hourly) == 0..<24)
    }

    @Test func trendNeedsEnoughHistory() {
        let none = DayInsights.make(.init(records: [], focus: 3 * 3600, averageFocus: nil), calendar: calendar)
        #expect(!none.contains { $0.kind == .trend })

        let up = DayInsights.make(.init(records: [], focus: 3 * 3600, averageFocus: 2 * 3600), calendar: calendar)
        let trend = up.first { $0.kind == .trend }
        #expect(trend?.value == "+50%")
        #expect(trend?.isPositive == true)
    }

    @Test func formatsHourRangesAcrossNoon() {
        let us = Locale(identifier: "en_US")
        #expect(DayInsights.hourRange(10, locale: us) == "10–11 AM")
        #expect(DayInsights.hourRange(11, locale: us) == "11 AM–12 PM")
        #expect(DayInsights.hourRange(14, locale: Locale(identifier: "de_DE")) == "14:00–15:00")
    }

    @Test func emptyDayHasNoInsights() {
        #expect(DayInsights.make(.init(records: []), calendar: calendar).isEmpty)
    }
}

@MainActor
@Suite("Rhythm ribbon and heatmap")
struct ChartLayoutTests {
    @Test func mergesNeighbouringBlocksOfTheSameCategory() {
        let start = Date(timeIntervalSinceReferenceDate: 800_000_000)
        func seg(_ from: Double, _ to: Double, _ category: ActivityCategory) -> SegmentRecord {
            SegmentRecord(start: start + from * 60, end: start + to * 60, bundleID: "b", appName: "A", category: category)
        }
        let blocks = RhythmRibbon.blocks([seg(0, 10, .coding), seg(10.5, 20, .coding), seg(20, 30, .writing)],
                                         in: start...(start + 3600))
        #expect(blocks.count == 2)
        #expect(blocks[0].end == start + 20 * 60)
    }

    @Test func dayRangeCoversWorkingHoursAndActivity() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC")!
        let day = calendar.date(from: DateComponents(year: 2026, month: 11, day: 20))!
        let late = SegmentRecord(start: day + 20 * 3600, end: day + 20.5 * 3600, bundleID: "b", appName: "A", category: .coding)
        let range = RhythmRibbon.dayRange(for: day, records: [late], breaks: [], now: day + 40 * 3600, calendar: calendar)
        #expect(range.lowerBound == day + 9 * 3600)
        #expect(range.upperBound == day + 21 * 3600)

        let quiet = RhythmRibbon.dayRange(for: day, records: [], breaks: [], now: day + 40 * 3600, calendar: calendar)
        #expect(quiet.upperBound == day + 18 * 3600)
    }

    @Test func heatmapLevels() {
        #expect(FocusHeatmap.level(0) == 0)
        #expect(FocusHeatmap.level(30 * 60) == 1)
        #expect(FocusHeatmap.level(2 * 3600) == 2)
        #expect(FocusHeatmap.level(4 * 3600) == 3)
        #expect(FocusHeatmap.level(8 * 3600) == 4)
    }
}
