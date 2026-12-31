import Foundation

/// A rhythm of focus and rest.
nonisolated enum FocusMode: String, CaseIterable, Identifiable, Codable, Sendable {
    case eyeCare
    case pomodoro
    case deepWork
    case custom

    var id: String { rawValue }

    var title: String {
        switch self {
        case .eyeCare: "Eye Care"
        case .pomodoro: "Pomodoro"
        case .deepWork: "Deep Work"
        case .custom: "Custom"
        }
    }

    var symbol: String {
        switch self {
        case .eyeCare: "eye"
        case .pomodoro: "timer"
        case .deepWork: "brain.head.profile"
        case .custom: "slider.horizontal.3"
        }
    }

    var blurb: String {
        switch self {
        case .eyeCare: "20 min focus, 30 s looking far away, 5 min rest every hour. The 20-20-20 rule, with longer breaks."
        case .pomodoro: "25 min focus, 5 min break, 15 min long break after four rounds."
        case .deepWork: "50 min focus, 10 min break. For long, uninterrupted work."
        case .custom: "Your own rhythm."
        }
    }
}

/// Durations resolved from a mode and the user's custom values.
nonisolated struct TimerConfig: Equatable, Sendable {
    var focus: TimeInterval
    var shortBreak: TimeInterval
    /// `nil` when long breaks are off.
    var longBreak: TimeInterval?
    /// Long break after this many completed focus sessions.
    var longBreakEvery: Int

    /// Compact label such as "20m/30s" or "25m/5m".
    var shortLabel: String {
        let b = shortBreak >= 60 ? "\(Int(shortBreak / 60))m" : "\(Int(shortBreak))s"
        return "\(Int(focus / 60))m/\(b)"
    }

    static func preset(_ mode: FocusMode) -> TimerConfig? {
        switch mode {
        // Johnson & Rosenfield (2023) found 20 s breaks alone may not be enough, so these are
        // longer, and there's a proper rest every hour.
        case .eyeCare: TimerConfig(focus: 20 * 60, shortBreak: Exercise.shortest, longBreak: 5 * 60, longBreakEvery: 3)
        case .pomodoro: TimerConfig(focus: 25 * 60, shortBreak: 5 * 60, longBreak: 15 * 60, longBreakEvery: 4)
        case .deepWork: TimerConfig(focus: 50 * 60, shortBreak: 10 * 60, longBreak: nil, longBreakEvery: 4)
        case .custom: nil
        }
    }
}
