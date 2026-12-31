import Foundation

/// A short, personal fact about a day, with an optional tiny chart.
struct DayInsight: Identifiable, Hashable, Sendable {
    enum Kind: String, Sendable {
        case peakHour, longestRun, deepWork, breaks, topApp, distraction, trend, mostChecked, timeAway, barelyUsed, firstThing, switches
    }

    let kind: Kind
    /// "Peak focus"
    let title: String
    /// "10–11 AM"
    let value: String
    /// "52 min of focused work"
    let detail: String
    /// Values for a sparkline or mini bars; empty for none.
    var series: [Double] = []
    /// The index in `series` to emphasise.
    var highlight: Int?
    /// For trends: whether the change is good news.
    var isPositive: Bool?

    var id: String { kind.rawValue }

    var symbol: String {
        switch kind {
        case .peakHour: "sun.max.fill"
        case .longestRun: "bolt.fill"
        case .deepWork: "brain.head.profile"
        case .breaks: "leaf.fill"
        case .trend: isPositive == false ? "arrow.down.right" : "arrow.up.right"
        case .topApp: "crown.fill"
        case .mostChecked: "arrow.uturn.backward"
        case .timeAway: "figure.walk"
        case .firstThing: "sunrise.fill"
        case .barelyUsed: "hourglass"
        case .distraction: "play.rectangle.fill"
        case .switches: "arrow.left.arrow.right"
        }
    }
}

/// Turns a day's activity into insights. Pure, so it's unit-tested directly.
enum DayInsights {
    /// Categories that count as focused work.
    static let focusCategories: Set<ActivityCategory> = [.coding, .writing, .design, .ai, .research]
    /// Work in one stretch at least this long counts as deep work.
    static let deepWorkThreshold: TimeInterval = 25 * 60

    struct Input: Sendable {
        var records: [SegmentRecord]
        /// The day's stretches of focus, when they're known; otherwise worked out from `records`.
        var focusRuns: [TimeInterval]?
        var breaksTaken: Int = 0
        var breaksDue: Int = 0
        var focus: TimeInterval = 0
        /// The average focus of recent days, for the trend.
        var averageFocus: TimeInterval?
    }

    /// The most telling first: the Today page shows as many full rows as there are insights for.
    static func make(_ input: Input, calendar: Calendar = .current) -> [DayInsight] {
        var insights: [DayInsight] = []
        let records = input.records.sorted { $0.start < $1.start }

        let hourly = hourlyFocusMinutes(records, calendar: calendar)
        if let peak = hourly.indices.max(by: { hourly[$0] < hourly[$1] }), hourly[peak] >= 5 {
            insights.append(DayInsight(kind: .peakHour, title: "Peak focus", value: hourRange(peak),
                                       detail: "\(Int(hourly[peak].rounded())) min of focused work",
                                       series: hourly, highlight: peak))
        }

        let runs = input.focusRuns ?? focusRuns(records)
        if let longest = runs.max(), longest >= 5 * 60 {
            insights.append(DayInsight(kind: .longestRun, title: "Longest focus", value: Format.duration(longest),
                                       detail: "in one stretch, quick glances aside",
                                       series: runs.map { $0 / 60 }, highlight: runs.firstIndex(of: longest)))
        }

        let focusTotal = runs.reduce(0, +)
        if focusTotal >= 15 * 60 {
            let deep = runs.filter { $0 >= deepWorkThreshold }.reduce(0, +) / focusTotal
            insights.append(DayInsight(kind: .deepWork, title: "Deep work", value: Format.percent(deep),
                                       detail: "of focus came in 25-minute-plus blocks",
                                       series: runs.map { $0 / 60 }))
        }

        if input.breaksDue > 0 {
            let taken = min(input.breaksTaken, input.breaksDue)
            insights.append(DayInsight(kind: .breaks, title: "Breaks taken", value: "\(taken) of \(input.breaksDue)",
                                       detail: "\(Format.percent(Double(taken) / Double(input.breaksDue))) of the breaks that came up",
                                       series: [Double(taken), Double(input.breaksDue - taken)]))
        }

        let apps = appUse(records)
        let top = apps.first.flatMap { $0.duration >= 5 * 60 ? $0 : nil }
        if let top {
            let screen = records.reduce(0) { $0 + $1.duration }
            let hourly = hourlyMinutes(records.filter { $0.bundleID == top.bundleID }, calendar: calendar)
            insights.append(DayInsight(kind: .topApp, title: "Most used app", value: top.name,
                                       detail: "\(Format.duration(top.duration)), \(Format.percent(top.duration / max(screen, 1))) of your screen time",
                                       series: hourly, highlight: hourly.indices.max { hourly[$0] < hourly[$1] }))
        }

        if let distraction = topDistraction(records), distraction.duration >= 5 * 60 {
            let screen = records.reduce(0) { $0 + $1.duration }
            insights.append(DayInsight(kind: .distraction, title: "Top distraction", value: distraction.label,
                                       detail: "\(Format.duration(distraction.duration)), \(Format.percent(distraction.duration / max(screen, 1))) of your screen time",
                                       series: [distraction.duration, max(screen - distraction.duration, 0)]))
        }

        if let average = input.averageFocus, average >= 10 * 60, input.focus >= 10 * 60 {
            let change = (input.focus - average) / average
            let sign = change >= 0 ? "+" : "−"
            insights.append(DayInsight(kind: .trend, title: "vs. your average",
                                       value: "\(sign)\(Int((abs(change) * 100).rounded()))%",
                                       detail: "\(Format.duration(input.focus)) focused against \(Format.duration(average)) a day",
                                       series: [average, input.focus], isPositive: change >= 0))
        }

        // The one you kept going back to, unless that's the one you were in all day anyway.
        let others = apps.filter { $0.bundleID != top?.bundleID }
        if let checked = others.max(by: { $0.visits.count < $1.visits.count }), checked.visits.count >= max(5, top?.visits.count ?? 0) {
            var perHour = Array(repeating: 0.0, count: 24)
            for visit in checked.visits { perHour[calendar.component(.hour, from: visit)] += 1 }
            insights.append(DayInsight(kind: .mostChecked, title: "Most checked", value: checked.name,
                                       detail: "you switched to it \(checked.visits.count) times",
                                       series: perHour, highlight: perHour.indices.max { perHour[$0] < perHour[$1] }))
        }

        let gaps = timesAway(records)
        if let longest = gaps.max(by: { $0.duration < $1.duration }), longest.duration >= 15 * 60 {
            insights.append(DayInsight(kind: .timeAway, title: "Longest time away", value: Format.duration(longest.duration),
                                       detail: Format.timeRange(longest.start, longest.end),
                                       series: gaps.map { $0.duration / 60 }, highlight: gaps.firstIndex(of: longest)))
        }

        if apps.count >= 4, let least = apps.last, least.duration >= 1, least.duration < 2 * 60 {
            let shown = Array(apps.prefix(15)) + (apps.count > 15 ? [least] : [])
            insights.append(DayInsight(kind: .barelyUsed, title: "Barely used", value: least.name,
                                       detail: "\(Format.duration(least.duration)) all day",
                                       series: shown.map { $0.duration / 60 }, highlight: shown.count - 1))
        }

        // Not if that app already has a card of its own.
        let named = Set(insights.map(\.value))
        if let first = records.first, records.count >= 3, !named.contains(first.appName) {
            let hourly = hourlyMinutes(records, calendar: calendar)
            insights.append(DayInsight(kind: .firstThing, title: "First thing", value: first.appName,
                                       detail: "opened your day at \(Format.time(first.start))",
                                       series: hourly, highlight: calendar.component(.hour, from: first.start)))
        }

        let switches = appSwitches(records)
        let activeHours = Set(records.map { calendar.component(.hour, from: $0.start) }).count
        if switches >= 10, activeHours > 0 {
            var perHour = Array(repeating: 0.0, count: 24)
            let sorted = records.sorted { $0.start < $1.start }
            for (previous, next) in zip(sorted, sorted.dropFirst()) where previous.bundleID != next.bundleID {
                perHour[calendar.component(.hour, from: next.start)] += 1
            }
            insights.append(DayInsight(kind: .switches, title: "App switches", value: "\(switches)",
                                       detail: "about \(switches / activeHours) an hour",
                                       series: perHour))
        }

        return insights
    }

    /// Minutes of focused work in each hour of the day (24 values).
    static func hourlyFocusMinutes(_ records: [SegmentRecord], calendar: Calendar = .current) -> [Double] {
        hourlyMinutes(records.filter { focusCategories.contains($0.category) }, calendar: calendar)
    }

    /// Minutes of activity in each hour of the day (24 values).
    static func hourlyMinutes(_ records: [SegmentRecord], calendar: Calendar = .current) -> [Double] {
        var minutes = Array(repeating: 0.0, count: 24)
        for record in records {
            var cursor = record.start
            while cursor < record.end {
                let hour = calendar.component(.hour, from: cursor)
                let nextHour = calendar.dateInterval(of: .hour, for: cursor)?.end ?? record.end
                let sliceEnd = min(record.end, nextHour)
                if calendar.isDate(cursor, inSameDayAs: record.start) { minutes[hour] += sliceEnd.timeIntervalSince(cursor) / 60 }
                cursor = sliceEnd
            }
        }
        return minutes
    }

    /// The hours an hourly chart shows: 6:00 to 22:00, or the whole day if there's anything outside that.
    static func hoursShown(_ hourly: [Double]) -> Range<Int> {
        let usual = 6..<22
        return hourly.indices.contains { hourly[$0] > 0 && !usual.contains($0) } ? hourly.indices : usual
    }

    struct AppUse: Equatable, Sendable {
        let bundleID: String
        let name: String
        var duration: TimeInterval = 0
        /// When you switched to it, each time.
        var visits: [Date] = []
    }

    /// Every app of the day, the most used first.
    static func appUse(_ records: [SegmentRecord]) -> [AppUse] {
        var apps: [String: AppUse] = [:]
        var previous: String?
        for record in records.sorted(by: { $0.start < $1.start }) {
            var app = apps[record.bundleID] ?? AppUse(bundleID: record.bundleID, name: record.appName)
            app.duration += record.duration
            if previous != record.bundleID { app.visits.append(record.start) }
            apps[record.bundleID] = app
            previous = record.bundleID
        }
        return apps.values.sorted { ($0.duration, $1.name) > ($1.duration, $0.name) }
    }

    /// The gaps of five minutes or more between one stretch at the Mac and the next.
    static func timesAway(_ records: [SegmentRecord]) -> [DateInterval] {
        var gaps: [DateInterval] = []
        var end: Date?
        for record in records.sorted(by: { $0.start < $1.start }) {
            if let end, record.start.timeIntervalSince(end) >= 5 * 60 { gaps.append(DateInterval(start: end, end: record.start)) }
            end = max(end ?? record.end, record.end)
        }
        return gaps
    }

    /// Lengths of stretches of focused work, across apps. Focus segments join over a short gap,
    /// and over a quick glance elsewhere that's left within moments, by the same rules as the
    /// Activity page's stretches; the glance itself isn't counted. A real detour ends the stretch.
    static func focusRuns(_ records: [SegmentRecord]) -> [TimeInterval] {
        var runs: [TimeInterval] = []
        var current: TimeInterval = 0
        var lastEnd: Date?
        /// The visit elsewhere since the last focus segment, if there was one.
        var detour: (key: String, duration: TimeInterval)?

        func finish() {
            if current > 0 { runs.append(current) }
            current = 0
            lastEnd = nil
            detour = nil
        }
        for record in records.sorted(by: { $0.start < $1.start }) {
            if focusCategories.contains(record.category) {
                let window = detour == nil ? ActivityTimeline.mergeGap : ActivityTimeline.detourWindow
                if let end = lastEnd, record.start.timeIntervalSince(end) > window { finish() }
                current += record.duration
                lastEnd = record.end
                detour = nil
            } else if current > 0 {
                let key = ActivityTimeline.key(record)
                let spent = (detour?.key == key ? detour?.duration ?? 0 : 0) + record.duration
                detour = (key, spent)
                if spent >= ActivityTimeline.quickSwitch { finish() }
            }
        }
        finish()
        return runs
    }

    /// The entertainment site or app with the most time.
    static func topDistraction(_ records: [SegmentRecord]) -> (label: String, duration: TimeInterval)? {
        var totals: [String: TimeInterval] = [:]
        for record in records where record.category == .entertainment {
            totals[record.domain ?? record.appName, default: 0] += record.duration
        }
        return totals.max { $0.value < $1.value }.map { (label: $0.key, duration: $0.value) }
    }

    /// How many times the app in front changed.
    static func appSwitches(_ records: [SegmentRecord]) -> Int {
        let sorted = records.sorted { $0.start < $1.start }
        return zip(sorted, sorted.dropFirst()).filter { $0.bundleID != $1.bundleID }.count
    }

    /// "10–11 AM", "11 AM–12 PM", or "10:00–11:00" in 24-hour locales.
    static func hourRange(_ hour: Int, locale: Locale = .current) -> String {
        let uses12Hour = DateFormatter.dateFormat(fromTemplate: "j", options: 0, locale: locale)?.contains("a") ?? true
        guard uses12Hour else { return String(format: "%02d:00–%02d:00", hour, (hour + 1) % 24) }
        func parts(_ h: Int) -> (Int, String) { (h % 12 == 0 ? 12 : h % 12, h % 24 < 12 ? "AM" : "PM") }
        let (a, aSuffix) = parts(hour)
        let (b, bSuffix) = parts(hour + 1)
        return aSuffix == bSuffix ? "\(a)–\(b) \(bSuffix)" : "\(a) \(aSuffix)–\(b) \(bSuffix)"
    }
}
