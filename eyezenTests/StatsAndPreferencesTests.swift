import Foundation
import SwiftData
import Testing
@testable import eyezen

@MainActor
@Suite("Stats store")
struct StatsStoreTests {
    private let container = SharedModelContainer.make(inMemory: true)
    private var calendar: Calendar { .current }

    private func makeStore(now: Date) -> StatsStore {
        let store = StatsStore(context: ModelContext(container))
        store.now = { now }
        return store
    }

    private func day(_ offset: Int, hour: Int = 12) -> Date {
        let today = calendar.startOfDay(for: Date())
        return calendar.date(byAdding: .hour, value: hour, to: calendar.date(byAdding: .day, value: offset, to: today)!)!
    }

    @Test func recordsBreaksIntoDailySnapshot() throws {
        let store = makeStore(now: day(0))
        let t = day(0)
        store.recordBreak(kind: .short, outcome: .completed, start: t, end: t + 20, rested: 20, exerciseIDs: ["far-focus"], mode: "eyeCare")
        store.recordBreak(kind: .short, outcome: .skipped, start: t, end: t + 2, rested: 2, exerciseIDs: [], mode: "eyeCare")
        store.recordBreak(kind: .long, outcome: .snoozed, start: t, end: t + 5, rested: 5, exerciseIDs: [], mode: "eyeCare")
        store.recordNaturalBreak(at: t, awayFor: 600)

        let snapshot = try #require(store.today)
        #expect(snapshot.breaksCompleted == 1)
        #expect(snapshot.breaksSkipped == 1)
        #expect(snapshot.breaksSnoozed == 1)
        #expect(snapshot.naturalBreaks == 1)
        #expect(snapshot.totalBreakTime == 622)
        #expect(snapshot.eyeCareScore == 2.0 / 3.0)
        #expect(store.recentBreaks().count == 4)
    }

    @Test func recordsFocusAndLongestStretch() throws {
        let store = makeStore(now: day(0))
        store.recordFocus(start: day(0), end: day(0) + 1200, focused: 1200, mode: "eyeCare")
        store.recordFocus(start: day(0), end: day(0) + 600, focused: 600, mode: "eyeCare")
        store.recordFocus(start: day(0), end: day(0) + 2, focused: 2, mode: "eyeCare") // too short; ignored

        let snapshot = try #require(store.today)
        #expect(snapshot.totalFocusTime == 1800)
        #expect(snapshot.longestFocusStreak == 1200)
        #expect(store.sessions(on: day(0)).count == 2)
    }

    @Test func streakCountsConsecutiveDaysAndToleratesAnEmptyToday() {
        let store = makeStore(now: day(0))
        for offset in [-1, -2, -3, -5] {
            store.recordBreak(kind: .short, outcome: .completed, start: day(offset), end: day(offset) + 20,
                              rested: 20, exerciseIDs: [], mode: "")
        }
        #expect(store.currentStreak() == 3)

        store.recordBreak(kind: .short, outcome: .completed, start: day(0), end: day(0) + 20, rested: 20, exerciseIDs: [], mode: "")
        #expect(store.currentStreak() == 4)
    }

    @Test func anEarlierDaysStreakEndsOnThatDay() {
        let store = makeStore(now: day(0))
        for offset in [0, -1, -2, -4, -5] {
            store.recordBreak(kind: .short, outcome: .completed, start: day(offset), end: day(offset) + 20,
                              rested: 20, exerciseIDs: [], mode: "")
        }
        #expect(store.streak(on: day(-1)) == 2)
        #expect(store.streak(on: day(-4)) == 2)
        // Only today gets the benefit of the doubt.
        #expect(store.streak(on: day(-3)) == 0)
    }

    @Test func aDayIsNamedForWhatItIs() {
        let now = Date.now, calendar = Calendar.current
        func ago(_ days: Int) -> Date { calendar.startOfDay(for: calendar.date(byAdding: .day, value: -days, to: now)!) }
        #expect(Format.day(ago(0), now: now) == "Today")
        #expect(Format.day(ago(1), now: now) == "Yesterday")
        for days in 2...10 {
            #expect(Format.day(ago(days), now: now).contains(ago(days).formatted(.dateTime.day())))
        }
    }

    @Test func skippedOnlyDaysDontCountTowardStreaks() {
        let store = makeStore(now: day(0))
        store.recordBreak(kind: .short, outcome: .skipped, start: day(-1), end: day(-1) + 1, rested: 1, exerciseIDs: [], mode: "")
        #expect(store.currentStreak() == 0)
    }

    @Test func weekHasSevenDaysWithTodayMarked() {
        let store = makeStore(now: day(0))
        let week = store.week(containing: day(0))
        #expect(week.count == 7)
        #expect(week.filter(\.isToday).count == 1)
    }

    @Test func exportsCSVAndJSON() throws {
        let store = makeStore(now: day(0))
        store.recordBreak(kind: .short, outcome: .completed, start: day(0), end: day(0) + 20, rested: 20, exerciseIDs: [], mode: "")
        let csv = store.exportCSV()
        #expect(csv.hasPrefix("date,breaks_completed"))
        #expect(csv.split(separator: "\n").count == 2)

        let record = SegmentRecord(start: day(0), end: day(0) + 60, bundleID: "com.apple.dt.Xcode", appName: "Xcode", category: .coding)
        let json = try JSONSerialization.jsonObject(with: store.exportJSON(activity: [record])) as? [String: Any]
        #expect((json?["activity"] as? [[String: Any]])?.first?["app"] as? String == "Xcode")
    }
}

@MainActor
@Suite("Preferences")
struct PreferencesTests {
    private func makeDefaults() -> UserDefaults {
        let name = "eyezen.tests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test func defaultsAreSensible() {
        let prefs = Preferences(defaults: makeDefaults())
        #expect(prefs.mode == .eyeCare)
        #expect(prefs.timerConfig == TimerConfig.preset(.eyeCare))
        #expect(prefs.needsOnboarding)
        #expect(!prefs.storeFullURLs)
        #expect(!prefs.pauseMediaDuringBreaks)
    }

    @Test func persistsAcrossInstances() {
        let defaults = makeDefaults()
        let prefs = Preferences(defaults: defaults)
        prefs.mode = .pomodoro
        prefs.disabledExercises = ["palming"]
        prefs.focusAppBundleIDs = ["com.apple.iWork.Keynote"]

        let reloaded = Preferences(defaults: defaults)
        #expect(reloaded.mode == .pomodoro)
        #expect(reloaded.disabledExercises == ["palming"])
        #expect(reloaded.focusAppBundleIDs == ["com.apple.iWork.Keynote"])
    }

    @Test func customModeUsesCustomValues() {
        let prefs = Preferences(defaults: makeDefaults())
        prefs.mode = .custom
        prefs.customFocusMinutes = 45
        prefs.customBreakSeconds = 90
        prefs.customLongBreaksEnabled = false
        #expect(prefs.timerConfig == TimerConfig(focus: 2700, shortBreak: 90, longBreak: nil, longBreakEvery: 3))
    }

    @Test func smartPauseIsOffOnlyWhenNothingCanHoldTheTimer() {
        let prefs = Preferences(defaults: makeDefaults())
        #expect(prefs.smartPauseOn)
        prefs.pauseForCalls = false
        prefs.pauseWhenIdle = false
        prefs.pauseWhenLocked = false
        prefs.pauseForFullscreen = false
        prefs.pauseForGames = false
        #expect(!prefs.smartPauseOn)
        prefs.focusAppBundleIDs = ["com.apple.iWork.Keynote"]
        #expect(prefs.smartPauseOn)
    }

    @Test func resetKeepsOnboardingState() {
        let prefs = Preferences(defaults: makeDefaults())
        prefs.onboardingVersion = Preferences.currentOnboardingVersion
        prefs.mode = .deepWork
        prefs.strictMode = true
        prefs.resetToDefaults()
        #expect(prefs.mode == .eyeCare)
        #expect(!prefs.strictMode)
        #expect(!prefs.needsOnboarding)
    }

    @Test func modeLabels() {
        #expect(TimerConfig.preset(.eyeCare)?.shortLabel == "20m/20s")
        #expect(TimerConfig.preset(.pomodoro)?.shortLabel == "25m/5m")
    }

    @Test func formatting() {
        #expect(Format.duration(3725) == "1h 02m")
        #expect(Format.duration(2520) == "42m")
        #expect(Format.duration(35) == "35s")
        #expect(Format.clock(754) == "12:34")
        #expect(Format.menuBar(61) == "2m")
        #expect(Format.menuBar(45) == "45s")
    }
}

@MainActor
@Suite("Preference watch")
struct PreferenceWatchTests {
    @Test func reportsEachRealChangeOnce() async throws {
        let prefs = Preferences(defaults: UserDefaults(suiteName: "eyezen.tests.\(UUID().uuidString)")!)
        var seen: [String] = []
        let watch = PreferenceWatch({ prefs.mode }) { old, new in seen.append("\(old.rawValue)→\(new.rawValue)") }

        prefs.mode = .pomodoro
        try await Task.sleep(for: .milliseconds(50))
        prefs.mode = .pomodoro // same value: no callback
        try await Task.sleep(for: .milliseconds(50))
        prefs.mode = .deepWork
        try await Task.sleep(for: .milliseconds(50))

        #expect(seen == ["eyeCare→pomodoro", "pomodoro→deepWork"])
        withExtendedLifetime(watch) {}
    }
}
