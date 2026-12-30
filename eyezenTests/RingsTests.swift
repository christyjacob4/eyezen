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

    private func gregorian(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day))!
    }

    @Test func milestonesAreEarnedAtEveryStepAndDatedTheDayEachWasCrossed() {
        let days = (-4...0).map { RingDay(date: day($0), focus: 10 * 3600) }
        let focus = progress("focus-hours", days)
        #expect(focus.count == 2)
        #expect(focus.instances == [day(-3), day(-1)])
        #expect(focus.detail == "10 of 20 hours towards the next")
        #expect(focus.summary == "50 hours so far")
        #expect(abs(focus.fraction - 0.5) < 0.001)

        let breaks = (-9...0).map { RingDay(date: day($0), rested: 12, farFocus: 6, water: 5) }
        let century = progress("century", breaks)
        #expect(century.count == 1 && century.earnedOn == day(-1))
        let far = progress("far-sighted", breaks)
        #expect(far.count == 2 && far.instances == [day(-5), day(-1)])
        let water = progress("well-watered", breaks)
        #expect(water.count == 2 && water.remaining == "10 water breaks to go")
    }

    @Test func dailyFeatsAreEarnedOnEveryDayThatQualifies() {
        let days = [record(-9), record(-5, rest: 0.5), record(-2), record(0, eyes: 0.5)]
        let perfect = progress("perfect-day", days)
        #expect(perfect.count == 2 && perfect.instances == [day(-9), day(-2)])
        #expect(perfect.detail == "1 ring to close today")

        let doubled = [record(-3, focus: 2), record(-1, focus: 2.5), record(0, focus: 1)]
        #expect(progress("double-focus", doubled).count == 2)

        let skipped = progress("deep-dive", [RingDay(date: day(0), focus: 3 * 3600, rested: 8, skipped: 1)])
        #expect(!skipped.earned && skipped.fraction == 0)
        let clean = progress("deep-dive", [RingDay(date: day(-1), focus: 2 * 3600, rested: 8), RingDay(date: day(0), focus: 2.5 * 3600, rested: 8)])
        #expect(clean.count == 2 && clean.detail == "Earned today")

        let clear = progress("clear-eyes", [RingDay(date: day(-2), rested: 6), RingDay(date: day(-1), rested: 9, skipped: 1),
                                            RingDay(date: day(0), rested: 4)])
        #expect(clear.count == 1 && clear.detail == "4 of 6 breaks today, none skipped")
        #expect(progress("twenty", [RingDay(date: day(-1), rested: 22), RingDay(date: day(0), rested: 9)]).count == 1)
    }

    @Test func aPerfectWeekNeedsEveryDayOfACalendarWeek() {
        // Sunday 15 to Saturday 28 November: two whole weeks (Gregorian weeks start on Sunday).
        let weeks = progress("perfect-week", (-13...0).map { record($0) })
        #expect(weeks.count == 2 && weeks.instances == [day(-7), day(0)])
        let missed = progress("perfect-week", (-13...0).filter { $0 != -3 }.map { record($0) })
        #expect(missed.count == 1)
        #expect(missed.detail == "A day was missed this week. Next week is a fresh start.")
    }

    @Test func thirtyDayRunsAreCountedWithoutOverlapping() {
        let run = (-64...0).map { record($0, focus: 0.5, eyes: 0.5) }
        let rest = progress("rest-streak", run)
        #expect(rest.count == 2 && rest.instances == [day(-35), day(-5)])
        #expect(rest.detail == "5 of 30 days")
        #expect(!progress("focus-streak", run).earned)
    }

    @Test func aNewRecordIsEarnedEachTimeAnEarlierBestIsBeaten() {
        let closedDays = Array(-30...(-27)) + Array(-25...(-23)) + Array(-21...(-16)) + Array(-14...(-7))
        let records = progress("new-record", closedDays.map { record($0) })
        #expect(records.count == 2 && records.instances == [day(-17), day(-8)])
        // A first streak growing past three days isn't a record: there's nothing earlier to beat.
        #expect(!progress("new-record", (-9...0).map { record($0) }).earned)
    }

    @Test func aPerfectMonthNeedsEveryDayOfIt() {
        let october = (1...31).map { RingDay(date: gregorian(2026, 10, $0), focus: goals.focus, rested: goals.rest, eyeExercises: goals.eyes) }
        let month = progress("perfect-month", october + [record(-1), record(0)])
        #expect(month.count == 1 && month.earnedOn == gregorian(2026, 10, 31))
        #expect(month.detail == "A day was missed this month. Next month is a fresh start.")
    }

    @Test func eachMonthHasItsOwnLimitedEdition() {
        let october = (1...20).map { RingDay(date: gregorian(2026, 10, $0), focus: goals.focus, rested: goals.rest, eyeExercises: goals.eyes) }
        let november = (-3...0).map { record($0) }
        let all = AwardCatalog.evaluate(days: october + november, goals: goals, today: today, calendar: calendar)
        let thisMonth = all.first { $0.award.id == "month-2026-11" }!
        #expect(!thisMonth.earned && thisMonth.detail == "4 of 20 days, 3 days left")
        #expect(thisMonth.award.title == "November Rings" && thisMonth.award.family == .limited && !thisMonth.award.repeats)
        let past = all.first { $0.award.id == "month-2026-10" }
        #expect(past?.earned == true && past?.earnedOn == gregorian(2026, 10, 20))
        let next = all.first { $0.award.id == "month-2026-12" }
        #expect(next?.earned == false && next?.detail.hasPrefix("Starts ") == true)
        // Each month has its own look.
        #expect(AwardCatalog.month(gregorian(2026, 10, 1), calendar: calendar).enamel != AwardCatalog.month(gregorian(2026, 11, 1), calendar: calendar).enamel)
    }

    @Test func specialsHaveTheirOwnRules() {
        // Saturday 21 and Sunday 22 November both closed the Rest ring; today (Saturday 28) has too.
        let weekend = progress("weekend-rest", [record(-7, focus: 0.2), record(-6, focus: 0.2), record(0, focus: 0.2)])
        #expect(weekend.count == 1 && weekend.earnedOn == day(-6))
        #expect(weekend.detail == "1 of 2 days this weekend")

        let first = RingDay(date: day(-400), rested: 3)
        let year = progress("one-year", [first, record(0)])
        #expect(year.earned && year.earnedOn == calendar.date(byAdding: .year, value: 1, to: day(-400)))
        let young = progress("one-year", [RingDay(date: day(-200), rested: 3), record(0)])
        #expect(!young.earned && young.detail == "200 of 365 days")

        let look = progress("first-look", [RingDay(date: day(-3)), RingDay(date: day(-2), rested: 1), record(0)])
        #expect(look.count == 1 && look.earnedOn == day(-2) && !look.award.repeats)
    }

    @Test func theCatalogHasTwentyFiveAwardsInFiveFamilies() {
        let all = AwardCatalog.evaluate(days: [record(0)], goals: goals, today: today, calendar: calendar)
        #expect(Set(all.map(\.award.family)) == Set(Award.Family.allCases))
        // 21 standing awards, plus this month's and next month's.
        #expect(AwardCatalog.standing.count == 21)
        #expect(all.count == 23)
        #expect(Set(all.map(\.award.id)).count == all.count)
    }

    @Test func theNextAwardIsTheClosestOneLeft() {
        let days = (-5...0).map { record($0, focus: 0.5, eyes: 0.5) }
        let next = AwardCatalog.next(in: AwardCatalog.evaluate(days: days, goals: goals, today: today, calendar: calendar))
        #expect(next?.award.id == "century")
        #expect(next?.remaining == "28 breaks to go")
    }

    @Test func renamedAwardsMoveToTheirNewIDs() {
        let old = EarnedAward(firstEarned: day(-30), lastEarned: day(-2), count: 3, dates: nil)
        let moved = RingsModel.migrated(["deep-focus": old, "first-look": old])
        #expect(moved["deep-focus"] == nil && moved["deep-dive"]?.count == 3 && moved["first-look"] != nil)
        let existing = EarnedAward(firstEarned: day(-10), lastEarned: day(-1), count: 5, dates: [day(-1)])
        let merged = RingsModel.migrated(["deep-focus": old, "deep-dive": existing])["deep-dive"]!
        #expect(merged.count == 5 && merged.firstEarned == day(-30) && merged.lastEarned == day(-1))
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
        recordDay(stats, at: today, exercises: exercises)
    }

    private func recordDay(_ stats: StatsStore, at t: Date, exercises: Int) {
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

    @Test func anEarlierDaysClosedStreakEndsOnThatDay() {
        let (model, stats, _, _) = makeModel()
        let evening = 20.0 * 3600
        for offset in [0, -1, -2, -4] { recordDay(stats, at: day(offset) + evening, exercises: 6) }
        recordDay(stats, at: day(-3) + evening, exercises: 0)
        model.reload()
        #expect(model.closedStreak(on: today) == 3)
        #expect(model.closedStreak(on: day(-1)) == 2)
        #expect(model.closedStreak(on: day(-3)) == 0)
        #expect(model.closedStreak(on: day(-4)) == 1)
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

    @Test func earningAnAwardAgainIsAnnouncedAndCounted() {
        let (model, stats, _, _) = makeModel()
        let yesterday = calendar.date(byAdding: .day, value: -1, to: today)!
        stats.now = { yesterday }
        model.reload()
        recordDay(stats, at: yesterday, exercises: 6)
        model.reload()
        #expect(model.progress(for: "perfect-day")?.count == 1)
        // The next day, another perfect day.
        stats.now = { self.today }
        var announced: [String] = []
        model.onAwardEarned = { announced.append($0.id) }
        model.reload()
        recordToday(stats, exercises: 6)
        model.reload()
        #expect(announced.contains("perfect-day"))
        #expect(model.progress(for: "perfect-day")?.count == 2)
    }

    @Test func aNewSetOfAwardsIsRecordedQuietly() {
        let (_, stats, prefs, defaults) = makeModel()
        // Someone who earned awards under the first set of rules.
        let saved = ["first-look": EarnedAward(firstEarned: day(-9), lastEarned: day(-9), count: 1, dates: nil)]
        defaults.set(try! JSONEncoder().encode(saved), forKey: "earnedAwards")
        recordToday(stats, exercises: 6)
        let model = RingsModel(stats: stats, prefs: prefs, defaults: defaults)
        var announced: [String] = []
        model.onAwardEarned = { announced.append($0.id) }
        model.reload()
        model.reload()
        #expect(announced.isEmpty && model.pending.isEmpty)
        #expect(model.isEarned(AwardCatalog.perfectDay))
        #expect(model.progress(for: "first-look")?.earnedOn == day(-9))
    }
}
