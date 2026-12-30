import Foundation
import Observation

/// An award once earned. Kept for good, even after the history behind it is trimmed.
nonisolated struct EarnedAward: Codable, Equatable, Sendable {
    var firstEarned: Date
    var lastEarned: Date
    var count: Int
    /// The day of each time, oldest first, for the most recent ones. Older saves don't have it.
    var dates: [Date]?

    /// How many dates are kept per award.
    static let datesKept = 400
}

/// The day's three rings and the awards, kept current while Eyezen runs.
///
/// Rings and awards are part of Eyezen Pro. Without it, awards are still recorded, so nothing
/// earned is lost, but nothing is announced and the rings don't celebrate.
@Observable
final class RingsModel {
    /// Today's rings, with the focus session in progress counted to the minute.
    private(set) var today: DayRings = .empty
    /// Every day recorded, oldest first, today included.
    private(set) var days: [RingDay] = []
    /// Every award's progress, in gallery order.
    private(set) var awards: [AwardProgress] = []
    /// Awards earned so far, by ID.
    private(set) var earned: [String: EarnedAward] = [:]
    /// Awards earned while Eyezen ran, waiting to be shown in the dashboard.
    var pending: [Award] = []

    /// Called once when the last of today's rings closes, with Pro on.
    @ObservationIgnored var onAllClosed: (() -> Void)?
    /// Called for each newly earned award, with Pro on.
    @ObservationIgnored var onAwardEarned: ((Award) -> Void)?

    @ObservationIgnored private let stats: StatsStore
    @ObservationIgnored private let prefs: Preferences
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let liveFocus: () -> TimeInterval
    @ObservationIgnored private var storedDays: [RingDay] = []
    @ObservationIgnored private var liveMinutes = 0
    @ObservationIgnored private var lastDay: Date?
    @ObservationIgnored private var loaded = false

    private static let earnedKey = "earnedAwards"
    /// Which set of award rules last ran. A new set records what the history already earns
    /// quietly, instead of announcing it all at once.
    private static let catalogKey = "awardsCatalogVersion"
    static let catalogVersion = 2

    init(stats: StatsStore, prefs: Preferences, defaults: UserDefaults = .standard,
         liveFocus: @escaping () -> TimeInterval = { 0 }) {
        self.stats = stats
        self.prefs = prefs
        self.defaults = defaults
        self.liveFocus = liveFocus
        if let data = defaults.data(forKey: Self.earnedKey),
           let saved = try? JSONDecoder().decode([String: EarnedAward].self, from: data) {
            earned = Self.migrated(saved)
        }
    }

    /// Awards renamed since they were saved move to their new IDs, merged with any already there.
    static func migrated(_ saved: [String: EarnedAward]) -> [String: EarnedAward] {
        var result = saved
        for (old, new) in AwardCatalog.renamed {
            guard let moved = result.removeValue(forKey: old) else { continue }
            if let existing = result[new] {
                result[new] = EarnedAward(firstEarned: min(existing.firstEarned, moved.firstEarned),
                                          lastEarned: max(existing.lastEarned, moved.lastEarned),
                                          count: max(existing.count, moved.count),
                                          dates: merge(existing.dates ?? [], moved.dates ?? []))
            } else {
                result[new] = moved
            }
        }
        return result
    }

    private static func merge(_ a: [Date], _ b: [Date]) -> [Date] {
        Array(Set(a + b).sorted().suffix(EarnedAward.datesKept))
    }

    var goals: RingGoals {
        RingGoals(focus: TimeInterval(max(1, prefs.focusGoalMinutes)) * 60,
                  rest: max(1, prefs.dailyBreakGoal), eyes: max(1, prefs.eyesGoal))
    }

    private var calendar: Calendar { stats.calendar }

    // MARK: Updating

    /// Reads the history again, after a break or focus session is recorded or a goal changes.
    func reload() {
        storedDays = stats.ringDays()
        liveMinutes = Int(liveFocus() / 60)
        recompute()
    }

    /// Called every second: today's focus ring moves on with the session in progress, a
    /// minute at a time, and the day turns over at midnight.
    func tick() {
        let minutes = Int(liveFocus() / 60)
        let day = calendar.startOfDay(for: stats.now())
        guard minutes != liveMinutes || day != lastDay else { return }
        liveMinutes = minutes
        recompute()
    }

    private func recompute() {
        let now = stats.now()
        let todayStart = calendar.startOfDay(for: now)
        var all = storedDays
        if let index = all.firstIndex(where: { calendar.isDate($0.date, inSameDayAs: todayStart) }) {
            all[index].focus += TimeInterval(liveMinutes * 60)
        } else {
            all.append(RingDay(date: todayStart, focus: TimeInterval(liveMinutes * 60)))
        }
        days = all

        let announce = loaded && lastDay == todayStart
        let previous = today
        let next = all.last { calendar.isDate($0.date, inSameDayAs: todayStart) }?.rings(goals) ?? .empty
        if next != today { today = next }
        if announce, !previous.allClosed, next.allClosed, prefs.proUnlocked { onAllClosed?() }

        awards = AwardCatalog.evaluate(days: all, goals: goals, today: now, calendar: calendar)
        record(announce: loaded, now: now)
        lastDay = todayStart
        loaded = true
    }

    /// Keeps every award the rules say is earned, and every time it's earned again. The first
    /// time a set of rules runs, what the history already earns is kept quietly instead of
    /// announced all at once.
    private func record(announce: Bool, now: Date) {
        let quiet = defaults.integer(forKey: Self.catalogKey) < Self.catalogVersion
        var changed = false
        for progress in awards where progress.earned {
            let id = progress.award.id
            let first = progress.earnedOn ?? now
            let last = progress.lastEarnedOn ?? first
            var isNew = false
            if var existing = earned[id] {
                let count = max(existing.count, progress.count)
                // Saves from before dates were kept still know the first and last.
                let dates = Self.merge(existing.dates ?? [existing.firstEarned, existing.lastEarned], progress.instances)
                if count != existing.count || last > existing.lastEarned || dates != (existing.dates ?? []) {
                    isNew = count > existing.count
                    existing.count = count
                    existing.firstEarned = min(existing.firstEarned, first)
                    existing.lastEarned = max(existing.lastEarned, last)
                    existing.dates = dates
                    earned[id] = existing
                    changed = true
                }
            } else {
                earned[id] = EarnedAward(firstEarned: first, lastEarned: last, count: max(1, progress.count),
                                         dates: Array(progress.instances.suffix(EarnedAward.datesKept)))
                changed = true
                isNew = true
            }
            if isNew, announce, !quiet, prefs.proUnlocked {
                pending.append(progress.award)
                onAwardEarned?(progress.award)
            }
        }
        if changed || quiet, let data = try? JSONEncoder().encode(earned) {
            defaults.set(data, forKey: Self.earnedKey)
        }
        if quiet { defaults.set(Self.catalogVersion, forKey: Self.catalogKey) }
    }

    // MARK: Reading

    func isEarned(_ award: Award) -> Bool { earned[award.id] != nil }

    /// The rings for a day.
    func rings(on day: Date) -> DayRings {
        record(on: day)?.rings(goals) ?? .empty
    }

    func record(on day: Date) -> RingDay? {
        days.last { calendar.isDate($0.date, inSameDayAs: day) }
    }

    /// Days in a row with every ring closed, up to and including `day`. Until today closes, it
    /// shows yesterday's run.
    func closedStreak(on day: Date) -> Int {
        let goals = goals
        guard calendar.isDate(day, inSameDayAs: stats.now()) || rings(on: day).allClosed else { return 0 }
        return RingStreaks.current(days, today: day, calendar: calendar) { $0.rings(goals).allClosed }
    }

    /// The award to go for next.
    var nextAward: AwardProgress? {
        AwardCatalog.next(in: gallery)
    }

    /// The gallery: every award, earned or in progress, with every time it was earned. What
    /// was earned stays earned, even if the history behind it has since been trimmed.
    var gallery: [AwardProgress] {
        var list = awards.map { progress -> AwardProgress in
            guard let kept = earned[progress.award.id] else { return progress }
            var merged = progress
            merged.instances = Self.merge(kept.dates ?? [kept.firstEarned, kept.lastEarned], progress.instances)
            merged.count = max(kept.count, progress.count, merged.instances.isEmpty ? 0 : 1)
            if !progress.award.repeats {
                merged.instances = Array(merged.instances.prefix(1))
                merged.count = min(1, merged.count)
                merged.fraction = 1
            }
            return merged
        }
        // Months earned whose days are no longer in the history, in order with the others.
        let shown = Set(list.map(\.award.id))
        let missing = earned.filter { $0.key.hasPrefix("month-") && !shown.contains($0.key) }
        for (id, kept) in missing.sorted(by: { $0.key < $1.key }) {
            guard let date = Self.monthDate(id) else { continue }
            var progress = AwardProgress(award: AwardCatalog.month(date, calendar: calendar), instances: [kept.firstEarned],
                                         fraction: 1, detail: "Earned", remaining: "")
            progress.count = 1
            let firstMonth = list.firstIndex { $0.award.family == .limited && $0.award.id > id } ?? list.firstIndex { $0.award.family == .special }
            list.insert(progress, at: firstMonth ?? list.endIndex)
        }
        return list
    }

    /// One award's progress, from the gallery.
    func progress(for id: String) -> AwardProgress? {
        gallery.first { $0.award.id == id }
    }

    /// "month-2026-11" → 1 November 2026.
    private static func monthDate(_ id: String) -> Date? {
        let parts = id.split(separator: "-")
        guard parts.count == 3, let year = Int(parts[1]), let month = Int(parts[2]) else { return nil }
        return Calendar.current.date(from: DateComponents(year: year, month: month, day: 1))
    }

    /// The week containing `day`, Monday (or the locale's first day) to Sunday.
    func week(containing day: Date) -> [RingDay] {
        let start = calendar.dateInterval(of: .weekOfYear, for: day)?.start ?? calendar.startOfDay(for: day)
        return (0..<7).compactMap { offset in
            guard let date = calendar.date(byAdding: .day, value: offset, to: start) else { return nil }
            return record(on: date) ?? RingDay(date: date)
        }
    }
}
