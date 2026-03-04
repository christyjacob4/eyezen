import Foundation
import SwiftData

@Model
class DailySnapshot {
    @Attribute(.unique) var date: Date
    var breaksCompleted: Int
    var breaksSkipped: Int
    var totalBreakTime: TimeInterval
    var totalFocusTime: TimeInterval
    var longestFocusStreak: TimeInterval
    var averageWorkInterval: TimeInterval
    var goalTarget: Int

    init(date: Date, breaksCompleted: Int = 0, breaksSkipped: Int = 0, totalBreakTime: TimeInterval = 0, totalFocusTime: TimeInterval = 0, longestFocusStreak: TimeInterval = 0, averageWorkInterval: TimeInterval = 0, goalTarget: Int = 8) {
        self.date = date
        self.breaksCompleted = breaksCompleted
        self.breaksSkipped = breaksSkipped
        self.totalBreakTime = totalBreakTime
        self.totalFocusTime = totalFocusTime
        self.longestFocusStreak = longestFocusStreak
        self.averageWorkInterval = averageWorkInterval
        self.goalTarget = goalTarget
    }
}
