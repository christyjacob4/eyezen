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
