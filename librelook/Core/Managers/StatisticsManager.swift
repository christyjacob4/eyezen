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

class StatisticsManager: ObservableObject {
    @Published var todayStats: DailyStatistics
    @Published var allTimeStats: [DailyStatistics]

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
        saveStatistics()
    }

    func recordBreakSkipped() {
        todayStats.breaksSkipped += 1
        saveStatistics()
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
}
