import Foundation

/// What Eyezen Pro adds. Everyone has all of it for their first week.
nonisolated enum ProFeature: String, CaseIterable, Identifiable, Sendable {
    case ringsAndAwards, activityInsights, personalBreakScreen, automation, history

    var id: String { rawValue }

    var title: String {
        switch self {
        case .ringsAndAwards: "Rings and awards"
        case .activityInsights: "Activity insights"
        case .personalBreakScreen: "Your own break screen"
        case .automation: "Schedules and automation"
        case .history: "Full history and sharing"
        }
    }

    var blurb: String {
        switch self {
        case .ringsAndAwards: "Three daily rings for focus, rest and your eyes, streaks to keep, and awards to earn and share."
        case .activityInsights: "See where your time goes: apps, sites, Claude Code sessions, deep work and a timeline of your day."
        case .personalBreakScreen: "Eleven more scenes that take turns, your own photo and message, and your choice of sounds."
        case .automation: "Your own rhythm, working hours, Focus filters and strict mode."
        case .history: "Every day you've recorded, not just this week: a print of each one in Your Year, and cards to share."
        }
    }

    var symbol: String {
        switch self {
        case .ringsAndAwards: "rosette"
        case .activityInsights: "chart.bar.xaxis"
        case .personalBreakScreen: "photo.on.rectangle"
        case .automation: "calendar.badge.clock"
        case .history: "clock.arrow.circlepath"
        }
    }
}

/// Where Eyezen stands with Pro.
nonisolated enum ProAccess: Equatable, Sendable {
    case licensed
    /// The free first week, with this many days left, counting today.
    case trial(daysLeft: Int)
    case free

    var isUnlocked: Bool { self != .free }
}

/// A license activated on this Mac.
nonisolated struct StoredLicense: Codable, Equatable, Sendable {
    var key: String
    /// Dodo's ID for this Mac's activation.
    var instanceID: String
    var productID: String
    var email: String?
    var activatedAt: Date
    /// The last time Dodo confirmed the license is still good.
    var lastValidatedAt: Date
}

/// The rules for Pro. Pure, so they're unit-tested.
nonisolated enum ProRules {
    static let trialDays = 7
    /// Without a connection, a license keeps working this long after it was last confirmed.
    static let offlineGraceDays = 30
    /// Without Pro, the dashboard goes back this many days, today included.
    static let freeHistoryDays = 7

    static func access(license: StoredLicense?, firstLaunch: Date, now: Date, calendar: Calendar = .current) -> ProAccess {
        if let license, isConfirmed(license, now: now) { return .licensed }
        let left = trialDaysLeft(firstLaunch: firstLaunch, now: now, calendar: calendar)
        return left > 0 ? .trial(daysLeft: left) : .free
    }

    /// Days left in the free week, counting today. The week is the day of the first launch
    /// and the six after it.
    static func trialDaysLeft(firstLaunch: Date, now: Date, calendar: Calendar = .current) -> Int {
        let used = calendar.dateComponents([.day], from: calendar.startOfDay(for: firstLaunch),
                                           to: calendar.startOfDay(for: now)).day ?? 0
        return min(trialDays, max(0, trialDays - used))
    }

    /// A license counts while Dodo has confirmed it recently enough; offline, that's the grace period.
    static func isConfirmed(_ license: StoredLicense, now: Date) -> Bool {
        now.timeIntervalSince(license.lastValidatedAt) < TimeInterval(offlineGraceDays) * 86_400
    }

    /// The first day the dashboard shows without Pro.
    static func earliestFreeDay(now: Date, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .day, value: -(freeHistoryDays - 1), to: calendar.startOfDay(for: now)) ?? now
    }
}
