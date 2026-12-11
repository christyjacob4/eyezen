import Foundation
import SwiftData

// MARK: - Session

/// A completed focus period or break. Kept from v1 so existing stores migrate
/// with SwiftData's lightweight migration (new properties all have defaults).
@Model
final class Session {
    var startTime: Date
    var endTime: Date?
    /// "focus", "break", "micro_break"
    var type: String
    /// "completed", "skipped", "snoozed", "natural", "interrupted"
    var outcome: String
    var snoozesUsed: Int
    /// "short" or "long" for breaks; empty for focus sessions.
    var breakKind: String = ""
    /// Comma-separated exercise identifiers shown during a break.
    var exerciseIDs: String = ""
    /// Focus mode identifier active when the session ran.
    var mode: String = ""

    var duration: TimeInterval { (endTime ?? Date()).timeIntervalSince(startTime) }
    var hourOfDay: Int { Calendar.current.component(.hour, from: startTime) }
    var dayOfWeek: Int { Calendar.current.component(.weekday, from: startTime) }

    init(
        startTime: Date = Date(),
        endTime: Date? = nil,
        type: String,
        outcome: String = "completed",
        snoozesUsed: Int = 0,
        breakKind: String = "",
        exerciseIDs: String = "",
        mode: String = ""
    ) {
        self.startTime = startTime
        self.endTime = endTime
        self.type = type
        self.outcome = outcome
        self.snoozesUsed = snoozesUsed
        self.breakKind = breakKind
        self.exerciseIDs = exerciseIDs
        self.mode = mode
    }
}

// MARK: - Pause

/// A stretch of time the focus timer was paused, manually or by Smart Pause.
@Model
final class Pause {
    var startTime: Date
    var endTime: Date?
    /// See `PauseReason`.
    var reason: String
    var session: Session?

    var duration: TimeInterval { (endTime ?? Date()).timeIntervalSince(startTime) }

    init(startTime: Date = Date(), endTime: Date? = nil, reason: String, session: Session? = nil) {
        self.startTime = startTime
        self.endTime = endTime
        self.reason = reason
        self.session = session
    }
}

// MARK: - DailySnapshot

/// Per-day rollup used for streaks and charts.
@Model
final class DailySnapshot {
    @Attribute(.unique) var date: Date
    var breaksCompleted: Int
    var breaksSkipped: Int
    var totalBreakTime: TimeInterval
    var totalFocusTime: TimeInterval
    var longestFocusStreak: TimeInterval
    var averageWorkInterval: TimeInterval
    var goalTarget: Int
    /// Times you stepped away long enough that Eyezen counted it as a break.
    var naturalBreaks: Int = 0
    var breaksSnoozed: Int = 0

    init(
        date: Date,
        breaksCompleted: Int = 0,
        breaksSkipped: Int = 0,
        totalBreakTime: TimeInterval = 0,
        totalFocusTime: TimeInterval = 0,
        longestFocusStreak: TimeInterval = 0,
        averageWorkInterval: TimeInterval = 0,
        goalTarget: Int = 8,
        naturalBreaks: Int = 0,
        breaksSnoozed: Int = 0
    ) {
        self.date = date
        self.breaksCompleted = breaksCompleted
        self.breaksSkipped = breaksSkipped
        self.totalBreakTime = totalBreakTime
        self.totalFocusTime = totalFocusTime
        self.longestFocusStreak = longestFocusStreak
        self.averageWorkInterval = averageWorkInterval
        self.goalTarget = goalTarget
        self.naturalBreaks = naturalBreaks
        self.breaksSnoozed = breaksSnoozed
    }

    /// Share of due breaks you actually rested for (taken or away), 0...1.
    var eyeCareScore: Double? {
        let rested = breaksCompleted + naturalBreaks
        let total = rested + breaksSkipped
        return total > 0 ? Double(rested) / Double(total) : nil
    }
}

// MARK: - ActivitySegment

/// A contiguous stretch of time spent in one app (and, where known, one tab,
/// window or Claude Code session).
@Model
final class ActivitySegment {
    #Index<ActivitySegment>([\.start])

    var start: Date
    var end: Date
    var bundleID: String
    var appName: String
    /// Window or tab title, if title tracking is on.
    var title: String?
    /// Registrable host for browser tabs, e.g. "github.com".
    var domain: String?
    /// Full URL, only stored when the user opts in.
    var url: String?
    /// Extra context such as the Claude Code project, e.g. "Claude Code · eyezen".
    var context: String?
    var category: String

    var duration: TimeInterval { max(0, end.timeIntervalSince(start)) }

    init(
        start: Date,
        end: Date,
        bundleID: String,
        appName: String,
        title: String? = nil,
        domain: String? = nil,
        url: String? = nil,
        context: String? = nil,
        category: String
    ) {
        self.start = start
        self.end = end
        self.bundleID = bundleID
        self.appName = appName
        self.title = title
        self.domain = domain
        self.url = url
        self.context = context
        self.category = category
    }
}

// MARK: - SavedDayPrint

/// A finished day's print, kept for the collection after the activity it was drawn from is
/// purged. The print itself is stored as JSON, so its shape can grow without a migration.
@Model
final class SavedDayPrint {
    #Index<SavedDayPrint>([\.date])

    /// The start of the day.
    var date: Date
    var data: Data

    init(date: Date, data: Data) {
        self.date = date
        self.data = data
    }
}

// MARK: - Container

enum SharedModelContainer {
    static let schema = Schema([Session.self, Pause.self, DailySnapshot.self, ActivitySegment.self, SavedDayPrint.self])

    static var isRunningTests: Bool {
        ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
    }

    static let shared: ModelContainer = {
        #if DEBUG
        if DemoMode.isOn {
            // `-EyezenDemoStore path` opens a copy of a real store instead of sample data.
            if let path = DemoMode.storePath {
                return (try? ModelContainer(for: schema, configurations: ModelConfiguration(schema: schema, url: URL(fileURLWithPath: path))))
                    ?? make(inMemory: true)
            }
            return make(inMemory: true)
        }
        #endif
        return make(inMemory: isRunningTests)
    }()

    /// `~/Library/Application Support/Eyezen/Eyezen.store`. Eyezen isn't sandboxed, so
    /// SwiftData's default location would be a `default.store` shared with other apps.
    static var storeURL: URL {
        let directory = URL.applicationSupportDirectory.appending(path: "Eyezen", directoryHint: .isDirectory)
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        return directory.appending(path: "Eyezen.store")
    }

    static func make(inMemory: Bool) -> ModelContainer {
        let config = inMemory
            ? ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            : ModelConfiguration(schema: schema, url: storeURL)
        do {
            return try ModelContainer(for: schema, configurations: config)
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
    }
}
