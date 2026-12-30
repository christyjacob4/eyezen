import Foundation

/// A day as a grid, like a contribution graph for your attention: the hours run across, the
/// day's top apps run down, and each cell holds the minutes that app had in that hour. A
/// finished day's print is saved, so the collection outlives the activity it was drawn from.
struct DayPrint: Codable, Equatable, Sendable {
    /// A print runs from 5 am to 5 am the next morning, so a late night stays on its day.
    static let firstHour = 5
    static let hourCount = 24
    /// How many apps get a row of their own.
    static let appLimit = 5
    /// A day with less than this much activity isn't collected.
    static let collectedMinutes = 5.0

    struct AppRow: Codable, Equatable, Sendable, Identifiable {
        var id: String { bundleID }
        let bundleID: String
        let name: String
        let category: ActivityCategory
        /// Minutes in each hour of the print.
        let minutes: [Double]

        var total: Double { minutes.reduce(0, +) }
    }

    struct AppTotal: Codable, Equatable, Sendable {
        let bundleID: String
        let name: String
        let category: ActivityCategory
        let minutes: Double
    }

    /// The start of the calendar day the print belongs to.
    let day: Date
    /// Minutes active in each hour.
    let minutes: [Double]
    /// What had the most time in each hour; nil for an empty hour.
    let categories: [ActivityCategory?]
    /// The day's top apps, most time first, hour by hour.
    let apps: [AppRow]
    /// Every app's time over the day, most first, for the year's totals.
    let totals: [AppTotal]
    /// Breaks taken in each hour.
    let breaks: [Int]
    /// The longest stretch of focused work, in minutes.
    let longestFocus: Double
    /// How many of the three rings closed, when the day's rings are known.
    let ringsClosed: Int?

    var activeMinutes: Double { minutes.reduce(0, +) }
    var breakCount: Int { breaks.reduce(0, +) }
    var isCollected: Bool { activeMinutes >= Self.collectedMinutes }

    /// What had the most time over the whole day.
    var topCategory: ActivityCategory? {
        var byCategory: [ActivityCategory: Double] = [:]
        for app in totals { byCategory[app.category, default: 0] += app.minutes }
        return byCategory.max { ($0.value, $1.key.rawValue) < ($1.value, $0.key.rawValue) }?.key
    }

    /// 5 am on `day`, when its print starts.
    static func start(of day: Date, calendar: Calendar = .current) -> Date {
        let midnight = calendar.startOfDay(for: day)
        return calendar.date(bySettingHour: firstHour, minute: 0, second: 0, of: midnight) ?? midnight
    }

    /// When the print ends, 24 hours after it starts.
    static func end(of day: Date, calendar: Calendar = .current) -> Date {
        start(of: day, calendar: calendar).addingTimeInterval(TimeInterval(hourCount) * 3600)
    }

    /// The parts of `records` that fall inside the print's 24 hours.
    static func inside(_ records: [SegmentRecord], day: Date, calendar: Calendar = .current) -> [SegmentRecord] {
        let start = start(of: day, calendar: calendar)
        let end = end(of: day, calendar: calendar)
        return records.compactMap { record in
            var trimmed = record
            trimmed.start = max(record.start, start)
            trimmed.end = min(record.end, end)
            return trimmed.end > trimmed.start ? trimmed : nil
        }
    }

    /// The hour of the clock that a column of the print shows, 0–23.
    static func clockHour(ofColumn column: Int) -> Int { (firstHour + column) % 24 }

    /// How bright a cell is, from 0 (nothing) to 4 (most of the hour).
    static func level(minutes: Double) -> Int {
        switch minutes {
        case ..<0.5: 0
        case ..<15: 1
        case ..<30: 2
        case ..<45: 3
        default: 4
        }
    }

    /// The opacity of each level's colour.
    static let strength: [Double] = [0, 0.3, 0.5, 0.72, 1]

    static func make(day: Date, records: [SegmentRecord], breaks: [Date], ringsClosed: Int?,
                     calendar: Calendar = .current) -> DayPrint {
        let start = start(of: day, calendar: calendar)
        let end = end(of: day, calendar: calendar)
        let empty = Array(repeating: 0.0, count: hourCount)
        var minutes = empty
        var byCategory = Array(repeating: [ActivityCategory: Double](), count: hourCount)
        var byApp: [String: (name: String, category: ActivityCategory, minutes: [Double])] = [:]
        let inside = inside(records, day: day, calendar: calendar)

        for record in inside {
            var app = byApp[record.bundleID] ?? (record.appName, record.category, empty)
            var cursor = record.start
            while cursor < record.end {
                let column = min(hourCount - 1, Int(cursor.timeIntervalSince(start) / 3600))
                let sliceEnd = min(record.end, start.addingTimeInterval(TimeInterval(column + 1) * 3600))
                let slice = sliceEnd.timeIntervalSince(cursor) / 60
                minutes[column] += slice
                byCategory[column][record.category, default: 0] += slice
                app.minutes[column] += slice
                cursor = sliceEnd
            }
            byApp[record.bundleID] = app
        }

        let ranked = byApp.map { id, app in AppRow(bundleID: id, name: app.name, category: app.category, minutes: app.minutes) }
            .sorted { ($0.total, $1.name) > ($1.total, $0.name) }
        var breakCounts = Array(repeating: 0, count: hourCount)
        for time in breaks where time >= start && time < end {
            breakCounts[min(hourCount - 1, Int(time.timeIntervalSince(start) / 3600))] += 1
        }

        return DayPrint(
            day: calendar.startOfDay(for: day),
            minutes: minutes,
            categories: byCategory.map { hour in
                hour.filter { $0.value >= 0.5 }.max { ($0.value, $1.key.rawValue) < ($1.value, $0.key.rawValue) }?.key
            },
            apps: Array(ranked.prefix(appLimit)),
            totals: ranked.map { AppTotal(bundleID: $0.bundleID, name: $0.name, category: $0.category, minutes: $0.total) },
            breaks: breakCounts,
            longestFocus: (DayInsights.focusRuns(inside).max() ?? 0) / 60,
            ringsClosed: ringsClosed
        )
    }
}

extension ActivityCategory: Codable {}

/// A year of prints for the Year page: a cell a day in week columns, the year's totals, the
/// top apps week by week, and when in the week you usually work.
struct PrintYear {
    struct Day: Identifiable {
        let date: Date
        let print: DayPrint?
        let isFuture: Bool

        var id: Date { date }
        var isCollected: Bool { print?.isCollected ?? false }
    }

    struct App: Identifiable {
        var id: String { bundleID }
        let bundleID: String
        let name: String
        let category: ActivityCategory
        /// Minutes over the year.
        let total: Double
        /// Minutes in each week column.
        let weeks: [Double]
    }

    static let appLimit = 5

    let year: Int
    /// Week columns, each with a row per weekday in the calendar's order; nil outside the year.
    let weeks: [[Day?]]
    /// The weekday of each row, as the calendar's very short symbols' index (0 is Sunday).
    let weekdays: [Int]
    /// The month that starts in each week column, if one does.
    let months: [Int: Int]
    let collected: Int
    let activeMinutes: Double
    let longestStreak: Int
    let apps: [App]
    /// Minutes in each hour of the print, for each weekday row.
    let rhythm: [[Double]]

    /// The column and row a date sits in, if it's in this year.
    func position(of date: Date, calendar: Calendar = .current) -> (column: Int, row: Int)? {
        for (column, week) in weeks.enumerated() {
            if let row = week.firstIndex(where: { $0.map { calendar.isDate($0.date, inSameDayAs: date) } ?? false }) {
                return (column, row)
            }
        }
        return nil
    }

    static func make(year: Int, prints: [DayPrint], today: Date, calendar: Calendar = .current) -> PrintYear {
        let byDay = Dictionary(prints.map { (calendar.startOfDay(for: $0.day), $0) }, uniquingKeysWith: { a, _ in a })
        let first = calendar.date(from: DateComponents(year: year, month: 1, day: 1)) ?? today
        let dayCount = calendar.range(of: .day, in: .year, for: first)?.count ?? 365
        let firstWeekday = calendar.firstWeekday
        func row(of date: Date) -> Int { (calendar.component(.weekday, from: date) - firstWeekday + 7) % 7 }
        let lead = row(of: first)
        let columnCount = (dayCount + lead + 6) / 7
        let lastDay = calendar.startOfDay(for: today)

        var weeks = Array(repeating: [Day?](repeating: nil, count: 7), count: columnCount)
        var months: [Int: Int] = [:]
        var collected = 0, activeMinutes = 0.0, streak = 0, longestStreak = 0
        var apps: [String: (name: String, category: ActivityCategory, weeks: [Double])] = [:]
        var rhythm = Array(repeating: Array(repeating: 0.0, count: DayPrint.hourCount), count: 7)

        for offset in 0..<dayCount {
            guard let date = calendar.date(byAdding: .day, value: offset, to: first) else { continue }
            let column = (offset + lead) / 7
            let weekRow = row(of: date)
            let dayPrint = byDay[date]
            let isFuture = date > lastDay
            weeks[column][weekRow] = Day(date: date, print: dayPrint, isFuture: isFuture)
            if calendar.component(.day, from: date) == 1 { months[column] = calendar.component(.month, from: date) }

            if !isFuture {
                let counts = dayPrint?.isCollected ?? false
                streak = counts ? streak + 1 : 0
                longestStreak = max(longestStreak, streak)
            }
            guard let dayPrint, dayPrint.isCollected else { continue }
            collected += 1
            activeMinutes += dayPrint.activeMinutes
            for (hour, minutes) in dayPrint.minutes.enumerated() { rhythm[weekRow][hour] += minutes }
            for app in dayPrint.totals {
                var entry = apps[app.bundleID] ?? (app.name, app.category, Array(repeating: 0, count: columnCount))
                entry.weeks[column] += app.minutes
                apps[app.bundleID] = entry
            }
        }

        let ranked = apps.map { id, app in
            App(bundleID: id, name: app.name, category: app.category, total: app.weeks.reduce(0, +), weeks: app.weeks)
        }
        .sorted { ($0.total, $1.name) > ($1.total, $0.name) }

        return PrintYear(
            year: year, weeks: weeks,
            weekdays: (0..<7).map { (firstWeekday - 1 + $0) % 7 },
            months: months, collected: collected, activeMinutes: activeMinutes, longestStreak: longestStreak,
            apps: Array(ranked.prefix(appLimit)), rhythm: rhythm
        )
    }
}
