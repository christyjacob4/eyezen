import Foundation
import SwiftData

@Model
class Session {
    var startTime: Date
    var endTime: Date?
    var type: String        // "focus", "break", "micro_break"
    var outcome: String     // "completed", "skipped", "interrupted"
    var snoozesUsed: Int

    var duration: TimeInterval { (endTime ?? Date()).timeIntervalSince(startTime) }
    var hourOfDay: Int { Calendar.current.component(.hour, from: startTime) }
    var dayOfWeek: Int { Calendar.current.component(.weekday, from: startTime) }

    init(startTime: Date = Date(), endTime: Date? = nil, type: String, outcome: String = "completed", snoozesUsed: Int = 0) {
        self.startTime = startTime
        self.endTime = endTime
        self.type = type
        self.outcome = outcome
        self.snoozesUsed = snoozesUsed
    }
}
