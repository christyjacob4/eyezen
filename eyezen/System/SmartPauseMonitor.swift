import AppKit
import Observation

/// Watches for moments when a break reminder would be unwelcome or pointless:
/// calls, being away, games, focus apps, fullscreen, or being outside your schedule.
@Observable
final class SmartPauseMonitor {
    private(set) var active: Set<PauseReason> = []
    /// When input stopped, for the current idle period.
    private(set) var idleSince: Date?

    @ObservationIgnored var onChange: ((_ added: Set<PauseReason>, _ removed: Set<PauseReason>) -> Void)?
    @ObservationIgnored var now: () -> Date = Date.init

    @ObservationIgnored private let prefs: Preferences
    @ObservationIgnored private var timer: Timer?
    @ObservationIgnored private var observers: [(NotificationCenter, NSObjectProtocol)] = []
    /// Tracked separately so, e.g., the display waking at the lock screen doesn't end "away".
    @ObservationIgnored private var screenLocked = false
    @ObservationIgnored private var displayAsleep = false
    @ObservationIgnored private var systemAsleep = false
    @ObservationIgnored private var sessionInactive = false
    @ObservationIgnored private var callReadings: [Bool] = []

    init(prefs: Preferences) {
        self.prefs = prefs
    }

    func start() {
        guard timer == nil else { return }
        let workspace = NSWorkspace.shared.notificationCenter
        observe(workspace, NSWorkspace.willSleepNotification) { $0.update { $0.systemAsleep = true } }
        observe(workspace, NSWorkspace.didWakeNotification) { $0.update { $0.systemAsleep = false } }
        observe(workspace, NSWorkspace.screensDidSleepNotification) { $0.update { $0.displayAsleep = true } }
        observe(workspace, NSWorkspace.screensDidWakeNotification) { $0.update { $0.displayAsleep = false } }
        observe(workspace, NSWorkspace.sessionDidResignActiveNotification) { $0.update { $0.sessionInactive = true } }
        observe(workspace, NSWorkspace.sessionDidBecomeActiveNotification) { $0.update { $0.sessionInactive = false } }
        let distributed = DistributedNotificationCenter.default()
        observe(distributed, Notification.Name("com.apple.screenIsLocked")) { $0.update { $0.screenLocked = true } }
        observe(distributed, Notification.Name("com.apple.screenIsUnlocked")) { $0.update { $0.screenLocked = false } }
        observe(workspace, NSWorkspace.didActivateApplicationNotification) { $0.evaluate() }

        let timer = Timer(timeInterval: 3, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.evaluate() }
        }
        timer.tolerance = 0.5
        RunLoop.main.add(timer, forMode: .common)
        self.timer = timer
        evaluate()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        for (center, token) in observers { center.removeObserver(token) }
        observers.removeAll()
    }

    /// Re-checks every condition and reports what changed.
    func evaluate() {
        // Notifications set these, but the one that clears them doesn't always come (waking
        // from sleep can leave "the display slept" unanswered), so check what's actually true.
        let away = SystemActivity.awayState()
        if screenLocked, !away.screenLocked { screenLocked = false }
        if displayAsleep, !away.displaysAsleep { displayAsleep = false }
        if sessionInactive, !away.sessionInactive { sessionInactive = false }
        let t = now()
        var next: Set<PauseReason> = []

        // A sleeping Mac is always away; locks and dark screens count when enabled.
        let screenAway = screenLocked || displayAsleep || sessionInactive
        if systemAsleep || (prefs.pauseWhenLocked && screenAway) { next.insert(.away) }

        if prefs.pauseForCalls {
            let inCall = SystemActivity.isCameraInUse() || SystemActivity.isMicrophoneInUse()
            callReadings = Array((callReadings + [inCall]).suffix(2))
            // Two readings in a row avoid flicker from brief mic use (e.g. dictation).
            let wasInCall = active.contains(.call)
            if callReadings.allSatisfy({ $0 }) || (wasInCall && callReadings.contains(true)) {
                next.insert(.call)
            }
        } else {
            callReadings.removeAll()
        }

        // Sitting still in a call isn't being away, and "away" already covers idle.
        if prefs.pauseWhenIdle, !next.contains(.call), !next.contains(.away) {
            let idle = SystemActivity.idleSeconds()
            if idle >= TimeInterval(max(1, prefs.idleMinutes) * 60) {
                next.insert(.idle)
                if idleSince == nil { idleSince = t.addingTimeInterval(-idle) }
            } else {
                idleSince = nil
            }
        } else {
            idleSince = nil
        }

        if let bundleID = NSWorkspace.shared.frontmostApplication?.bundleIdentifier,
           prefs.focusAppBundleIDs.contains(bundleID) {
            next.insert(.focusApp)
        }

        if prefs.pauseForGames, SystemActivity.isFrontmostAppAGame() {
            next.insert(.game)
        } else if prefs.pauseForFullscreen, SystemActivity.isFrontmostAppFullscreen() {
            next.insert(.fullscreen)
        }

        if isOutsideSchedule(t) { next.insert(.schedule) }

        let added = next.subtracting(active)
        let removed = active.subtracting(next)
        guard !added.isEmpty || !removed.isEmpty else { return }
        active = next
        onChange?(added, removed)
    }

    func isOutsideSchedule(_ date: Date, calendar: Calendar = .current) -> Bool {
        // The schedule is part of Eyezen Pro.
        if prefs.skipWeekendsActive, calendar.isDateInWeekend(date) { return true }
        if prefs.workingHoursActive {
            let hour = calendar.component(.hour, from: date)
            let start = prefs.workStartHour, end = prefs.workEndHour
            let inside = start <= end ? (hour >= start && hour < end) : (hour >= start || hour < end)
            if !inside { return true }
        }
        return false
    }

    private func update(_ change: (SmartPauseMonitor) -> Void) {
        change(self)
        evaluate()
    }

    private func observe(_ center: NotificationCenter, _ name: Notification.Name,
                         _ handler: @escaping @MainActor (SmartPauseMonitor) -> Void) {
        let token = center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self else { return }
                handler(self)
            }
        }
        observers.append((center, token))
    }
}
