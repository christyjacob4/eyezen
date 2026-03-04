import Foundation
import SwiftData

@Model
class Pause {
    var startTime: Date
    var endTime: Date?
    var reason: String      // "meeting", "video", "calendar", "deep_focus", "gaming", "screen_sharing", "idle", "manual"
    var session: Session?

    var duration: TimeInterval { (endTime ?? Date()).timeIntervalSince(startTime) }

    init(startTime: Date = Date(), endTime: Date? = nil, reason: String, session: Session? = nil) {
        self.startTime = startTime
        self.endTime = endTime
        self.reason = reason
        self.session = session
    }
}
