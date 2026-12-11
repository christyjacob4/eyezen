import Foundation
import Testing
@testable import eyezen

@Suite("Day prints")
struct DayPrintTests {
    private let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        c.firstWeekday = 2
        return c
    }()

    private func at(_ day: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))!
    }

    private func record(_ start: Date, _ end: Date, _ app: String, _ category: ActivityCategory) -> SegmentRecord {
        SegmentRecord(start: start, end: end, bundleID: "id.\(app)", appName: app, category: category)
    }

    @Test func splitsMinutesAcrossTheHoursFromFiveAM() {
        let records = [
            record(at(10, 9, 40), at(10, 10, 20), "Xcode", .coding),
            record(at(10, 10, 20), at(10, 10, 50), "Slack", .communication),
        ]
        let print = DayPrint.make(day: at(10, 12), records: records, breaks: [], ringsClosed: 2, calendar: calendar)

        // Column 0 is 5 am, so 9 am is column 4 and 10 am is column 5.
        #expect(print.minutes[4] == 20)
        #expect(print.minutes[5] == 50)
        #expect(print.activeMinutes == 70)
        #expect(print.apps.map(\.name) == ["Xcode", "Slack"])
        #expect(print.apps[0].minutes[4] == 20)
        #expect(print.apps[0].minutes[5] == 20)
        #expect(print.categories[4] == .coding)
        #expect(print.categories[5] == .communication)
        #expect(print.categories[6] == nil)
        #expect(print.ringsClosed == 2)
        #expect(print.day == at(10, 0))
    }

    @Test func aLateNightStaysOnItsDay() {
        let records = [
            // 4:30–5:30 am: the first half belongs to the night before.
            record(at(10, 4, 30), at(10, 5, 30), "Xcode", .coding),
            // 11:30 pm to 1 am the next morning.
            record(at(10, 23, 30), at(11, 1), "Ghostty", .coding),
            // After 5 am the next morning: the next day's print.
            record(at(11, 5), at(11, 6), "Mail", .communication),
        ]
        let print = DayPrint.make(day: at(10, 12), records: records, breaks: [], ringsClosed: nil, calendar: calendar)

        #expect(print.minutes[0] == 30)
        #expect(print.minutes[18] == 30)
        #expect(print.minutes[19] == 60)
        #expect(print.activeMinutes == 120)
        #expect(!print.apps.contains { $0.name == "Mail" })
    }

    @Test func keepsTheTopFiveAppsButTotalsEveryApp() {
        let names = ["A", "B", "C", "D", "E", "F", "G"]
        let records = names.enumerated().map { index, name in
            record(at(10, 9 + index), at(10, 9 + index, 10 + index * 5), name, .coding)
        }
        let print = DayPrint.make(day: at(10, 12), records: records, breaks: [], ringsClosed: nil, calendar: calendar)

        #expect(print.apps.map(\.name) == ["G", "F", "E", "D", "C"])
        #expect(print.totals.count == 7)
        #expect(print.totals.last?.name == "A")
        #expect(print.topCategory == .coding)
    }

    @Test func countsBreaksAndTheLongestFocus() {
        let records = [
            record(at(10, 9), at(10, 9, 50), "Xcode", .coding),
            // A minute's gap keeps the stretch going.
            record(at(10, 9, 51), at(10, 10, 30), "Zed", .coding),
            record(at(10, 10, 30), at(10, 10, 40), "YouTube", .entertainment),
            record(at(10, 10, 40), at(10, 11), "Xcode", .coding),
        ]
        let breaks = [at(10, 9, 20), at(10, 9, 45), at(10, 14), at(11, 6)]
        let print = DayPrint.make(day: at(10, 12), records: records, breaks: breaks, ringsClosed: 3, calendar: calendar)

        #expect(print.breaks[4] == 2)
        #expect(print.breaks[9] == 1)
        #expect(print.breakCount == 3)
        #expect(print.longestFocus == 89)
    }

    @Test(arguments: [(0.0, 0), (0.4, 0), (1, 1), (14.9, 1), (15, 2), (29, 2), (30, 3), (45, 4), (60, 4)])
    func levelsStepLikeAContributionGraph(minutes: Double, level: Int) {
        #expect(DayPrint.level(minutes: minutes) == level)
    }

    @Test func survivesAnEncodeAndDecode() throws {
        let records = [record(at(10, 9), at(10, 10), "Xcode", .coding)]
        let print = DayPrint.make(day: at(10, 12), records: records, breaks: [at(10, 9, 30)], ringsClosed: 1, calendar: calendar)
        let decoded = try JSONDecoder().decode(DayPrint.self, from: JSONEncoder().encode(print))
        #expect(decoded == print)
    }

    @Test func anEmptyDayIsNotCollected() {
        let records = [record(at(10, 9), at(10, 9, 3), "Finder", .utilities)]
        let print = DayPrint.make(day: at(10, 12), records: records, breaks: [], ringsClosed: 0, calendar: calendar)
        #expect(!print.isCollected)
    }
}

@Suite("A year of prints")
struct PrintYearTests {
    private let calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC")!
        c.firstWeekday = 2
        return c
    }()

    private func day(_ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: month, day: day))!
    }

    private func print(on date: Date, minutes: Double, app: String = "Xcode", category: ActivityCategory = .coding) -> DayPrint {
        let start = calendar.date(bySettingHour: 9, minute: 0, second: 0, of: date)!
        let record = SegmentRecord(start: start, end: start.addingTimeInterval(minutes * 60), bundleID: "id.\(app)",
                                   appName: app, category: category)
        return DayPrint.make(day: date, records: [record], breaks: [], ringsClosed: nil, calendar: calendar)
    }

    @Test func laysTheYearOutInWeekColumns() {
        let year = PrintYear.make(year: 2026, prints: [], today: day(12, 11), calendar: calendar)

        // 1 January 2026 is a Thursday; weeks start on Monday, so it's the fourth row of the first column.
        #expect(year.weeks[0][0] == nil)
        #expect(year.weeks[0][3].map { calendar.isDate($0.date, inSameDayAs: day(1, 1)) } == true)
        #expect(year.weeks.count == 53)
        #expect(year.weekdays.first == 1)
        #expect(year.months[0] == 1)
        #expect(year.weeks.flatMap { $0 }.compactMap { $0 }.count == 365)
        #expect(year.weeks.flatMap { $0 }.compactMap { $0 }.filter(\.isFuture).count == 20)
    }

    @Test func totalsTheCollectionAndFindsTheLongestStreak() {
        let prints = [
            print(on: day(3, 2), minutes: 120),
            print(on: day(3, 3), minutes: 60),
            print(on: day(3, 4), minutes: 90, app: "Figma", category: .design),
            print(on: day(3, 6), minutes: 30),
            print(on: day(3, 7), minutes: 2),
        ]
        let year = PrintYear.make(year: 2026, prints: prints, today: day(12, 11), calendar: calendar)

        #expect(year.collected == 4)
        #expect(year.activeMinutes == 300)
        #expect(year.longestStreak == 3)
        #expect(year.apps.map(\.name) == ["Xcode", "Figma"])
        #expect(year.apps[0].total == 210)
        // 2 March is a Monday, the first row; work starts at 9 am, the fifth hour of the print.
        #expect(year.rhythm[0][4] == 60)
    }
}
