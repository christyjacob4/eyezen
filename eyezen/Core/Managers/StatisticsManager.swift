import Foundation
import SwiftData
import Combine

class StatisticsManager: ObservableObject {
    let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    // MARK: - Recording

    func recordBreakCompleted(duration: TimeInterval) {
        let session = Session(type: "break", outcome: "completed")
        session.endTime = session.startTime.addingTimeInterval(duration)
        modelContext.insert(session)
        updateDailySnapshot { snapshot in
            snapshot.breaksCompleted += 1
            snapshot.totalBreakTime += duration
        }
        save()
    }

    func recordBreakSkipped() {
        let session = Session(type: "break", outcome: "skipped")
        session.endTime = Date()
        modelContext.insert(session)
        updateDailySnapshot { snapshot in
            snapshot.breaksSkipped += 1
        }
        save()
    }

    func recordWorkTime(duration: TimeInterval) {
        updateDailySnapshot { snapshot in
            snapshot.totalFocusTime += duration
            if duration > snapshot.longestFocusStreak {
                snapshot.longestFocusStreak = duration
            }
        }
        save()
    }

    // MARK: - Pause Recording

    func createPause(reason: String, session: Session?) -> Pause {
        let pause = Pause(reason: reason, session: session)
        modelContext.insert(pause)
        save()
        return pause
    }

    func finalizePause(_ pause: Pause) {
        pause.endTime = Date()
        save()
    }

    // MARK: - Session Recording

    func createFocusSession() -> Session {
        let session = Session(type: "focus")
        modelContext.insert(session)
        save()
        return session
    }

    func finalizeSession(_ session: Session, outcome: String = "completed", snoozesUsed: Int = 0) {
        session.endTime = Date()
        session.outcome = outcome
        session.snoozesUsed = snoozesUsed
        save()
    }

    // MARK: - Daily Snapshot

    private func todaySnapshot() -> DailySnapshot? {
        let calendar = Calendar.current
        return allSnapshots().first(where: { calendar.isDateInToday($0.date) })
    }

    private func updateDailySnapshot(_ update: (DailySnapshot) -> Void) {
        if let snapshot = todaySnapshot() {
            update(snapshot)
        } else {
            let today = Calendar.current.startOfDay(for: Date())
            let goalTarget = UserDefaults.standard.integer(forKey: StorageKeys.dailyBreakGoal)
            let snapshot = DailySnapshot(date: today, goalTarget: max(goalTarget, 8))
            modelContext.insert(snapshot)
            update(snapshot)
        }
    }

    // MARK: - Queries

    func getTodayFocusTime() -> TimeInterval {
        return todaySnapshot()?.totalFocusTime ?? 0
    }

    func getTodayBreakCount() -> Int {
        return todaySnapshot()?.breaksCompleted ?? 0
    }

    var todayBreaksSkipped: Int {
        return todaySnapshot()?.breaksSkipped ?? 0
    }

    func getCurrentStreak() -> Int {
        let calendar = Calendar.current
        let snapshots = allSnapshots()
        var streak = 0
        var currentDate = Date()

        for _ in 0..<365 {
            let dayStart = calendar.startOfDay(for: currentDate)
            if let snapshot = snapshots.first(where: { calendar.isDate($0.date, inSameDayAs: dayStart) }),
               snapshot.breaksCompleted > 0 {
                streak += 1
                currentDate = calendar.date(byAdding: .day, value: -1, to: currentDate)!
            } else {
                break
            }
        }
        return streak
    }

    private func allSnapshots() -> [DailySnapshot] {
        let descriptor = FetchDescriptor<DailySnapshot>(sortBy: [SortDescriptor(\.date)])
        return (try? modelContext.fetch(descriptor)) ?? []
    }

    func getCompletionRate() -> Double {
        let snapshots = allSnapshots()
        let totalCompleted = snapshots.reduce(0) { $0 + $1.breaksCompleted }
        let totalSkipped = snapshots.reduce(0) { $0 + $1.breaksSkipped }
        let total = totalCompleted + totalSkipped
        guard total > 0 else { return 0 }
        return Double(totalCompleted) / Double(total)
    }

    // MARK: - Chart Data

    struct DayChartData: Identifiable {
        let id: Int
        let day: String
        let completed: Int
        let skipped: Int
        let focusMinutes: Int
        let isToday: Bool
    }

    func getWeekChartData(weeksAgo: Int) -> [DayChartData] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let startOfThisWeek = calendar.dateInterval(of: .weekOfYear, for: today)!.start
        let startDate = calendar.date(byAdding: .weekOfYear, value: -weeksAgo, to: startOfThisWeek)!
        let endDate = calendar.date(byAdding: .day, value: 7, to: startDate)!

        // Fetch all snapshots and filter in-memory to avoid #Predicate crash with @MainActor
        let weekSnapshots = allSnapshots().filter { $0.date >= startDate && $0.date < endDate }

        let dayFormatter = DateFormatter()
        dayFormatter.dateFormat = "E"

        var result: [DayChartData] = []
        for i in 0..<7 {
            let date = calendar.date(byAdding: .day, value: i, to: startDate)!
            let dayStart = calendar.startOfDay(for: date)
            let snapshot = weekSnapshots.first(where: { calendar.isDate($0.date, inSameDayAs: dayStart) })
            result.append(DayChartData(
                id: i,
                day: String(dayFormatter.string(from: date).prefix(1)),
                completed: snapshot?.breaksCompleted ?? 0,
                skipped: snapshot?.breaksSkipped ?? 0,
                focusMinutes: Int((snapshot?.totalFocusTime ?? 0) / 60),
                isToday: calendar.isDate(date, inSameDayAs: today)
            ))
        }
        return result
    }

    func weekLabel(weeksAgo: Int) -> String {
        if weeksAgo == 0 { return "This Week" }
        if weeksAgo == 1 { return "Last Week" }
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let startOfThisWeek = calendar.dateInterval(of: .weekOfYear, for: today)!.start
        let startDate = calendar.date(byAdding: .weekOfYear, value: -weeksAgo, to: startOfThisWeek)!
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return "Week of \(formatter.string(from: startDate))"
    }

    // MARK: - Export

    func exportToCSV() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"

        var csv = "Date,Breaks Completed,Breaks Skipped,Total Break Time (s),Work Time (s)\n"
        for snapshot in allSnapshots().sorted(by: { $0.date < $1.date }) {
            csv += "\(formatter.string(from: snapshot.date)),\(snapshot.breaksCompleted),\(snapshot.breaksSkipped),\(Int(snapshot.totalBreakTime)),\(Int(snapshot.totalFocusTime))\n"
        }
        return csv
    }

    // MARK: - Helpers

    private func save() {
        do {
            try modelContext.save()
        } catch {
            print("StatisticsManager: Failed to save: \(error)")
        }
    }
}
