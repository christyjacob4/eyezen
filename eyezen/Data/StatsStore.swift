import Foundation
import Observation
import SwiftData

/// Records focus sessions and breaks, and answers questions about them.
@Observable
final class StatsStore {
    struct DayStat: Identifiable, Sendable {
        var id: Date { date }
        let date: Date
        let completed: Int
        let skipped: Int
        let natural: Int
        let focus: TimeInterval
        let isToday: Bool

        var rested: Int { completed + natural }
    }

    @ObservationIgnored let context: ModelContext
    @ObservationIgnored var now: () -> Date = Date.init
    @ObservationIgnored var calendar: Calendar = .current
    @ObservationIgnored var goalProvider: () -> Int = { 12 }

    /// Bumped on every write so views can refresh derived values.
    private(set) var revision = 0

    init(context: ModelContext) {
        self.context = context
    }

    // MARK: Recording

    func recordFocus(start: Date, end: Date, focused: TimeInterval, mode: String) {
        guard focused >= 5 else { return }
        context.insert(Session(startTime: start, endTime: end, type: "focus", outcome: "completed", mode: mode))
        update(on: start) { day in
            day.totalFocusTime += focused
            day.longestFocusStreak = max(day.longestFocusStreak, focused)
        }
    }

    func recordBreak(kind: BreakKind, outcome: BreakOutcome, start: Date, end: Date,
                     rested: TimeInterval, exerciseIDs: [String], mode: String) {
        context.insert(Session(
            startTime: start, endTime: end,
            type: kind == .micro ? "micro_break" : "break",
            outcome: outcome.rawValue,
            breakKind: kind.rawValue,
            exerciseIDs: exerciseIDs.joined(separator: ","),
            mode: mode
        ))
        update(on: start) { day in
            switch outcome {
            case .completed:
                day.breaksCompleted += 1
                day.totalBreakTime += rested
            case .skipped:
                day.breaksSkipped += 1
                day.totalBreakTime += rested
            case .snoozed:
                day.breaksSnoozed += 1
            }
        }
    }

    func recordNaturalBreak(at date: Date, awayFor: TimeInterval) {
        context.insert(Session(startTime: date.addingTimeInterval(-awayFor), endTime: date,
                               type: "break", outcome: "natural", breakKind: BreakKind.short.rawValue))
        update(on: date) { day in
            day.naturalBreaks += 1
            // An overnight lock isn't nine hours of "break time" for today.
            day.totalBreakTime += min(awayFor, 3600)
        }
    }

    func beginPause(reason: PauseReason, at date: Date) -> Pause {
        let pause = Pause(startTime: date, reason: reason.rawValue)
        context.insert(pause)
        save()
        return pause
    }

    func endPause(_ pause: Pause, at date: Date) {
        pause.endTime = date
        save()
    }

    // MARK: Queries

    func snapshot(for day: Date) -> DailySnapshot? {
        let start = calendar.startOfDay(for: day)
        let descriptor = FetchDescriptor<DailySnapshot>(predicate: #Predicate { $0.date == start })
        return try? context.fetch(descriptor).first
    }

    var today: DailySnapshot? { snapshot(for: now()) }

    func currentStreak() -> Int { streak(on: now()) }

    /// Consecutive days with at least one break taken, up to and including `date`. Today counts
    /// once it has a break, but an empty "so far" today doesn't break the streak.
    func streak(on date: Date) -> Int {
        let snapshots = allSnapshots()
        let rested = Set(snapshots.filter { $0.breaksCompleted + $0.naturalBreaks > 0 }.map(\.date))
        var day = calendar.startOfDay(for: date)
        if !rested.contains(day), calendar.isDate(day, inSameDayAs: now()) {
            day = calendar.date(byAdding: .day, value: -1, to: day) ?? day
        }
        var streak = 0
        while rested.contains(day) {
            streak += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return streak
    }

    func days(endingOn last: Date, count: Int) -> [DayStat] {
        let end = calendar.startOfDay(for: last)
        guard let start = calendar.date(byAdding: .day, value: -(count - 1), to: end) else { return [] }
        let byDay = Dictionary(allSnapshots().filter { $0.date >= start && $0.date <= end }.map { ($0.date, $0) },
                               uniquingKeysWith: { a, _ in a })
        let today = calendar.startOfDay(for: now())
        return (0..<count).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset, to: start) else { return nil }
            let s = byDay[date]
            return DayStat(date: date, completed: s?.breaksCompleted ?? 0, skipped: s?.breaksSkipped ?? 0,
                           natural: s?.naturalBreaks ?? 0, focus: s?.totalFocusTime ?? 0, isToday: date == today)
        }
    }

    func week(containing date: Date) -> [DayStat] {
        let start = calendar.dateInterval(of: .weekOfYear, for: date)?.start ?? calendar.startOfDay(for: date)
        let last = calendar.date(byAdding: .day, value: 6, to: start) ?? date
        return days(endingOn: last, count: 7)
    }

    func recentBreaks(limit: Int = 50) -> [Session] {
        var descriptor = FetchDescriptor<Session>(
            predicate: #Predicate { $0.type != "focus" },
            sortBy: [SortDescriptor(\.startTime, order: .reverse)]
        )
        descriptor.fetchLimit = limit
        return (try? context.fetch(descriptor)) ?? []
    }

    func sessions(on day: Date) -> [Session] {
        let start = calendar.startOfDay(for: day)
        guard let end = calendar.date(byAdding: .day, value: 1, to: start) else { return [] }
        let descriptor = FetchDescriptor<Session>(
            predicate: #Predicate { $0.startTime >= start && $0.startTime < end },
            sortBy: [SortDescriptor(\.startTime)]
        )
        return (try? context.fetch(descriptor)) ?? []
    }

    /// Every day's numbers for the rings and awards: focus and breaks from the daily
    /// rollups, and the guided eye exercises finished during completed breaks.
    func ringDays() -> [RingDay] {
        var days: [Date: RingDay] = [:]
        for s in allSnapshots() {
            days[s.date] = RingDay(date: s.date, focus: s.totalFocusTime,
                                   rested: s.breaksCompleted + s.naturalBreaks, skipped: s.breaksSkipped)
        }
        let descriptor = FetchDescriptor<Session>(
            predicate: #Predicate { $0.type != "focus" && $0.outcome == "completed" && $0.exerciseIDs != "" }
        )
        for session in (try? context.fetch(descriptor)) ?? [] {
            let day = calendar.startOfDay(for: session.startTime)
            var record = days[day] ?? RingDay(date: day)
            for id in session.exerciseIDs.split(separator: ",") {
                guard let exercise = ExerciseLibrary.exercise(id: String(id)) else { continue }
                if exercise.id == ExerciseLibrary.hydrate.id { record.water += 1 }
                guard exercise.focus == .eyes else { continue }
                record.eyeExercises += 1
                if exercise.id == ExerciseLibrary.farFocus.id { record.farFocus += 1 }
                if exercise.id == ExerciseLibrary.blinkReset.id { record.blinks += 1 }
            }
            days[day] = record
        }
        return days.values.sorted { $0.date < $1.date }
    }

    func allSnapshots() -> [DailySnapshot] {
        (try? context.fetch(FetchDescriptor<DailySnapshot>(sortBy: [SortDescriptor(\.date)]))) ?? []
    }

    // MARK: Export

    func exportCSV() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        var csv = "date,breaks_completed,breaks_skipped,breaks_snoozed,natural_breaks,break_seconds,focus_seconds,longest_focus_seconds\n"
        for s in allSnapshots() {
            csv += "\(formatter.string(from: s.date)),\(s.breaksCompleted),\(s.breaksSkipped),\(s.breaksSnoozed),"
                + "\(s.naturalBreaks),\(Int(s.totalBreakTime)),\(Int(s.totalFocusTime)),\(Int(s.longestFocusStreak))\n"
        }
        return csv
    }

    func exportJSON(activity: [SegmentRecord]) throws -> Data {
        struct Export: Encodable {
            struct Day: Encodable {
                let date: Date, breaksCompleted: Int, breaksSkipped: Int, breaksSnoozed: Int
                let naturalBreaks: Int, breakSeconds: Double, focusSeconds: Double
            }
            struct Segment: Encodable {
                let start: Date, end: Date, app: String, bundleID: String, category: String
                let title: String?, domain: String?, context: String?
            }
            let exportedAt: Date
            let days: [Day]
            let activity: [Segment]
        }
        let export = Export(
            exportedAt: now(),
            days: allSnapshots().map {
                .init(date: $0.date, breaksCompleted: $0.breaksCompleted, breaksSkipped: $0.breaksSkipped,
                      breaksSnoozed: $0.breaksSnoozed, naturalBreaks: $0.naturalBreaks,
                      breakSeconds: $0.totalBreakTime, focusSeconds: $0.totalFocusTime)
            },
            activity: activity.map {
                .init(start: $0.start, end: $0.end, app: $0.appName, bundleID: $0.bundleID,
                      category: $0.category.rawValue, title: $0.title, domain: $0.domain, context: $0.context)
            }
        )
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        return try encoder.encode(export)
    }

    // MARK: Helpers

    private func update(on date: Date, _ change: (DailySnapshot) -> Void) {
        let start = calendar.startOfDay(for: date)
        let snapshot = snapshot(for: start) ?? {
            let new = DailySnapshot(date: start, goalTarget: goalProvider())
            context.insert(new)
            return new
        }()
        change(snapshot)
        save()
    }

    private func save() {
        do { try context.save() } catch { print("StatsStore: save failed: \(error)") }
        revision += 1
    }
}
