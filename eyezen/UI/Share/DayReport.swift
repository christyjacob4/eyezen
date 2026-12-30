import Foundation

/// Everything the dashboard and the share card show about one day.
struct DayReport {
    let day: Date
    let records: [SegmentRecord]
    let summary: ActivitySummary
    let breakTimes: [Date]
    let focus: TimeInterval
    let rested: Int
    let skipped: Int
    let goal: Int
    let eyeScore: Double?
    let streak: Int
    let averageFocus: TimeInterval?
    let insights: [DayInsight]
    let range: ClosedRange<Date>

    var isToday: Bool { Calendar.current.isDateInToday(day) }

    /// The change against recent days, e.g. +0.18, when there's enough history.
    var trend: Double? {
        guard let averageFocus, averageFocus >= 600, focus >= 600 else { return nil }
        return (focus - averageFocus) / averageFocus
    }

    /// Two short insights for one line, e.g. "Peak focus 10–11 AM · Longest focus 1h 42m".
    var headlineInsights: String? {
        let preferred: [DayInsight.Kind] = [.peakHour, .longestRun, .deepWork, .claude]
        let picks = preferred.compactMap { kind in insights.first { $0.kind == kind } }.prefix(2)
        guard !picks.isEmpty else { return nil }
        return picks.map { "\($0.title) \($0.value)" }.joined(separator: "  ·  ")
    }

    static func make(model: AppModel, day: Date, claude: [ClaudeSession] = []) -> DayReport {
        let calendar = Calendar.current
        let records = model.tracker.records(on: day)
        let summary = ActivitySummary.make(from: records)
        let sessions = model.stats.sessions(on: day)
        let breakTimes = sessions
            .filter { $0.type != "focus" && ($0.outcome == "completed" || $0.outcome == "natural") }
            .map(\.startTime)
        let snapshot = model.stats.snapshot(for: day)
        let isToday = calendar.isDateInToday(day)
        let liveFocus = isToday && model.engine.isFocusing ? model.engine.focusedSeconds : 0
        let focus = (snapshot?.totalFocusTime ?? 0) + liveFocus
        let rested = (snapshot?.breaksCompleted ?? 0) + (snapshot?.naturalBreaks ?? 0)
        let skipped = snapshot?.breaksSkipped ?? 0

        let previous = calendar.date(byAdding: .day, value: -1, to: calendar.startOfDay(for: day)) ?? day
        let recent = model.stats.days(endingOn: previous, count: 14).map(\.focus).filter { $0 > 0 }
        let average = recent.isEmpty ? nil : recent.reduce(0, +) / Double(recent.count)

        let insights = DayInsights.make(DayInsights.Input(
            records: records,
            focusRuns: model.focusRuns(on: day, calendar: calendar),
            breaksTaken: rested,
            breaksDue: rested + skipped,
            focus: focus,
            averageFocus: average,
            claudeActive: claude.reduce(0) { $0 + $1.activeDuration },
            claudeSessions: claude.count,
            claudeDurations: claude.map(\.activeDuration)
        ), calendar: calendar)

        return DayReport(
            day: day, records: records, summary: summary, breakTimes: breakTimes, focus: focus,
            rested: rested, skipped: skipped, goal: model.prefs.dailyBreakGoal,
            eyeScore: snapshot?.eyeCareScore, streak: model.stats.streak(on: day),
            averageFocus: average, insights: insights,
            range: RhythmRibbon.dayRange(for: day, records: records, breaks: breakTimes)
        )
    }

    static let empty = DayReport(day: .now, records: [], summary: .empty, breakTimes: [], focus: 0, rested: 0,
                                 skipped: 0, goal: 12, eyeScore: nil, streak: 0, averageFocus: nil, insights: [],
                                 range: RhythmRibbon.dayRange(for: .now, records: [], breaks: []))
}
