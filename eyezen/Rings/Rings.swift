import Foundation

/// How far along the day's three rings are, as fractions of each goal. A ring is closed at
/// 1 and keeps counting past it.
nonisolated struct DayRings: Equatable, Sendable {
    /// Time focused, out of the focus goal.
    var focus: Double
    /// Breaks taken, out of the daily break goal.
    var rest: Double
    /// Guided eye exercises finished, out of the eyes goal.
    var eyes: Double

    static let empty = DayRings(focus: 0, rest: 0, eyes: 0)

    var allClosed: Bool { focus >= 1 && rest >= 1 && eyes >= 1 }

    /// How many of the three rings are still open.
    var openCount: Int { [focus, rest, eyes].filter { $0 < 1 }.count }

    /// How far along the day is overall, 0...1, counting each ring up to closed.
    var overall: Double { (min(1, focus) + min(1, rest) + min(1, eyes)) / 3 }
}

/// What closes each ring.
nonisolated struct RingGoals: Equatable, Sendable {
    var focus: TimeInterval
    var rest: Int
    var eyes: Int

    static let standard = RingGoals(focus: 4 * 3600, rest: 12, eyes: 6)
}

/// One day's numbers behind the rings and awards.
nonisolated struct RingDay: Equatable, Sendable {
    /// The start of the day.
    var date: Date
    var focus: TimeInterval = 0
    /// Breaks taken: completed, or stepped away long enough to count.
    var rested: Int = 0
    var skipped: Int = 0
    /// Guided eye exercises finished during completed breaks.
    var eyeExercises: Int = 0
    /// Look-into-the-distance exercises finished during completed breaks.
    var farFocus: Int = 0
    /// Blink exercises finished during completed breaks.
    var blinks: Int = 0
    /// Water breaks: the drink-some-water step finished during a completed long break.
    var water: Int = 0

    func rings(_ goals: RingGoals) -> DayRings {
        DayRings(
            focus: goals.focus > 0 ? focus / goals.focus : 0,
            rest: goals.rest > 0 ? Double(rested) / Double(goals.rest) : 0,
            eyes: goals.eyes > 0 ? Double(eyeExercises) / Double(goals.eyes) : 0
        )
    }
}

/// Streaks over a run of days. Pure, so it's unit-tested.
nonisolated enum RingStreaks {
    /// Consecutive days, ending today, where `holds` is true. Today counts once it holds, but a
    /// today that hasn't yet doesn't break the streak, so a morning shows yesterday's run.
    static func current(_ days: [RingDay], today: Date, calendar: Calendar = .current,
                        where holds: (RingDay) -> Bool) -> Int {
        let byDay = Dictionary(days.map { (calendar.startOfDay(for: $0.date), $0) }, uniquingKeysWith: { a, _ in a })
        var day = calendar.startOfDay(for: today)
        if !(byDay[day].map(holds) ?? false) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: day) else { return 0 }
            day = yesterday
        }
        var count = 0
        while let record = byDay[day], holds(record) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = previous
        }
        return count
    }

    /// The first day a run of `length` consecutive days where `holds` is true was completed.
    static func firstRun(of length: Int, in days: [RingDay], calendar: Calendar = .current,
                         where holds: (RingDay) -> Bool) -> Date? {
        var run = 0
        var previous: Date?
        for record in days.sorted(by: { $0.date < $1.date }) {
            let day = calendar.startOfDay(for: record.date)
            let follows = previous.flatMap { calendar.date(byAdding: .day, value: 1, to: $0) } == day
            run = holds(record) ? (follows ? run + 1 : 1) : 0
            previous = day
            if run >= length { return day }
        }
        return nil
    }
}
