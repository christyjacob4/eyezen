import Foundation
import Observation

enum BreakKind: String, Codable, Sendable {
    case short, long, micro

    var title: String {
        switch self {
        case .short: "Eye break"
        case .long: "Long break"
        case .micro: "Practice"
        }
    }
}

enum Phase: Equatable, Sendable {
    case idle
    case focus
    case rest(BreakKind)
}

/// Why the focus countdown is frozen. Several can be active at once.
enum PauseReason: String, CaseIterable, Sendable {
    case manual, call, away, idle, focusApp, fullscreen, game, focusFilter, schedule

    /// Lower sorts first when picking the reason to show.
    var priority: Int {
        switch self {
        case .manual: 0
        case .schedule: 1
        case .focusFilter: 2
        case .call: 3
        case .away: 4
        case .idle: 5
        case .game: 6
        case .fullscreen: 7
        case .focusApp: 8
        }
    }

    /// Pauses caused by the user not being at the screen. Long enough
    /// absences count as a break.
    var isAbsence: Bool { self == .away || self == .idle }

    var label: String {
        switch self {
        case .manual: "Paused"
        case .call: "In a call"
        case .away: "Screen locked"
        case .idle: "You're away"
        case .focusApp: "Focus app open"
        case .fullscreen: "Fullscreen"
        case .game: "Playing a game"
        case .focusFilter: "Paused by Focus"
        case .schedule: "Off schedule"
        }
    }

    var symbol: String {
        switch self {
        case .manual: "pause.fill"
        case .call: "video.fill"
        case .away: "lock.fill"
        case .idle: "moon.zzz.fill"
        case .focusApp: "app.badge.checkmark"
        case .fullscreen: "arrow.up.left.and.arrow.down.right"
        case .game: "gamecontroller.fill"
        case .focusFilter: "moon.fill"
        case .schedule: "calendar"
        }
    }
}

enum BreakOutcome: String, Sendable {
    case completed, skipped, snoozed
}

enum EngineEvent: Equatable, Sendable {
    case focusStarted
    case focusEnded(focused: TimeInterval, startedAt: Date, endedAt: Date)
    case breakStarted(BreakKind, duration: TimeInterval)
    case breakEnded(BreakKind, outcome: BreakOutcome, rested: TimeInterval, startedAt: Date)
    case naturalBreak(awayFor: TimeInterval)
    case preBreakWarning(secondsLeft: Int)
    case paused(PauseReason)
    case resumed(PauseReason, pausedFor: TimeInterval)
    case stopped
}

struct EngineSettings: Equatable, Sendable {
    var snoozeSeconds: TimeInterval = 5 * 60
    var snoozeLimit: Int = 2
    var warningSeconds: TimeInterval = 30
    /// After a call ends, guarantee at least this much focus before a break.
    var postCallGrace: TimeInterval = 60
}

/// The focus/break state machine. Time is derived from deadlines rather than
/// decremented per tick, so it stays correct across sleep and slow ticks.
@Observable
final class FocusEngine {
    @ObservationIgnored private let configProvider: () -> TimerConfig
    @ObservationIgnored private let settingsProvider: () -> EngineSettings
    @ObservationIgnored var now: () -> Date
    @ObservationIgnored var onEvent: ((EngineEvent) -> Void)?

    private(set) var phase: Phase = .idle
    private(set) var pauseReasons: Set<PauseReason> = []
    private(set) var phaseStart: Date?
    private(set) var phaseDuration: TimeInterval = 0
    private(set) var deadline: Date?
    private(set) var pausedRemaining: TimeInterval = 0
    private(set) var pausedSince: Date?
    private(set) var focusCyclesSinceLongBreak = 0
    private(set) var snoozesUsed = 0
    /// Last tick time. UI reads time-derived values through this so it refreshes.
    private(set) var clock: Date

    @ObservationIgnored private var activeSince: Date?
    @ObservationIgnored private var accumulatedFocus: TimeInterval = 0
    @ObservationIgnored private var warned = false
    @ObservationIgnored private var pendingBreak: BreakKind?
    /// Start of the absence (idle/away) in progress during this focus phase.
    @ObservationIgnored private var absenceStart: Date?
    /// Longest finished absence during the current pause. Only time actually
    /// away counts toward a natural break, not time paused for other reasons.
    @ObservationIgnored private var longestAbsence: TimeInterval = 0

    init(
        config: @escaping () -> TimerConfig,
        settings: @escaping () -> EngineSettings = { EngineSettings() },
        now: @escaping () -> Date = Date.init
    ) {
        self.configProvider = config
        self.settingsProvider = settings
        self.now = now
        self.clock = now()
    }

    // MARK: Derived state

    var config: TimerConfig { configProvider() }
    var settings: EngineSettings { settingsProvider() }

    var isFocusing: Bool { phase == .focus }
    var isOnBreak: Bool { if case .rest = phase { true } else { false } }
    var breakKind: BreakKind? { if case .rest(let kind) = phase { kind } else { nil } }

    /// True when the focus countdown is frozen.
    var isPaused: Bool { phase == .focus && deadline == nil }

    var primaryPauseReason: PauseReason? {
        pauseReasons.min { $0.priority < $1.priority }
    }

    var remaining: TimeInterval {
        if let deadline { return max(0, deadline.timeIntervalSince(clock)) }
        return pausedRemaining
    }

    var progress: Double {
        guard phaseDuration > 0 else { return 0 }
        return min(1, max(0, 1 - remaining / phaseDuration))
    }

    /// Seconds actually focused in the current focus phase (excludes pauses).
    var focusedSeconds: TimeInterval {
        accumulatedFocus + (activeSince.map { max(0, clock.timeIntervalSince($0)) } ?? 0)
    }

    var snoozesLeft: Int { max(0, settings.snoozeLimit - snoozesUsed) }

    var upcomingBreak: BreakKind {
        if let pendingBreak { return pendingBreak }
        let config = self.config
        if config.longBreak != nil, focusCyclesSinceLongBreak + 1 >= config.longBreakEvery { return .long }
        return .short
    }

    func duration(of kind: BreakKind) -> TimeInterval {
        switch kind {
        case .short, .micro: config.shortBreak
        case .long: config.longBreak ?? config.shortBreak
        }
    }

    // MARK: Commands

    func start() {
        if phase == .focus { return }
        if isOnBreak { finishBreak(.skipped); return }
        pauseReasons.remove(.manual)
        beginFocus(duration: config.focus)
    }

    func stop() {
        let t = now()
        clock = t
        switch phase {
        case .focus: endFocus(at: t)
        case .rest(let kind):
            onEvent?(.breakEnded(kind, outcome: .skipped, rested: rested(at: t), startedAt: phaseStart ?? t))
        case .idle: break
        }
        phase = .idle
        absenceStart = nil
        longestAbsence = 0
        deadline = nil
        pausedRemaining = config.focus
        phaseDuration = config.focus
        pausedSince = nil
        pauseReasons.remove(.manual)
        onEvent?(.stopped)
    }

    /// Adds a pause reason. `since` lets idle detection rewind to when input stopped,
    /// so idle minutes don't count as focus.
    func pause(_ reason: PauseReason, since: Date? = nil) {
        guard !pauseReasons.contains(reason) else { return }
        pauseReasons.insert(reason)
        guard phase == .focus else { return }

        let t = now()
        clock = t
        let floor = activeSince ?? pausedSince ?? phaseStart ?? t
        let reasonStart = min(t, max(since ?? t, floor))
        if deadline != nil {
            let rewind = t.timeIntervalSince(reasonStart)
            pausedRemaining = min(phaseDuration, remaining + rewind)
            accumulateFocus(until: reasonStart)
            deadline = nil
            pausedSince = reasonStart
            longestAbsence = 0
        }
        if reason.isAbsence, absenceStart == nil {
            absenceStart = reasonStart
        }
        onEvent?(.paused(reason))
    }

    func resume(_ reason: PauseReason) {
        guard pauseReasons.remove(reason) != nil else { return }
        let t = now()
        if reason.isAbsence, !pauseReasons.contains(where: \.isAbsence), let start = absenceStart {
            longestAbsence = max(longestAbsence, t.timeIntervalSince(start))
            absenceStart = nil
        }
        guard pauseReasons.isEmpty, phase == .focus, deadline == nil else { return }

        clock = t
        let pausedFor = t.timeIntervalSince(pausedSince ?? t)
        let away = longestAbsence
        longestAbsence = 0
        let upcoming = upcomingBreak

        if away >= max(20, duration(of: upcoming)) {
            endFocus(at: pausedSince ?? t)
            if upcoming == .long || away >= (config.longBreak ?? .infinity) {
                focusCyclesSinceLongBreak = 0
            } else {
                focusCyclesSinceLongBreak += 1
            }
            pendingBreak = nil
            snoozesUsed = 0
            onEvent?(.naturalBreak(awayFor: away))
            beginFocus(duration: config.focus)
            return
        }

        var remaining = pausedRemaining
        if reason == .call { remaining = max(remaining, min(settings.postCallGrace, phaseDuration)) }
        deadline = t.addingTimeInterval(remaining)
        activeSince = t
        pausedSince = nil
        onEvent?(.resumed(reason, pausedFor: pausedFor))
    }

    func togglePause() {
        if pauseReasons.contains(.manual) {
            resume(.manual)
        } else if phase == .focus {
            pause(.manual)
        } else if phase == .idle {
            start()
        }
    }

    func startBreak(kind: BreakKind? = nil, duration: TimeInterval? = nil) {
        let t = now()
        clock = t
        if phase == .focus { endFocus(at: t) }
        if case .rest(let current) = phase {
            onEvent?(.breakEnded(current, outcome: .skipped, rested: rested(at: t), startedAt: phaseStart ?? t))
        }
        let kind = kind ?? upcomingBreak
        let length = duration ?? self.duration(of: kind)
        pendingBreak = nil
        pauseReasons.remove(.manual)
        phase = .rest(kind)
        phaseStart = t
        phaseDuration = length
        deadline = t.addingTimeInterval(length)
        pausedSince = nil
        onEvent?(.breakStarted(kind, duration: length))
    }

    func skipBreak() { finishBreak(.skipped) }

    /// Postpones the next break. During a break it ends the break and
    /// schedules the same break again after the snooze.
    func snooze() {
        guard snoozesLeft > 0 else { return }
        let extra = settings.snoozeSeconds
        switch phase {
        case .rest:
            finishBreak(.snoozed)
        case .focus:
            snoozesUsed += 1
            phaseDuration += extra
            if let deadline {
                self.deadline = deadline.addingTimeInterval(extra)
            } else {
                pausedRemaining += extra
            }
            warned = false
        case .idle:
            break
        }
    }

    /// Re-reads durations after a settings change, keeping elapsed focus time.
    func reconfigure(restart: Bool = false) {
        let t = now()
        clock = t
        switch phase {
        case .idle:
            phaseDuration = config.focus
            pausedRemaining = config.focus
        case .focus:
            if restart {
                endFocus(at: t)
                focusCyclesSinceLongBreak = 0
                pendingBreak = nil
                beginFocus(duration: config.focus)
                return
            }
            let elapsed = max(0, phaseDuration - remaining)
            let newRemaining = max(5, config.focus - elapsed)
            phaseDuration = elapsed + newRemaining
            if deadline != nil {
                deadline = t.addingTimeInterval(newRemaining)
            } else {
                pausedRemaining = newRemaining
            }
        case .rest:
            break
        }
    }

    func tick() {
        let t = now()
        clock = t
        guard deadline != nil else { return }
        let left = remaining

        if phase == .focus, !warned {
            let warning = settings.warningSeconds
            if warning > 0, left > 0, left <= warning, phaseDuration > warning + 5 {
                warned = true
                onEvent?(.preBreakWarning(secondsLeft: Int(left.rounded())))
            }
        }

        guard left <= 0 else { return }
        switch phase {
        case .focus: startBreak()
        case .rest: finishBreak(.completed)
        case .idle: break
        }
    }

    // MARK: Internals

    private func beginFocus(duration: TimeInterval) {
        let t = now()
        clock = t
        phase = .focus
        phaseStart = t
        phaseDuration = duration
        accumulatedFocus = 0
        warned = false
        // Absences that began before this phase (e.g. locking during a break) were
        // already rested through; they don't count again as a natural break.
        absenceStart = nil
        longestAbsence = 0
        if pauseReasons.isEmpty {
            deadline = t.addingTimeInterval(duration)
            activeSince = t
            pausedSince = nil
        } else {
            deadline = nil
            pausedRemaining = duration
            activeSince = nil
            pausedSince = t
        }
        onEvent?(.focusStarted)
    }

    private func endFocus(at time: Date) {
        accumulateFocus(until: time)
        let focused = accumulatedFocus
        let started = phaseStart ?? time
        accumulatedFocus = 0
        onEvent?(.focusEnded(focused: focused, startedAt: started, endedAt: time))
    }

    /// Time spent in the current break, capped at its length (e.g. if the Mac slept through it).
    private func rested(at time: Date) -> TimeInterval {
        min(phaseDuration, max(0, time.timeIntervalSince(phaseStart ?? time)))
    }

    private func accumulateFocus(until time: Date) {
        if let activeSince {
            accumulatedFocus += max(0, time.timeIntervalSince(activeSince))
        }
        activeSince = nil
    }

    private func finishBreak(_ outcome: BreakOutcome) {
        guard case .rest(let kind) = phase else { return }
        let t = now()
        clock = t
        onEvent?(.breakEnded(kind, outcome: outcome, rested: rested(at: t), startedAt: phaseStart ?? t))

        switch outcome {
        case .completed:
            if kind == .long { focusCyclesSinceLongBreak = 0 } else if kind == .short { focusCyclesSinceLongBreak += 1 }
            snoozesUsed = 0
            beginFocus(duration: config.focus)
        case .skipped:
            if kind == .long { focusCyclesSinceLongBreak = 0 } else if kind == .short { focusCyclesSinceLongBreak += 1 }
            snoozesUsed = 0
            beginFocus(duration: config.focus)
        case .snoozed:
            snoozesUsed += 1
            pendingBreak = kind == .micro ? nil : kind
            beginFocus(duration: settings.snoozeSeconds)
        }
    }
}
