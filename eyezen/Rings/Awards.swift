import Foundation

/// An award: what it's for and how its medal looks.
nonisolated struct Award: Identifiable, Equatable, Hashable, Sendable {
    enum Shape: String, Sendable { case circle, hexagon, octagon, square, burst, shield }
    enum Palette: String, Sendable { case green, blue, amber, violet, ink }
    enum Icon: String, Sendable { case eye, rings, target, eagle, monthRings, mountain, horizon, none }

    let id: String
    let title: String
    let description: String
    let shape: Shape
    let palette: Palette
    let icon: Icon
    /// Text on the medal, like "7" or "100".
    var label: String = ""
    /// Earned again and again (a perfect day); the rest are earned once.
    var repeats = false
}

/// Where an award stands.
nonisolated struct AwardProgress: Equatable, Sendable {
    let award: Award
    /// The rules say it's earned, from the history at hand.
    var earned: Bool
    /// 0...1 towards earning it (1 once earned).
    var fraction: Double
    /// "5 of 7 days".
    var detail: String
    /// "2 more days", for the next award to go for.
    var remaining: String
    /// The day it was first earned, when the history shows it.
    var earnedOn: Date?
    /// The last day it was earned, for awards that repeat.
    var lastEarnedOn: Date?
    /// Times earned, for awards that repeat.
    var count = 0
}

/// The awards and their rules. Pure, so it's unit-tested.
enum AwardCatalog {
    static let firstLook = Award(id: "first-look", title: "First look",
                                 description: "You took your first break and looked away from the screen.",
                                 shape: .circle, palette: .green, icon: .eye)
    static let perfectDay = Award(id: "perfect-day", title: "Perfect day",
                                  description: "You closed all three rings in one day.",
                                  shape: .burst, palette: .ink, icon: .rings, repeats: true)
    static let weekOfRest = Award(id: "week-of-rest", title: "Week of rest",
                                  description: "You closed your Rest ring seven days in a row.",
                                  shape: .hexagon, palette: .blue, icon: .eye, label: "7")
    static let deepFocus = Award(id: "deep-focus", title: "Deep focus",
                                 description: "Two hours of focus in a day without skipping a single break.",
                                 shape: .shield, palette: .green, icon: .target)
    static let century = Award(id: "century", title: "Century",
                               description: "One hundred breaks taken. Your eyes have had a lot of rest.",
                               shape: .octagon, palette: .violet, icon: .none, label: "100")
    static let eagleEye = Award(id: "eagle-eye", title: "Eagle eye",
                                description: "Close your Eyes ring seven days in a row.",
                                shape: .octagon, palette: .amber, icon: .eagle)
    static let longView = Award(id: "long-view", title: "The long view",
                                description: "Close every ring 30 days in a row.",
                                shape: .burst, palette: .blue, icon: .mountain)
    static let farSighted = Award(id: "far-sighted", title: "Far sighted",
                                  description: "Do the look-into-the-distance exercise fifty times.",
                                  shape: .circle, palette: .amber, icon: .horizon)

    /// The month's award: close every ring on this many days of it.
    static let monthTarget = 20

    static func month(_ date: Date, calendar: Calendar = .current) -> Award {
        let components = calendar.dateComponents([.year, .month], from: date)
        let start = calendar.date(from: components) ?? date
        let name = start.formatted(.dateTime.month(.wide))
        return Award(id: String(format: "month-%04d-%02d", components.year ?? 0, components.month ?? 0),
                     title: "\(name) rings",
                     description: "Close every ring on \(monthTarget) days in \(name). A new one each month.",
                     shape: .square, palette: .ink, icon: .monthRings,
                     label: start.formatted(.dateTime.month(.abbreviated)).uppercased())
    }

    /// Every award's progress, in gallery order: the eight standing awards, then this
    /// month's, then the months already earned, newest first.
    static func evaluate(days: [RingDay], goals: RingGoals, today: Date, calendar: Calendar = .current) -> [AwardProgress] {
        let sorted = days.sorted { $0.date < $1.date }
        let todayStart = calendar.startOfDay(for: today)
        let todayRecord = sorted.last { calendar.isDate($0.date, inSameDayAs: todayStart) } ?? RingDay(date: todayStart)
        let closed: (RingDay) -> Bool = { $0.rings(goals).allClosed }
        let restClosed: (RingDay) -> Bool = { $0.rings(goals).rest >= 1 }
        let eyesClosed: (RingDay) -> Bool = { $0.rings(goals).eyes >= 1 }

        /// The day a running total first reached `target`.
        func reached(_ target: Int, _ value: (RingDay) -> Int) -> (total: Int, on: Date?) {
            var total = 0
            var on: Date?
            for day in sorted {
                total += value(day)
                if on == nil, total >= target { on = day.date }
            }
            return (total, on)
        }

        func streakAward(_ award: Award, length: Int, holds: (RingDay) -> Bool) -> AwardProgress {
            let first = RingStreaks.firstRun(of: length, in: sorted, calendar: calendar, where: holds)
            let current = RingStreaks.current(sorted, today: today, calendar: calendar, where: holds)
            let shown = first == nil ? min(current, length) : length
            return AwardProgress(award: award, earned: first != nil, fraction: Double(shown) / Double(length),
                                 detail: "\(shown) of \(length) days", remaining: more(length - shown, "day"),
                                 earnedOn: first)
        }

        func totalAward(_ award: Award, target: Int, unit: String, value: (RingDay) -> Int) -> AwardProgress {
            let (total, on) = reached(target, value)
            let shown = min(total, target)
            return AwardProgress(award: award, earned: on != nil, fraction: Double(shown) / Double(target),
                                 detail: unit.isEmpty ? "\(shown) of \(target)" : "\(shown) of \(target) \(unit)",
                                 remaining: "\(target - shown) to go", earnedOn: on)
        }

        var results: [AwardProgress] = []

        let firstBreak = sorted.first { $0.rested > 0 }
        results.append(AwardProgress(award: firstLook, earned: firstBreak != nil, fraction: firstBreak == nil ? 0 : 1,
                                     detail: firstBreak == nil ? "Take your first break" : "Earned",
                                     remaining: "Take a break", earnedOn: firstBreak?.date))

        let perfect = sorted.filter(closed)
        let todayRings = todayRecord.rings(goals)
        results.append(AwardProgress(
            award: perfectDay, earned: !perfect.isEmpty,
            fraction: perfect.isEmpty ? todayRings.overall : 1,
            detail: perfect.isEmpty ? ringsLeft(todayRings.openCount) : (perfect.count == 1 ? "Earned once" : "Earned \(perfect.count) times"),
            remaining: ringsLeft(todayRings.openCount),
            earnedOn: perfect.first?.date, lastEarnedOn: perfect.last?.date, count: perfect.count
        ))

        results.append(streakAward(weekOfRest, length: 7, holds: restClosed))

        let deepDay = sorted.first { $0.focus >= 2 * 3600 && $0.skipped == 0 }
        let towardsDeep = todayRecord.skipped == 0 ? min(1, todayRecord.focus / (2 * 3600)) : 0
        results.append(AwardProgress(
            award: deepFocus, earned: deepDay != nil, fraction: deepDay == nil ? towardsDeep : 1,
            detail: deepDay != nil ? "Earned"
                : (todayRecord.skipped > 0 ? "A break was skipped today. Try again tomorrow."
                                           : "\(Format.duration(todayRecord.focus)) of 2h today"),
            remaining: "\(Format.duration(max(0, 2 * 3600 - todayRecord.focus))) to go", earnedOn: deepDay?.date
        ))

        results.append(totalAward(century, target: 100, unit: "breaks") { $0.rested })
        results.append(streakAward(eagleEye, length: 7, holds: eyesClosed))

        // This month's award, then the months earned before it.
        let thisMonth = month(today, calendar: calendar)
        results.append(monthAward(thisMonth, of: today, days: sorted, closed: closed, today: today, calendar: calendar))

        results.append(streakAward(longView, length: 30, holds: closed))
        results.append(totalAward(farSighted, target: 50, unit: "") { $0.farFocus })

        // Earlier months whose award was earned.
        var months = Set<Date>()
        for day in sorted {
            if let start = calendar.dateInterval(of: .month, for: day.date)?.start,
               !calendar.isDate(start, equalTo: today, toGranularity: .month) {
                months.insert(start)
            }
        }
        for start in months.sorted(by: >) {
            let progress = monthAward(month(start, calendar: calendar), of: start, days: sorted, closed: closed,
                                      today: today, calendar: calendar)
            if progress.earned { results.append(progress) }
        }
        return results
    }

    private static func monthAward(_ award: Award, of date: Date, days: [RingDay], closed: (RingDay) -> Bool,
                                   today: Date, calendar: Calendar) -> AwardProgress {
        let inMonth = days.filter { calendar.isDate($0.date, equalTo: date, toGranularity: .month) }
        var count = 0
        var on: Date?
        for day in inMonth where closed(day) {
            count += 1
            if count == monthTarget { on = day.date }
        }
        let shown = min(count, monthTarget)
        var detail = "\(shown) of \(monthTarget) days"
        if on == nil, calendar.isDate(date, equalTo: today, toGranularity: .month),
           let end = calendar.dateInterval(of: .month, for: today)?.end,
           let left = calendar.dateComponents([.day], from: calendar.startOfDay(for: today), to: end).day {
            detail += left == 1 ? ", today is the last day of the month" : ", \(left) days left this month"
        }
        return AwardProgress(award: award, earned: on != nil, fraction: Double(shown) / Double(monthTarget),
                             detail: detail, remaining: more(monthTarget - shown, "day"), earnedOn: on)
    }

    private static func more(_ count: Int, _ unit: String) -> String {
        count == 1 ? "1 more \(unit)" : "\(count) more \(unit)s"
    }

    private static func ringsLeft(_ open: Int) -> String {
        switch open {
        case 0: "Every ring closed today"
        case 1: "1 ring to close today"
        default: "\(open) rings to close today"
        }
    }

    /// The award to go for next: the closest one not yet earned, leaving out the month's and
    /// a perfect day, which the rings already show.
    static func next(in progress: [AwardProgress]) -> AwardProgress? {
        progress
            .filter { !$0.earned && $0.award.id != perfectDay.id && !$0.award.id.hasPrefix("month-") && $0.award.id != firstLook.id }
            .max { $0.fraction < $1.fraction }
    }
}
