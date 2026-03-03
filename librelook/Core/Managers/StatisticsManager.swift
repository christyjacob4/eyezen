import Foundation
import Combine

struct BreakStatistic: Codable {
    let date: Date
    let duration: TimeInterval
    let wasSkipped: Bool
}

struct DailyStatistics: Codable {
    let date: Date
    var breaksCompleted: Int
    var breaksSkipped: Int
    var totalBreakTime: TimeInterval
    var workTime: TimeInterval
}

struct SessionHistoryEntry: Codable, Identifiable {
    var id: Date { timestamp }
    let timestamp: Date
    let type: String // "completed" or "skipped"
    let duration: TimeInterval
}

class StatisticsManager: ObservableObject {
    @Published var todayStats: DailyStatistics
    @Published var allTimeStats: [DailyStatistics]
    @Published var sessionHistory: [SessionHistoryEntry]

    private let statsKey = StorageKeys.dailyStats

    init() {
        // Load existing statistics
        let loadedStats: [DailyStatistics]
        if let data = UserDefaults.standard.data(forKey: statsKey),
           let decoded = try? JSONDecoder().decode([DailyStatistics].self, from: data) {
            loadedStats = decoded
        } else {
            loadedStats = []
        }

        // Load session history
        if let histData = UserDefaults.standard.data(forKey: StorageKeys.sessionHistory),
           let decoded = try? JSONDecoder().decode([SessionHistoryEntry].self, from: histData) {
            self.sessionHistory = Array(decoded.suffix(20))
        } else {
            self.sessionHistory = []
        }

        // Get or create today's stats
        let today = Calendar.current.startOfDay(for: Date())
        if let existingToday = loadedStats.first(where: { Calendar.current.isDate($0.date, inSameDayAs: today) }) {
            self.todayStats = existingToday
        } else {
            self.todayStats = DailyStatistics(date: today, breaksCompleted: 0, breaksSkipped: 0, totalBreakTime: 0, workTime: 0)
        }

        self.allTimeStats = loadedStats
    }

    func recordBreakCompleted(duration: TimeInterval) {
        todayStats.breaksCompleted += 1
        todayStats.totalBreakTime += duration
        addSessionEntry(type: "completed", duration: duration)
        saveStatistics()
    }

    func recordBreakSkipped() {
        todayStats.breaksSkipped += 1
        addSessionEntry(type: "skipped", duration: 0)
        saveStatistics()
    }

    private func addSessionEntry(type: String, duration: TimeInterval) {
        let entry = SessionHistoryEntry(timestamp: Date(), type: type, duration: duration)
        sessionHistory.append(entry)
        if sessionHistory.count > 20 { sessionHistory.removeFirst(sessionHistory.count - 20) }
        if let data = try? JSONEncoder().encode(sessionHistory) {
            UserDefaults.standard.set(data, forKey: StorageKeys.sessionHistory)
        }
    }

    func recordWorkTime(duration: TimeInterval) {
        todayStats.workTime += duration
        saveStatistics()
    }

    private func saveStatistics() {
        // Update or add today's stats
        let today = Calendar.current.startOfDay(for: Date())
        if let index = allTimeStats.firstIndex(where: { Calendar.current.isDate($0.date, inSameDayAs: today) }) {
            allTimeStats[index] = todayStats
        } else {
            allTimeStats.append(todayStats)
        }

        // Save to UserDefaults
        if let encoded = try? JSONEncoder().encode(allTimeStats) {
            UserDefaults.standard.set(encoded, forKey: statsKey)
        }
    }

    func getWeeklyStats() -> [DailyStatistics] {
        let calendar = Calendar.current
        let today = Date()
        let weekAgo = calendar.date(byAdding: .day, value: -7, to: today)!

        return allTimeStats.filter { $0.date >= weekAgo }
    }

    func getTotalBreaksCompleted() -> Int {
        allTimeStats.reduce(0) { $0 + $1.breaksCompleted }
    }

    func getTotalBreakTime() -> TimeInterval {
        allTimeStats.reduce(0) { $0 + $1.totalBreakTime }
    }

    func getCompletionRate() -> Double {
        let total = getTotalBreaksCompleted() + allTimeStats.reduce(0) { $0 + $1.breaksSkipped }
        guard total > 0 else { return 0 }
        return Double(getTotalBreaksCompleted()) / Double(total)
    }
    
    func getTodayFocusTime() -> TimeInterval {
        return todayStats.workTime
    }
    
    func getTodayBreakCount() -> Int {
        return todayStats.breaksCompleted
    }

    func getCurrentStreak() -> Int {
        let calendar = Calendar.current
        var streak = 0
        var currentDate = Date()

        for _ in 0..<365 {
            let dayStart = calendar.startOfDay(for: currentDate)
            if let dayStats = allTimeStats.first(where: { calendar.isDate($0.date, inSameDayAs: dayStart) }),
               dayStats.breaksCompleted > 0 {
                streak += 1
                currentDate = calendar.date(byAdding: .day, value: -1, to: currentDate)!
            } else {
                break
            }
        }

        return streak
    }

    func getLast7DaysBreakCounts() -> [(day: String, count: Int)] {
        let calendar = Calendar.current
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE"

        var result: [(day: String, count: Int)] = []
        for i in (0..<7).reversed() {
            let date = calendar.date(byAdding: .day, value: -i, to: Date())!
            let dayStart = calendar.startOfDay(for: date)
            let count = allTimeStats
                .first(where: { calendar.isDate($0.date, inSameDayAs: dayStart) })?
                .breaksCompleted ?? 0
            result.append((day: formatter.string(from: date), count: count))
        }
        return result
    }

    struct DayChartData: Identifiable {
        let id: Int // day index 0-6
        let day: String
        let completed: Int
        let skipped: Int
        let focusMinutes: Int
        let isToday: Bool
    }

    func getWeekChartData(weeksAgo: Int) -> [DayChartData] {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let todayWeekday = calendar.component(.weekday, from: today)
        let startOfThisWeek = calendar.date(byAdding: .day, value: -(todayWeekday - calendar.firstWeekday), to: today)!
        let startDate = calendar.date(byAdding: .weekOfYear, value: -weeksAgo, to: startOfThisWeek)!

        let dayFormatter = DateFormatter()
        dayFormatter.dateFormat = "E"

        var result: [DayChartData] = []
        for i in 0..<7 {
            let date = calendar.date(byAdding: .day, value: i, to: startDate)!
            let stats = allTimeStats.first(where: { calendar.isDate($0.date, inSameDayAs: date) })
            result.append(DayChartData(
                id: i,
                day: String(dayFormatter.string(from: date).prefix(1)),
                completed: stats?.breaksCompleted ?? 0,
                skipped: stats?.breaksSkipped ?? 0,
                focusMinutes: Int((stats?.workTime ?? 0) / 60),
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
        let todayWeekday = calendar.component(.weekday, from: today)
        let startOfThisWeek = calendar.date(byAdding: .day, value: -(todayWeekday - calendar.firstWeekday), to: today)!
        let startDate = calendar.date(byAdding: .weekOfYear, value: -weeksAgo, to: startOfThisWeek)!
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return "Week of \(formatter.string(from: startDate))"
    }

    func exportToCSV() -> String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy-MM-dd"

        var csv = "Date,Breaks Completed,Breaks Skipped,Total Break Time (s),Work Time (s)\n"
        for stat in allTimeStats.sorted(by: { $0.date < $1.date }) {
            csv += "\(formatter.string(from: stat.date)),\(stat.breaksCompleted),\(stat.breaksSkipped),\(Int(stat.totalBreakTime)),\(Int(stat.workTime))\n"
        }
        return csv
    }
}
