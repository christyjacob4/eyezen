import Foundation

/// An award: what earns it and how its medal looks.
nonisolated struct Award: Identifiable, Equatable, Hashable, Sendable {
    /// The five kinds of award. Each has its own medal shape.
    enum Family: String, CaseIterable, Sendable {
        case milestone, daily, streak, limited, special

        var title: String {
            switch self {
            case .milestone: "Milestones"
            case .daily: "Daily feats"
            case .streak: "Streaks"
            case .limited: "Limited editions"
            case .special: "Specials"
            }
        }

        /// One award of this kind, for labels: "Milestone".
        var singular: String {
            switch self {
            case .milestone: "Milestone"
            case .daily: "Daily feat"
            case .streak: "Streak"
            case .limited: "Limited edition"
            case .special: "Special"
            }
        }

        var blurb: String {
            switch self {
            case .milestone: "Earned again each time you reach the next one."
            case .daily: "For the days that go especially well."
            case .streak: "Keep it going, then do it again."
            case .limited: "A new award each month, only that month."
            case .special: "Once-in-a-while moments."
            }
        }
    }

    enum Shape: String, Sendable { case coin, hexagon, octagon, burst, rosette, shield }
    enum Metal: String, Sendable { case gold, silver, rose, bronze, platinum, graphite }
    enum Enamel: String, Sendable { case green, blue, amber, teal, violet, rose, midnight, ember, forest, ice, ruby, wine }

    /// What's raised in the middle of the medal.
    enum Emblem: Hashable, Sendable {
        case text(String)
        /// An SF Symbol.
        case symbol(String)
        /// The three rings around the pupil.
        case rings
    }

    let id: String
    let title: String
    /// What earns it, short enough for a card: "Every 20 hours of focus".
    let rule: String
    /// A sentence for the detail view and the share picture, once it's earned.
    let description: String
    /// How to earn it, for the detail view before it's earned. Nil when the description
    /// already reads either way ("You earn this every 20 hours of focus.").
    var goal: String? = nil
    let family: Family
    let shape: Shape
    let metal: Metal
    var enamel: Enamel?
    let emblem: Emblem
    /// Lettering around a coin's rim.
    var arcTop: String?
    var arcBottom: String?
    /// Earned again and again, with a count on the medal; the rest are earned once.
    var repeats = true

    /// The sentence to show: what you did once it's earned, how to earn it before.
    func sentence(earned: Bool) -> String { earned ? description : goal ?? description }
}

/// Where an award stands.
nonisolated struct AwardProgress: Equatable, Sendable {
    let award: Award
    /// The day of each time it was earned, oldest first.
    var instances: [Date] = []
    /// Times earned. Usually `instances.count`; more if earlier ones were kept after the
    /// history behind them was trimmed.
    var count = 0
    /// 0...1 towards the next one (or the first).
    var fraction: Double
    /// Progress towards the next one: "12 of 20 hours", "4 of 7 days this week".
    var detail: String
    /// What's left, for the next-award chip: "8 hours to go".
    var remaining: String
    /// What the count adds up to, for milestones: "140 hours so far". Empty otherwise.
    var summary = ""

    init(award: Award, instances: [Date] = [], fraction: Double, detail: String, remaining: String, summary: String = "") {
        self.award = award
        self.instances = instances
        self.count = instances.count
        self.fraction = fraction
        self.detail = detail
        self.remaining = remaining
        self.summary = summary
    }

    var earned: Bool { count > 0 }
    var earnedOn: Date? { instances.first }
    var lastEarnedOn: Date? { instances.last }
}

/// The awards and their rules. Pure, so it's unit-tested.
enum AwardCatalog {
    // MARK: Milestones: coins, earned again at every step

    static let focusHours = Award(id: "focus-hours", title: "Focus Hours", rule: "Every 20 hours of focus",
                                  description: "You earn this every 20 hours of focus.",
                                  family: .milestone, shape: .coin, metal: .gold, emblem: .text("20"),
                                  arcTop: "FOCUS", arcBottom: "HOURS")
    static let century = Award(id: "century", title: "Century", rule: "Every 100 breaks",
                               description: "You earn this every hundred breaks.",
                               family: .milestone, shape: .coin, metal: .silver, emblem: .text("100"), arcTop: "BREAKS")
    static let eyeCare = Award(id: "eye-care", title: "Eye Care", rule: "Every 50 guided exercises",
                               description: "You earn this every fifty guided eye exercises.",
                               family: .milestone, shape: .coin, metal: .rose, emblem: .text("50"), arcTop: "EXERCISES")
    static let farSighted = Award(id: "far-sighted", title: "Far Sighted", rule: "Every 25 looks into the distance",
                                  description: "You earn this every 25 times you look into the distance.",
                                  family: .milestone, shape: .coin, metal: .bronze, emblem: .symbol("mountain.2.fill"),
                                  arcTop: "DISTANCE")
    static let blinkReset = Award(id: "blink-reset", title: "Blink Reset", rule: "Every 50 blink exercises",
                                  description: "You earn this every fifty blink exercises.",
                                  family: .milestone, shape: .coin, metal: .platinum,
                                  emblem: .symbol("eye.half.closed.fill"), arcTop: "BLINK")

    // MARK: Daily feats: hexagons, earned on every day that qualifies

    static let perfectDay = Award(id: "perfect-day", title: "Perfect Day", rule: "Every ring closed in a day",
                                  description: "You closed all three rings in one day.", goal: "Close all three rings in one day.",
                                  family: .daily, shape: .hexagon, metal: .gold, enamel: .midnight, emblem: .rings)
    static let doubleFocus = Award(id: "double-focus", title: "Double Focus", rule: "Twice your focus goal",
                                   description: "You focused for twice your daily goal.", goal: "Focus for twice your daily goal in one day.",
                                   family: .daily, shape: .hexagon, metal: .gold, enamel: .green, emblem: .text("2×"))
    static let doubleRest = Award(id: "double-rest", title: "Double Rest", rule: "Twice your break goal",
                                  description: "You took twice as many breaks as your daily goal.", goal: "Take twice as many breaks as your daily goal in one day.",
                                  family: .daily, shape: .hexagon, metal: .silver, enamel: .blue, emblem: .text("2×"))
    static let doubleEyes = Award(id: "double-eyes", title: "Double Eyes", rule: "Twice your exercise goal",
                                  description: "You did twice your daily eye exercises.", goal: "Do twice your daily eye exercises in one day.",
                                  family: .daily, shape: .hexagon, metal: .gold, enamel: .amber, emblem: .text("2×"))
    static let deepDive = Award(id: "deep-dive", title: "Deep Dive", rule: "Two hours, no break skipped",
                                description: "Two hours of focus in a day without skipping a single break.",
                                family: .daily, shape: .hexagon, metal: .platinum, enamel: .teal, emblem: .symbol("scope"))
    static let clearEyes = Award(id: "clear-eyes", title: "Clear Eyes", rule: "Rested through every break",
                                 description: "You rested through every break that came up, at least six of them.", goal: "Rest through every break that comes up in a day, at least six of them.",
                                 family: .daily, shape: .hexagon, metal: .silver, enamel: .ice, emblem: .symbol("eye.fill"))
    static let twenty = Award(id: "twenty", title: "20·20·20", rule: "Twenty look-aways in a day",
                              description: "You looked away from the screen twenty times in one day.", goal: "Look away from the screen twenty times in one day.",
                              family: .daily, shape: .hexagon, metal: .gold, enamel: .violet, emblem: .text("20"))

    // MARK: Streaks: crests, earned again with every run

    static let perfectWeek = Award(id: "perfect-week", title: "Perfect Week", rule: "Every ring, seven days running",
                                   description: "You closed every ring every day of a week.", goal: "Close every ring every day of a week.",
                                   family: .streak, shape: .shield, metal: .gold, enamel: .forest, emblem: .text("7"))
    static let restStreak = Award(id: "rest-streak", title: "Rest Streak", rule: "Rest ring 30 days running",
                                  description: "You closed your Rest ring thirty days in a row.", goal: "Close your Rest ring thirty days in a row.",
                                  family: .streak, shape: .shield, metal: .silver, enamel: .blue, emblem: .text("30"))
    static let newRecord = Award(id: "new-record", title: "New Record", rule: "Beat your longest streak",
                                 description: "You beat your longest run of days with every ring closed.", goal: "Beat your longest run of days with every ring closed.",
                                 family: .streak, shape: .shield, metal: .platinum, enamel: .ruby, emblem: .symbol("crown.fill"))
    static let focusStreak = Award(id: "focus-streak", title: "Focus Streak", rule: "Focus ring 30 days running",
                                   description: "You closed your Focus ring thirty days in a row.", goal: "Close your Focus ring thirty days in a row.",
                                   family: .streak, shape: .shield, metal: .gold, enamel: .green, emblem: .text("30"))
    static let perfectMonth = Award(id: "perfect-month", title: "Perfect Month", rule: "Every ring, every day of a month",
                                    description: "You closed every ring on every day of a month.", goal: "Close every ring on every day of a month.",
                                    family: .streak, shape: .shield, metal: .gold, enamel: .midnight, emblem: .symbol("flame.fill"))

    // MARK: Specials

    static let firstLook = Award(id: "first-look", title: "First Look", rule: "Your first break",
                                 description: "You took your first break and looked away from the screen.", goal: "Take your first break and look away from the screen.",
                                 family: .special, shape: .rosette, metal: .gold, enamel: .green, emblem: .symbol("eye.fill"),
                                 repeats: false)
    static let weekendRest = Award(id: "weekend-rest", title: "Weekend Rest", rule: "Rest ring on Saturday and Sunday",
                                   description: "You closed your Rest ring on both days of a weekend.", goal: "Close your Rest ring on both days of a weekend.",
                                   family: .special, shape: .octagon, metal: .silver, enamel: .teal, emblem: .symbol("sun.max.fill"))
    static let wellWatered = Award(id: "well-watered", title: "Well Watered", rule: "Twenty water breaks",
                                   description: "You earn this every twenty times you drink water on a break.",
                                   family: .special, shape: .octagon, metal: .rose, enamel: .blue, emblem: .symbol("drop.fill"))
    static let oneYear = Award(id: "one-year", title: "One Year", rule: "A year with Eyezen",
                               description: "A whole year of looking after your eyes with Eyezen.", goal: "Look after your eyes with Eyezen for a whole year.",
                               family: .special, shape: .rosette, metal: .platinum, enamel: .violet, emblem: .symbol("infinity"),
                               repeats: false)

    /// Every standing award, in gallery order. The month's awards come between streaks and specials.
    static let standing: [Award] = [
        focusHours, century, eyeCare, farSighted, blinkReset,
        perfectDay, doubleFocus, doubleRest, doubleEyes, deepDive, clearEyes, twenty,
        perfectWeek, restStreak, newRecord, focusStreak, perfectMonth,
        firstLook, weekendRest, wellWatered, oneYear,
    ]

    /// Awards from earlier versions and the ones that replaced them.
    static let renamed: [String: String] = ["deep-focus": deepDive.id]

    // MARK: Limited editions: sunbursts, one a month

    /// Days with every ring closed that earn the month's award.
    static let monthTarget = 20

    /// Each month's metal and enamel.
    private static let monthLooks: [(Award.Metal, Award.Enamel)] = [
        (.platinum, .midnight), (.rose, .ruby), (.gold, .green), (.silver, .teal), (.rose, .violet), (.gold, .amber),
        (.silver, .blue), (.bronze, .amber), (.gold, .forest), (.bronze, .ember), (.rose, .wine), (.silver, .ice),
    ]

    static func month(_ date: Date, calendar: Calendar = .current) -> Award {
        let components = calendar.dateComponents([.year, .month], from: date)
        let start = calendar.date(from: components) ?? date
        let name = start.formatted(.dateTime.month(.wide))
        let look = monthLooks[max(0, min(11, (components.month ?? 1) - 1))]
        return Award(id: monthID(components), title: "\(name) Rings", rule: "Every ring on \(monthTarget) days",
                     description: "You closed every ring on \(monthTarget) days in \(name). Only that month.",
                     goal: "Close every ring on \(monthTarget) days in \(name). It's only around that month.",
                     family: .limited, shape: .burst, metal: look.0, enamel: look.1,
                     emblem: .text(start.formatted(.dateTime.month(.abbreviated)).uppercased()), repeats: false)
    }

    static func monthID(_ components: DateComponents) -> String {
        String(format: "month-%04d-%02d", components.year ?? 0, components.month ?? 0)
    }

    // MARK: Evaluating

    /// Every award's progress, in gallery order: milestones, daily feats, streaks, then the
    /// months (earned ones, this month, next month), then specials.
    static func evaluate(days: [RingDay], goals: RingGoals, today: Date, calendar: Calendar = .current) -> [AwardProgress] {
        let sorted = days.sorted { $0.date < $1.date }
        let todayStart = calendar.startOfDay(for: today)
        let todayRecord = sorted.last { calendar.isDate($0.date, inSameDayAs: todayStart) } ?? RingDay(date: todayStart)
        let todayRings = todayRecord.rings(goals)
        let closed: (RingDay) -> Bool = { $0.rings(goals).allClosed }
        let byDay = Dictionary(sorted.map { (calendar.startOfDay(for: $0.date), $0) }, uniquingKeysWith: { _, b in b })
        let rules = AwardRules(sorted: sorted, byDay: byDay, today: todayStart, calendar: calendar)

        var results: [AwardProgress] = []

        // Milestones.
        results.append(rules.milestone(focusHours, step: 20 * 3600, measure: .hours) { $0.focus })
        results.append(rules.milestone(century, step: 100, measure: .count("break", "breaks")) { Double($0.rested) })
        results.append(rules.milestone(eyeCare, step: 50, measure: .count("exercise", "exercises")) { Double($0.eyeExercises) })
        results.append(rules.milestone(farSighted, step: 25, measure: .count("look", "looks")) { Double($0.farFocus) })
        results.append(rules.milestone(blinkReset, step: 50, measure: .count("blink exercise", "blink exercises")) { Double($0.blinks) })

        // Daily feats.
        let focusGoal = goals.focus
        results.append(rules.daily(perfectDay, holds: closed,
                                   today: (todayRings.overall, ringsLeft(todayRings.openCount), ringsLeft(todayRings.openCount))))
        results.append(rules.daily(doubleFocus, holds: { $0.focus >= 2 * focusGoal },
                                   today: (todayRecord.focus / (2 * focusGoal),
                                           "\(Format.duration(todayRecord.focus)) of \(Format.duration(2 * focusGoal)) today",
                                           "\(Format.duration(max(0, 2 * focusGoal - todayRecord.focus))) to go today")))
        results.append(rules.daily(doubleRest, holds: { $0.rested >= 2 * goals.rest },
                                   today: (Double(todayRecord.rested) / Double(2 * goals.rest),
                                           "\(todayRecord.rested) of \(2 * goals.rest) breaks today",
                                           "\(max(0, 2 * goals.rest - todayRecord.rested)) breaks to go today")))
        results.append(rules.daily(doubleEyes, holds: { $0.eyeExercises >= 2 * goals.eyes },
                                   today: (Double(todayRecord.eyeExercises) / Double(2 * goals.eyes),
                                           "\(todayRecord.eyeExercises) of \(2 * goals.eyes) exercises today",
                                           "\(max(0, 2 * goals.eyes - todayRecord.eyeExercises)) exercises to go today")))
        let deepGoal: TimeInterval = 2 * 3600
        results.append(rules.daily(deepDive, holds: { $0.focus >= deepGoal && $0.skipped == 0 },
                                   today: todayRecord.skipped > 0
                                       ? (0, "A break was skipped today. Try again tomorrow.", "Tomorrow")
                                       : (todayRecord.focus / deepGoal,
                                          "\(Format.duration(todayRecord.focus)) of 2h today",
                                          "\(Format.duration(max(0, deepGoal - todayRecord.focus))) to go today")))
        results.append(rules.daily(clearEyes, holds: { $0.skipped == 0 && $0.rested >= clearEyesMinimum },
                                   today: todayRecord.skipped > 0
                                       ? (0, "A break was skipped today. Try again tomorrow.", "Tomorrow")
                                       : (Double(todayRecord.rested) / Double(clearEyesMinimum),
                                          "\(todayRecord.rested) of \(clearEyesMinimum) breaks today, none skipped",
                                          "\(max(0, clearEyesMinimum - todayRecord.rested)) breaks to go today")))
        results.append(rules.daily(twenty, holds: { $0.rested >= 20 },
                                   today: (Double(todayRecord.rested) / 20, "\(todayRecord.rested) of 20 look-aways today",
                                           "\(max(0, 20 - todayRecord.rested)) look-aways to go today")))

        // Streaks.
        results.append(rules.perfectWeek(perfectWeek, closed: closed))
        results.append(rules.runs(restStreak, length: 30) { $0.rings(goals).rest >= 1 })
        results.append(rules.newRecord(newRecord, closed: closed))
        results.append(rules.runs(focusStreak, length: 30) { $0.rings(goals).focus >= 1 })
        results.append(rules.perfectMonth(perfectMonth, closed: closed))

        // Limited editions: the months earned before this one, this month, and next month.
        var months = Set<Date>()
        for day in sorted {
            if let start = calendar.dateInterval(of: .month, for: day.date)?.start,
               !calendar.isDate(start, equalTo: today, toGranularity: .month) {
                months.insert(start)
            }
        }
        for start in months.sorted() {
            let progress = rules.month(month(start, calendar: calendar), of: start, closed: closed)
            if progress.earned { results.append(progress) }
        }
        results.append(rules.month(month(today, calendar: calendar), of: today, closed: closed))
        if let next = calendar.date(byAdding: .month, value: 1, to: today),
           let start = calendar.dateInterval(of: .month, for: next)?.start {
            results.append(AwardProgress(award: month(start, calendar: calendar), fraction: 0,
                                         detail: "Starts \(start.formatted(.dateTime.day().month(.wide)))", remaining: ""))
        }

        // Specials.
        let firstBreak = sorted.first { $0.rested > 0 }
        results.append(AwardProgress(award: firstLook, instances: firstBreak.map { [$0.date] } ?? [],
                                     fraction: firstBreak == nil ? 0 : 1,
                                     detail: firstBreak == nil ? "Take your first break" : "Earned", remaining: "Take a break"))
        results.append(rules.weekends(weekendRest) { $0.rings(goals).rest >= 1 })
        results.append(rules.milestone(wellWatered, step: 20, measure: .count("water break", "water breaks")) { Double($0.water) })
        results.append(rules.oneYear(oneYear))
        return results
    }

    /// Breaks needed in a day, none skipped, for Clear Eyes.
    static let clearEyesMinimum = 6

    /// The award to go for next: the closest one, leaving out the month's, a perfect day
    /// (the rings already show both) and the once-only specials.
    static func next(in progress: [AwardProgress]) -> AwardProgress? {
        progress
            .filter { $0.award.family != .limited && $0.award.repeats && $0.award.id != perfectDay.id && $0.fraction < 1 }
            .max { $0.fraction < $1.fraction }
    }

    static func ringsLeft(_ open: Int) -> String {
        switch open {
        case 0: "Every ring closed today"
        case 1: "1 ring to close today"
        default: "\(open) rings to close today"
        }
    }

    static func more(_ count: Int, _ unit: String) -> String {
        count == 1 ? "1 more \(unit)" : "\(count) more \(unit)s"
    }
}

/// The rules behind each kind of award, over a sorted run of days.
struct AwardRules {
    let sorted: [RingDay]
    let byDay: [Date: RingDay]
    let today: Date
    let calendar: Calendar

    enum Measure {
        case hours
        case count(String, String)

        func text(_ value: Double) -> String {
            switch self {
            case .hours:
                let hours = Int(value / 3600)
                return hours == 1 ? "1 hour" : "\(hours) hours"
            case .count(let one, let many):
                let n = Int(value)
                return n == 1 ? "1 \(one)" : "\(n) \(many)"
            }
        }

        /// "12 of 20 hours": the number alone, then the full step.
        func of(_ value: Double, _ step: Double) -> String {
            let number = switch self {
            case .hours: "\(Int(value / 3600))"
            case .count: "\(Int(value))"
            }
            return "\(number) of \(text(step))"
        }
    }

    /// Earned at every `step` of a running total, each dated the day the total crossed it.
    func milestone(_ award: Award, step: Double, measure: Measure, value: (RingDay) -> Double) -> AwardProgress {
        var total = 0.0
        var next = step
        var dates: [Date] = []
        for day in sorted {
            total += value(day)
            while total >= next {
                dates.append(day.date)
                next += step
            }
        }
        let into = total - Double(dates.count) * step
        return AwardProgress(award: award, instances: dates, fraction: into / step,
                             detail: measure.of(into, step) + (dates.isEmpty ? "" : " towards the next"),
                             remaining: "\(measure.text(step - into)) to go",
                             summary: "\(measure.text(total)) so far")
    }

    /// Earned on every day where `holds` is true.
    func daily(_ award: Award, holds: (RingDay) -> Bool, today progress: (Double, String, String)) -> AwardProgress {
        let dates = sorted.filter(holds).map(\.date)
        let earnedToday = dates.last.map { calendar.isDate($0, inSameDayAs: today) } ?? false
        return AwardProgress(award: award, instances: dates,
                             fraction: earnedToday ? 1 : min(1, max(0, progress.0)),
                             detail: earnedToday ? "Earned today" : progress.1, remaining: progress.2)
    }

    /// Earned for every calendar week with every ring closed every day.
    func perfectWeek(_ award: Award, closed: (RingDay) -> Bool) -> AwardProgress {
        var weeks = Set<Date>()
        for day in sorted {
            if let start = calendar.dateInterval(of: .weekOfYear, for: day.date)?.start { weeks.insert(start) }
        }
        var dates: [Date] = []
        for start in weeks.sorted() {
            let week = (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }
            guard let last = week.last, last <= today else { continue }
            if week.allSatisfy({ byDay[$0].map(closed) ?? false }) { dates.append(last) }
        }
        // This week so far.
        let start = calendar.dateInterval(of: .weekOfYear, for: today)?.start ?? today
        let soFar = (0..<7).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }.filter { $0 <= today }
        let missed = soFar.contains { $0 < today && !(byDay[$0].map(closed) ?? false) }
        let done = soFar.filter { byDay[$0].map(closed) ?? false }.count
        return AwardProgress(award: award, instances: dates, fraction: missed ? 0 : Double(done) / 7,
                             detail: missed ? "A day was missed this week. Next week is a fresh start." : "\(done) of 7 days this week",
                             remaining: missed ? "Next week" : AwardCatalog.more(7 - done, "day"))
    }

    /// Earned for every `length` days in a row where `holds` is true; a run of 65 days earns two.
    func runs(_ award: Award, length: Int, holds: (RingDay) -> Bool) -> AwardProgress {
        var dates: [Date] = []
        var run = 0
        var previous: Date?
        for record in sorted {
            let day = calendar.startOfDay(for: record.date)
            let follows = previous.flatMap { calendar.date(byAdding: .day, value: 1, to: $0) } == day
            run = holds(record) ? (follows ? run + 1 : 1) : 0
            previous = day
            if run > 0, run.isMultiple(of: length) { dates.append(day) }
        }
        let current = RingStreaks.current(sorted, today: today, calendar: calendar, where: holds) % length
        return AwardProgress(award: award, instances: dates, fraction: Double(current) / Double(length),
                             detail: "\(current) of \(length) days", remaining: AwardCatalog.more(length - current, "day"))
    }

    /// Earned each time a run of days with every ring closed beats the longest run before
    /// it, once that earlier run is at least three days. Once per run.
    func newRecord(_ award: Award, closed: (RingDay) -> Bool) -> AwardProgress {
        var dates: [Date] = []
        var best = 0
        var bestBeforeRun = 0
        var run = 0
        var previous: Date?
        var beatenThisRun = false
        for record in sorted {
            let day = calendar.startOfDay(for: record.date)
            let follows = previous.flatMap { calendar.date(byAdding: .day, value: 1, to: $0) } == day
            previous = day
            guard closed(record) else {
                run = 0
                continue
            }
            if !follows || run == 0 {
                run = 0
                bestBeforeRun = best
                beatenThisRun = false
            }
            run += 1
            if run > bestBeforeRun, bestBeforeRun >= 3, !beatenThisRun {
                dates.append(day)
                beatenThisRun = true
            }
            best = max(best, run)
        }
        let current = RingStreaks.current(sorted, today: today, calendar: calendar, where: closed)
        let leading = beatenThisRun && current == best && best >= 4
        let target = max(4, best + 1)
        return AwardProgress(award: award, instances: dates,
                             fraction: leading ? 1 : min(1, Double(current) / Double(target)),
                             detail: leading ? "Your best yet: \(current) days" : "\(current) of \(target) days, your best is \(best)",
                             remaining: AwardCatalog.more(max(0, target - current), "day"))
    }

    /// Earned for every calendar month with every ring closed every day.
    func perfectMonth(_ award: Award, closed: (RingDay) -> Bool) -> AwardProgress {
        var months = Set<Date>()
        for day in sorted {
            if let start = calendar.dateInterval(of: .month, for: day.date)?.start { months.insert(start) }
        }
        var dates: [Date] = []
        for start in months.sorted() {
            guard let interval = calendar.dateInterval(of: .month, for: start),
                  let last = calendar.date(byAdding: .day, value: -1, to: interval.end), last <= today else { continue }
            let length = calendar.range(of: .day, in: .month, for: start)?.count ?? 30
            let all = (0..<length).allSatisfy { offset in
                calendar.date(byAdding: .day, value: offset, to: start).flatMap { byDay[$0] }.map(closed) ?? false
            }
            if all { dates.append(last) }
        }
        let start = calendar.dateInterval(of: .month, for: today)?.start ?? today
        let length = calendar.range(of: .day, in: .month, for: today)?.count ?? 30
        let soFar = (0..<length).compactMap { calendar.date(byAdding: .day, value: $0, to: start) }.filter { $0 <= today }
        let missed = soFar.contains { $0 < today && !(byDay[$0].map(closed) ?? false) }
        let done = soFar.filter { byDay[$0].map(closed) ?? false }.count
        return AwardProgress(award: award, instances: dates, fraction: missed ? 0 : Double(done) / Double(length),
                             detail: missed ? "A day was missed this month. Next month is a fresh start." : "\(done) of \(length) days",
                             remaining: missed ? "Next month" : AwardCatalog.more(length - done, "day"))
    }

    /// A month's award: every ring closed on twenty of its days.
    func month(_ award: Award, of date: Date, closed: (RingDay) -> Bool) -> AwardProgress {
        let inMonth = sorted.filter { calendar.isDate($0.date, equalTo: date, toGranularity: .month) }
        var count = 0
        var on: Date?
        for day in inMonth where closed(day) {
            count += 1
            if count == AwardCatalog.monthTarget { on = day.date }
        }
        let target = AwardCatalog.monthTarget
        let shown = min(count, target)
        var detail = "\(shown) of \(target) days"
        if on == nil, calendar.isDate(date, equalTo: today, toGranularity: .month),
           let end = calendar.dateInterval(of: .month, for: today)?.end,
           let left = calendar.dateComponents([.day], from: today, to: end).day {
            detail += left == 1 ? ", today is the last day" : ", \(left) days left"
        }
        return AwardProgress(award: award, instances: on.map { [$0] } ?? [], fraction: Double(shown) / Double(target),
                             detail: on == nil ? detail : "Earned", remaining: AwardCatalog.more(target - shown, "day"))
    }

    /// Earned for every weekend with `holds` true on both of its days.
    func weekends(_ award: Award, holds: (RingDay) -> Bool) -> AwardProgress {
        var dates: [Date] = []
        for record in sorted {
            let day = calendar.startOfDay(for: record.date)
            guard calendar.isDateInWeekend(day), holds(record),
                  let before = calendar.date(byAdding: .day, value: -1, to: day), calendar.isDateInWeekend(before),
                  byDay[before].map(holds) ?? false else { continue }
            dates.append(day)
        }
        var detail = "Close your Rest ring on Saturday and Sunday"
        var fraction = 0.0
        if calendar.isDateInWeekend(today) {
            let yesterday = calendar.date(byAdding: .day, value: -1, to: today) ?? today
            let first = calendar.isDateInWeekend(yesterday) ? yesterday : today
            let doneDays = Set([first, today]).filter { byDay[$0].map(holds) ?? false }.count
            let missedFirst = first < today && !(byDay[first].map(holds) ?? false)
            fraction = missedFirst ? 0 : Double(doneDays) / 2
            detail = missedFirst ? "Saturday was missed. Next weekend is a fresh start." : "\(doneDays) of 2 days this weekend"
        }
        return AwardProgress(award: award, instances: dates, fraction: fraction, detail: detail, remaining: "This weekend")
    }

    /// A year from the first day Eyezen recorded.
    func oneYear(_ award: Award) -> AwardProgress {
        guard let first = sorted.first.map({ calendar.startOfDay(for: $0.date) }) else {
            return AwardProgress(award: award, fraction: 0, detail: "0 of 365 days", remaining: "365 more days")
        }
        let days = calendar.dateComponents([.day], from: first, to: today).day ?? 0
        let anniversary = calendar.date(byAdding: .year, value: 1, to: first)
        let reached = anniversary.flatMap { $0 <= today ? $0 : nil }
        let shown = min(days, 365)
        return AwardProgress(award: award, instances: reached.map { [$0] } ?? [], fraction: Double(shown) / 365,
                             detail: reached == nil ? "\(shown) of 365 days" : "Earned",
                             remaining: AwardCatalog.more(365 - shown, "day"))
    }
}
