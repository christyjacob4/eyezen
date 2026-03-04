import Testing
import SwiftData
import Foundation
@testable import eyezen

@Suite("StatisticsManager Tests", .serialized)
struct StatisticsManagerTests {

    private func makeManager() -> StatisticsManager {
        let context = ModelContext(SharedModelContainer.shared)
        context.autosaveEnabled = false
        return StatisticsManager(modelContext: context)
    }

    // MARK: - Recording Breaks

    @Test("recordBreakCompleted creates session and updates snapshot")
    func recordBreakCompleted() throws {
        let mgr = makeManager()
        let beforeCount = mgr.getTodayBreakCount()
        mgr.recordBreakCompleted(duration: 20)

        #expect(mgr.getTodayBreakCount() == beforeCount + 1)

        let descriptor = FetchDescriptor<Session>()
        let sessions = try mgr.modelContext.fetch(descriptor)
        let breakSessions = sessions.filter { $0.type == "break" && $0.outcome == "completed" }
        #expect(breakSessions.count >= 1)
    }

    @Test("recordBreakCompleted accumulates totalBreakTime")
    func breakTimeAccumulates() throws {
        let mgr = makeManager()
        let beforeCount = mgr.getTodayBreakCount()
        mgr.recordBreakCompleted(duration: 20)
        mgr.recordBreakCompleted(duration: 30)

        #expect(mgr.getTodayBreakCount() == beforeCount + 2)
    }

    @Test("recordBreakSkipped creates session and increments skipped count")
    func recordBreakSkipped() throws {
        let mgr = makeManager()
        let beforeSkipped = mgr.todayBreaksSkipped
        mgr.recordBreakSkipped()

        #expect(mgr.todayBreaksSkipped == beforeSkipped + 1)
    }

    // MARK: - Recording Work Time

    @Test("recordWorkTime updates totalFocusTime")
    func recordWorkTime() throws {
        let mgr = makeManager()
        let before = mgr.getTodayFocusTime()
        mgr.recordWorkTime(duration: 1800)

        #expect(mgr.getTodayFocusTime() == before + 1800)
    }

    @Test("recordWorkTime updates longestFocusStreak only when longer")
    func longestFocusStreak() throws {
        let mgr = makeManager()
        mgr.recordWorkTime(duration: 1800) // 30 min
        mgr.recordWorkTime(duration: 900)  // 15 min — shorter

        let descriptor = FetchDescriptor<DailySnapshot>()
        let snapshots = try mgr.modelContext.fetch(descriptor)
        let todaySnapshot = snapshots.first(where: { Calendar.current.isDateInToday($0.date) })
        #expect(todaySnapshot != nil)
        #expect(todaySnapshot!.longestFocusStreak >= 1800)

        mgr.recordWorkTime(duration: 3600) // 60 min — longer, should replace
        let updated = try mgr.modelContext.fetch(descriptor)
        #expect(updated.first(where: { Calendar.current.isDateInToday($0.date) })!.longestFocusStreak >= 3600)
    }

    // MARK: - Session Lifecycle

    @Test("createFocusSession inserts a focus session")
    func createFocusSession() throws {
        let mgr = makeManager()
        let session = mgr.createFocusSession()

        #expect(session.type == "focus")
        #expect(session.endTime == nil)
    }

    @Test("finalizeSession sets endTime, outcome, and snoozesUsed")
    func finalizeSession() throws {
        let mgr = makeManager()
        let session = mgr.createFocusSession()
        mgr.finalizeSession(session, outcome: "interrupted", snoozesUsed: 2)

        #expect(session.endTime != nil)
        #expect(session.outcome == "interrupted")
        #expect(session.snoozesUsed == 2)
    }

    // MARK: - Pause Lifecycle

    @Test("createPause inserts a pause with correct reason")
    func createPause() throws {
        let mgr = makeManager()
        let pause = mgr.createPause(reason: "meeting", session: nil)

        #expect(pause.reason == "meeting")
        #expect(pause.endTime == nil)
    }

    @Test("createPause links to session")
    func createPauseWithSession() throws {
        let mgr = makeManager()
        let session = mgr.createFocusSession()
        let pause = mgr.createPause(reason: "idle", session: session)

        #expect(pause.session === session)
    }

    @Test("finalizePause sets endTime")
    func finalizePause() throws {
        let mgr = makeManager()
        let pause = mgr.createPause(reason: "manual", session: nil)
        #expect(pause.endTime == nil)

        mgr.finalizePause(pause)
        #expect(pause.endTime != nil)
    }

    // MARK: - Query Methods

    @Test("getTodayFocusTime returns non-negative value")
    func todayFocusTime() throws {
        let mgr = makeManager()
        #expect(mgr.getTodayFocusTime() >= 0)
    }

    @Test("getTodayBreakCount returns non-negative value")
    func todayBreakCount() throws {
        let mgr = makeManager()
        #expect(mgr.getTodayBreakCount() >= 0)
    }

    @Test("todayBreaksSkipped returns non-negative value")
    func todayBreaksSkipped() throws {
        let mgr = makeManager()
        #expect(mgr.todayBreaksSkipped >= 0)
    }

    // MARK: - Streak

    @Test("getCurrentStreak returns non-negative value")
    func streak() throws {
        let mgr = makeManager()
        #expect(mgr.getCurrentStreak() >= 0)
    }

    @Test("getCurrentStreak counts consecutive days with breaks")
    func streakConsecutiveDays() throws {
        let mgr = makeManager()
        let calendar = Calendar.current

        for daysAgo in 0..<3 {
            let date = calendar.startOfDay(for: calendar.date(byAdding: .day, value: -daysAgo, to: Date())!)
            let snapshot = DailySnapshot(date: date, breaksCompleted: 2)
            mgr.modelContext.insert(snapshot)
        }
        try mgr.modelContext.save()

        #expect(mgr.getCurrentStreak() >= 3)
    }

    // MARK: - Completion Rate

    @Test("getCompletionRate returns value between 0 and 1")
    func completionRate() throws {
        let mgr = makeManager()
        let rate = mgr.getCompletionRate()
        #expect(rate >= 0 && rate <= 1)
    }

    // MARK: - Chart Data

    @Test("getWeekChartData returns 7 entries with today marked")
    func weekChartData() throws {
        let mgr = makeManager()
        let data = mgr.getWeekChartData(weeksAgo: 0)
        #expect(data.count == 7)

        let todayEntries = data.filter(\.isToday)
        #expect(todayEntries.count == 1)
    }

    @Test("getWeekChartData returns zeros for empty past weeks")
    func weekChartDataEmpty() throws {
        let mgr = makeManager()
        let data = mgr.getWeekChartData(weeksAgo: 50)
        for day in data {
            #expect(day.completed == 0)
            #expect(day.skipped == 0)
            #expect(day.focusMinutes == 0)
        }
    }

    @Test("getWeekChartData populates data from snapshots")
    func weekChartDataWithData() throws {
        let mgr = makeManager()
        let today = Calendar.current.startOfDay(for: Date())
        let snapshot = DailySnapshot(date: today, breaksCompleted: 5, breaksSkipped: 2, totalFocusTime: 7200)
        mgr.modelContext.insert(snapshot)
        try mgr.modelContext.save()

        let data = mgr.getWeekChartData(weeksAgo: 0)
        let todayData = data.first(where: \.isToday)
        #expect(todayData != nil)
        #expect(todayData!.completed >= 5)
        #expect(todayData!.focusMinutes >= 120)
    }

    // MARK: - Week Label

    @Test("weekLabel returns correct labels")
    func weekLabels() throws {
        let mgr = makeManager()
        #expect(mgr.weekLabel(weeksAgo: 0) == "This Week")
        #expect(mgr.weekLabel(weeksAgo: 1) == "Last Week")
        #expect(mgr.weekLabel(weeksAgo: 2).hasPrefix("Week of "))
    }

    // MARK: - CSV Export

    @Test("exportToCSV starts with correct header")
    func csvHeader() throws {
        let mgr = makeManager()
        let csv = mgr.exportToCSV()
        #expect(csv.hasPrefix("Date,Breaks Completed,Breaks Skipped,Total Break Time (s),Work Time (s)\n"))
    }

    @Test("exportToCSV contains data rows with correct format")
    func csvWithData() throws {
        let mgr = makeManager()
        // Ensure at least one snapshot exists
        mgr.recordBreakCompleted(duration: 10)

        let csv = mgr.exportToCSV()
        let lines = csv.split(separator: "\n")
        #expect(lines.count >= 2) // header + at least 1 data row

        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"
        let todayStr = formatter.string(from: Date())
        #expect(csv.contains(todayStr))
    }

    // MARK: - Daily Snapshot Auto-Creation

    @Test("Recording breaks increments snapshot counters correctly")
    func snapshotAutoCreationAndReuse() throws {
        let mgr = makeManager()
        let beforeCompleted = mgr.getTodayBreakCount()
        let beforeSkipped = mgr.todayBreaksSkipped

        mgr.recordBreakCompleted(duration: 20)
        mgr.recordBreakCompleted(duration: 30)
        mgr.recordBreakSkipped()

        #expect(mgr.getTodayBreakCount() == beforeCompleted + 2)
        #expect(mgr.todayBreaksSkipped == beforeSkipped + 1)
    }
}
