import Foundation
import SwiftData
import Testing
@testable import eyezen

@MainActor
@Suite("Rings and awards")
struct RingsTests {
    private let calendar = Calendar(identifier: .gregorian)
    private let goals = RingGoals.standard

    /// Noon on a day relative to 28 November 2026 (a Saturday).
    private func day(_ offset: Int) -> Date {
        let base = calendar.date(from: DateComponents(year: 2026, month: 11, day: 28))!
        return calendar.date(byAdding: .day, value: offset, to: base)!
    }

    private var today: Date { calendar.date(byAdding: .hour, value: 12, to: day(0))! }

    /// A day with every ring closed (or each ring at the given fraction).
    private func record(_ offset: Int, focus: Double = 1, rest: Double = 1, eyes: Double = 1, skipped: Int = 0,
                        farFocus: Int = 0) -> RingDay {
        RingDay(date: day(offset), focus: goals.focus * focus, rested: Int((Double(goals.rest) * rest).rounded()),
                skipped: skipped, eyeExercises: Int((Double(goals.eyes) * eyes).rounded()), farFocus: farFocus)
    }

    private func progress(_ id: String, _ days: [RingDay]) -> AwardProgress {
        AwardCatalog.evaluate(days: days, goals: goals, today: today, calendar: calendar).first { $0.award.id == id }!
    }

    // MARK: Rings

    @Test func ringsAreFractionsOfEachGoal() {
        let rings = RingDay(date: day(0), focus: 3 * 3600, rested: 9, eyeExercises: 4).rings(goals)
        #expect(rings == DayRings(focus: 0.75, rest: 0.75, eyes: 4.0 / 6.0))
        #expect(!rings.allClosed)
        #expect(rings.openCount == 3)
        let closed = DayRings(focus: 1.2, rest: 1, eyes: 1)
        #expect(closed.allClosed && closed.openCount == 0)
        #expect(DayRings(focus: 1, rest: 0.5, eyes: 1).openCount == 1)
    }

    @Test func aStreakSurvivesAnUnfinishedToday() {
        let days = [record(-3), record(-2), record(-1), record(0, eyes: 0.5)]
        #expect(RingStreaks.current(days, today: today, calendar: calendar) { $0.rings(goals).allClosed } == 3)
        // Closing today adds it.
        let closed = [record(-3), record(-2), record(-1), record(0)]
        #expect(RingStreaks.current(closed, today: today, calendar: calendar) { $0.rings(goals).allClosed } == 4)
        // A missed day ends it.
        let gap = [record(-4), record(-3), record(-1)]
        #expect(RingStreaks.current(gap, today: today, calendar: calendar) { $0.rings(goals).allClosed } == 1)
    }

    @Test func aRunNeedsConsecutiveDays() {
        let holds: (RingDay) -> Bool = { $0.rings(goals).rest >= 1 }
        let broken = (-10...(-4)).filter { $0 != -7 }.map { record($0) }
        #expect(RingStreaks.firstRun(of: 7, in: broken, calendar: calendar, where: holds) == nil)
        let run = (-10...(-4)).map { record($0) }
        #expect(RingStreaks.firstRun(of: 7, in: run, calendar: calendar, where: holds) == day(-4))
    }

    // MARK: Awards

    @Test func streakAwardsShowHowFarAlongTheyAre() {
        let week = (-6...0).map { record($0, focus: 0.5, eyes: 0.5) }
        let rest = progress("week-of-rest", week)
        #expect(rest.earned && rest.earnedOn == day(0))
        let eagle = progress("eagle-eye", (-4...0).map { record($0) })
        #expect(!eagle.earned)
        #expect(eagle.detail == "5 of 7 days" && eagle.remaining == "2 more days")
        #expect(abs(eagle.fraction - 5.0 / 7.0) < 0.001)
    }

    @Test func perfectDaysAreCountedAndRepeat() {
        let days = [record(-9), record(-5, rest: 0.5), record(-2), record(0, eyes: 0.5)]
        let perfect = progress("perfect-day", days)
        #expect(perfect.earned && perfect.count == 2)
        #expect(perfect.earnedOn == day(-9) && perfect.lastEarnedOn == day(-2))
        let none = progress("perfect-day", [record(0, eyes: 0.5)])
        #expect(!none.earned && none.detail == "1 ring to close today")
    }

    @Test func deepFocusNeedsTwoHoursWithoutASkippedBreak() {
        let skipped = progress("deep-focus", [RingDay(date: day(0), focus: 3 * 3600, rested: 8, skipped: 1)])
        #expect(!skipped.earned && skipped.fraction == 0)
        let clean = progress("deep-focus", [RingDay(date: day(-1), focus: 2 * 3600, rested: 8, skipped: 0)])
        #expect(clean.earned && clean.earnedOn == day(-1))
    }

    @Test func totalsAwardsAreEarnedTheDayTheTotalIsReached() {
        let days = (-9...0).map { RingDay(date: day($0), rested: 12, farFocus: 6) }
        let century = progress("century", days)
        #expect(century.earned && century.earnedOn == day(-1))
        let far = progress("far-sighted", days)
        #expect(far.earned && far.earnedOn == day(-1))
        let first = progress("first-look", days)
        #expect(first.earned && first.earnedOn == day(-9))
    }

    @Test func eachMonthHasItsOwnAward() {
        // Twenty days with every ring closed in October earns October's.
        let october = (1...20).map { RingDay(date: calendar.date(from: DateComponents(year: 2026, month: 10, day: $0))!,
                                             focus: goals.focus, rested: goals.rest, eyeExercises: goals.eyes) }
        let november = (-3...0).map { record($0) }
        let all = AwardCatalog.evaluate(days: october + november, goals: goals, today: today, calendar: calendar)
        let thisMonth = all.first { $0.award.id == "month-2026-11" }!
        #expect(!thisMonth.earned && thisMonth.detail == "4 of 20 days, 3 days left this month")
        #expect(thisMonth.award.title == "November rings")
        let past = all.first { $0.award.id == "month-2026-10" }
        #expect(past?.earned == true)
        #expect(past?.earnedOn == calendar.date(from: DateComponents(year: 2026, month: 10, day: 20)))
    }

    @Test func theNextAwardIsTheClosestOneLeft() {
        let days = (-5...0).map { record($0, focus: 0.5, eyes: 0.5) }
        let next = AwardCatalog.next(in: AwardCatalog.evaluate(days: days, goals: goals, today: today, calendar: calendar))
        #expect(next?.award.id == "week-of-rest")
        #expect(next?.remaining == "1 more day")
    }

    // MARK: The live model

    private func makeModel(proUnlocked: Bool = true) -> (RingsModel, StatsStore, Preferences, UserDefaults) {
        let defaults = UserDefaults(suiteName: "eyezen.tests.rings.\(UUID().uuidString)")!
        let prefs = Preferences(defaults: defaults)
        prefs.proUnlocked = proUnlocked
        let stats = StatsStore(context: ModelContext(SharedModelContainer.make(inMemory: true)))
        stats.now = { self.today }
        stats.calendar = calendar
        return (RingsModel(stats: stats, prefs: prefs, defaults: defaults), stats, prefs, defaults)
    }

    /// Records enough today to close every ring but the Eyes one, which `exercises` adds to.
    private func recordToday(_ stats: StatsStore, exercises: Int) {
        let t = today
        stats.recordFocus(start: t - 5 * 3600, end: t, focused: 4 * 3600 + 60, mode: "eyeCare")
        for index in 0..<12 {
            stats.recordBreak(kind: .short, outcome: .completed, start: t + Double(index), end: t + Double(index) + 20,
                              rested: 20, exerciseIDs: index < exercises ? ["far-focus"] : [], mode: "eyeCare")
        }
    }

    @Test func closingTheLastRingCelebratesOnceWithPro() {
        let (model, stats, _, _) = makeModel()
        var celebrations = 0
        model.onAllClosed = { celebrations += 1 }
        recordToday(stats, exercises: 5)
        model.reload()
        #expect(!model.today.allClosed && model.today.openCount == 1)
        stats.recordBreak(kind: .short, outcome: .completed, start: today + 100, end: today + 120, rested: 20,
                          exerciseIDs: ["blink-reset"], mode: "eyeCare")
        model.reload()
        #expect(model.today.allClosed)
        model.reload()
        #expect(celebrations == 1)
    }

    @Test func alreadyClosedAtLaunchDoesntCelebrate() {
        let (model, stats, _, _) = makeModel()
        var celebrations = 0
        model.onAllClosed = { celebrations += 1 }
        recordToday(stats, exercises: 6)
        model.reload()
        #expect(model.today.allClosed && celebrations == 0)
    }

    @Test func withoutProAwardsAreKeptButNotAnnounced() {
        let (model, stats, _, defaults) = makeModel(proUnlocked: false)
        var announced: [Award] = []
        model.onAwardEarned = { announced.append($0) }
        var celebrations = 0
        model.onAllClosed = { celebrations += 1 }
        model.reload()
        recordToday(stats, exercises: 6)
        model.reload()
        #expect(model.isEarned(AwardCatalog.firstLook) && model.isEarned(AwardCatalog.perfectDay))
        #expect(announced.isEmpty && model.pending.isEmpty && celebrations == 0)
        // Kept for good: a fresh model on the same defaults still has them, with no history at all.
        let reopened = RingsModel(stats: StatsStore(context: ModelContext(SharedModelContainer.make(inMemory: true))),
                                  prefs: Preferences(defaults: defaults), defaults: defaults)
        reopened.reload()
        #expect(reopened.isEarned(AwardCatalog.firstLook))
        #expect(reopened.gallery.first { $0.award.id == "first-look" }?.earned == true)
    }

    @Test func newAwardsAreAnnouncedWithPro() {
        let (model, stats, _, _) = makeModel()
        var announced: [String] = []
        model.onAwardEarned = { announced.append($0.id) }
        model.reload()
        #expect(model.pending.isEmpty)
        recordToday(stats, exercises: 6)
        model.reload()
        #expect(announced.contains("first-look") && announced.contains("perfect-day"))
        #expect(model.pending.map(\.id).contains("perfect-day"))
    }
}
