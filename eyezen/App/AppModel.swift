import AppIntents
import AppKit
import Observation
import SwiftData
import SwiftUI

/// Owns the app's engines and services and routes events between them.
@Observable
final class AppModel {
    static let shared: AppModel = {
        #if DEBUG
        if DemoMode.isOn { return AppModel(defaults: DemoMode.defaults, claudeRoot: DemoMode.claudeRoot) }
        #endif
        return AppModel()
    }()

    let prefs: Preferences
    let engine: FocusEngine
    let stats: StatsStore
    let claude: ClaudeCodeMonitor
    let tracker: ActivityTracker
    let smartPause: SmartPauseMonitor

    @ObservationIgnored let notifications = NotificationService()
    @ObservationIgnored let media = MediaController()
    @ObservationIgnored private(set) lazy var overlay = BreakOverlayController(model: self)
    @ObservationIgnored var openWindowAction: OpenWindowAction?
    @ObservationIgnored var openSettingsAction: OpenSettingsAction?

    /// The routine for the break in progress.
    private(set) var breakPlan: BreakPlan?

    @ObservationIgnored private var forcedPlan: BreakPlan?
    @ObservationIgnored private var breakRotation = Int.random(in: 0..<8)
    @ObservationIgnored private var ticker: Timer?
    @ObservationIgnored private var openPauses: [PauseReason: Pause] = [:]
    @ObservationIgnored private var watchers: [Task<Void, Never>] = []
    @ObservationIgnored private var launched = false

    init(container: ModelContainer = SharedModelContainer.shared, defaults: UserDefaults = .standard,
         claudeRoot: URL = ClaudeCodeLog.defaultRoot) {
        let prefs = Preferences(defaults: defaults)
        self.prefs = prefs
        self.engine = FocusEngine(
            config: { prefs.timerConfig },
            settings: {
                EngineSettings(
                    snoozeSeconds: TimeInterval(max(1, prefs.snoozeMinutes) * 60),
                    snoozeLimit: max(0, prefs.snoozeLimit),
                    warningSeconds: TimeInterval(max(0, prefs.preBreakWarningSeconds))
                )
            }
        )
        self.stats = StatsStore(context: container.mainContext)
        self.claude = ClaudeCodeMonitor(root: claudeRoot)
        self.tracker = ActivityTracker(prefs: prefs, modelContext: container.mainContext, claude: claude)
        self.smartPause = SmartPauseMonitor(prefs: prefs)
        stats.goalProvider = { prefs.dailyBreakGoal }
    }

    /// Demo mode keeps the tracker off unless `-EyezenDemoTracking YES` is passed.
    private static var isDemo: Bool {
        #if DEBUG
        return DemoMode.isOn && !UserDefaults.standard.bool(forKey: "EyezenDemoTracking")
        #else
        return false
        #endif
    }

    // MARK: Lifecycle

    func launch() {
        guard !launched else { return }
        launched = true

        engine.onEvent = { [weak self] event in self?.handle(event) }
        notifications.configure()
        notifications.onAction = { [weak self] action in
            switch action {
            case .snooze: self?.engine.snooze()
            case .breakNow: self?.engine.startBreak()
            }
        }
        smartPause.onChange = { [weak self] added, removed in self?.smartPauseChanged(added: added, removed: removed) }

        let ticker = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.engine.tick() }
        }
        ticker.tolerance = 0.15
        RunLoop.main.add(ticker, forMode: .common)
        self.ticker = ticker

        smartPause.start()
        if prefs.trackingEnabled, !Self.isDemo { tracker.start() }
        // The system is the source of truth: the user may have changed it in System Settings.
        prefs.launchAtLogin = LoginItem.isEnabled
        registerHotKeys()
        watchPreferences()
        #if DEBUG
        if DemoMode.isOn { DemoMode.seed(stats.context) }
        #endif
        engine.start()

        Task { await claude.refresh() }
        if !Self.isDemo { Task { await syncFocusFilter() } }
        #if DEBUG
        DemoMode.present(self)
        #endif
    }

    /// A Focus may have turned on or off while Eyezen wasn't running.
    private func syncFocusFilter() async {
        guard let filter = try? await EyezenFocusFilter.current else { return }
        applyFocusFilter(pauseBreaks: filter.pauseBreaks, mode: filter.rhythm?.mode)
    }

    func shutdown() {
        if engine.isFocusing {
            let t = Date()
            stats.recordFocus(start: engine.phaseStart ?? t, end: t, focused: engine.focusedSeconds,
                              mode: prefs.mode.rawValue)
        }
        for pause in openPauses.values { stats.endPause(pause, at: Date()) }
        tracker.flush()
        tracker.stop()
        smartPause.stop()
        overlay.hide(animated: false)
    }

    // MARK: Commands

    func togglePause() {
        if engine.pauseReasons.contains(.manual) {
            resume(.manual)
        } else if engine.isFocusing {
            engine.pause(.manual)
        } else if engine.phase == .idle {
            engine.start()
        }
    }

    func practice(_ exercise: Exercise) {
        let length = exercise.idealSeconds
        forcedPlan = BreakPlan(kind: .micro, duration: length,
                               steps: [BreakStep(exercise: exercise, start: 0, duration: length)])
        engine.startBreak(kind: .micro, duration: length)
    }

    func setMode(_ mode: FocusMode) {
        // Choosing a rhythm by hand wins over whatever a Focus filter set.
        prefs.modeBeforeFocusFilter = nil
        prefs.mode = mode
    }

    /// True while a Focus filter has paused breaks or changed the rhythm.
    var isFocusFilterActive: Bool {
        engine.pauseReasons.contains(.focusFilter) || prefs.modeBeforeFocusFilter != nil
    }

    /// Applies a macOS Focus filter. Called with `false` and `nil` when the Focus turns off.
    func applyFocusFilter(pauseBreaks: Bool, mode: FocusMode?) {
        if let mode {
            if prefs.modeBeforeFocusFilter == nil { prefs.modeBeforeFocusFilter = prefs.mode }
            if prefs.mode != mode { prefs.mode = mode }
        } else if let previous = prefs.modeBeforeFocusFilter {
            prefs.modeBeforeFocusFilter = nil
            if prefs.mode != previous { prefs.mode = previous }
        }

        if pauseBreaks {
            if !engine.pauseReasons.contains(.focusFilter) { engine.pause(.focusFilter) }
        } else if engine.pauseReasons.contains(.focusFilter) {
            resume(.focusFilter)
        }
    }

    func openDashboard() {
        openWindowAction?(id: WindowID.dashboard)
        NSApp.activate()
    }

    func openSettings() {
        openSettingsAction?()
        NSApp.activate()
    }

    func openOnboarding() {
        openWindowAction?(id: WindowID.onboarding)
        NSApp.activate()
    }

    /// First launch: offer to move into Applications, then onboarding.
    func presentFirstRun() {
        if InstallLocation.shouldOfferMove {
            openWindowAction?(id: WindowID.moveToApplications)
            NSApp.activate()
        } else if prefs.needsOnboarding {
            openOnboarding()
        }
    }

    func completeOnboarding() {
        prefs.onboardingVersion = Preferences.currentOnboardingVersion
    }

    // MARK: Engine events

    private func handle(_ event: EngineEvent) {
        let t = Date()
        switch event {
        case .focusStarted:
            notifications.clearPreBreak()

        case .focusEnded(let focused, let startedAt, let endedAt):
            closeOpenPauses(at: t)
            stats.recordFocus(start: startedAt, end: endedAt, focused: focused, mode: prefs.mode.rawValue)

        case .breakStarted(let kind, let duration):
            breakRotation += 1
            let plan = forcedPlan ?? BreakPlanner.plan(
                kind: kind, duration: duration, rotation: breakRotation,
                guided: prefs.guidedExercises, disabled: prefs.disabledExercises
            )
            forcedPlan = nil
            breakPlan = plan
            notifications.clearPreBreak()
            SoundPlayer.play(prefs.breakStartSound, volume: prefs.soundVolume)
            if prefs.pauseMediaDuringBreaks { media.pauseIfPlaying() }
            overlay.show()

        case .breakEnded(let kind, let outcome, let rested, let startedAt):
            stats.recordBreak(kind: kind, outcome: outcome, start: startedAt, end: t, rested: rested,
                              exerciseIDs: breakPlan?.steps.map(\.exercise.id) ?? [], mode: prefs.mode.rawValue)
            overlay.hide()
            if outcome == .completed { SoundPlayer.play(prefs.breakEndSound, volume: prefs.soundVolume) }
            media.resumeIfPaused()
            breakPlan = nil

        case .naturalBreak(let awayFor):
            stats.recordNaturalBreak(at: t, awayFor: awayFor)

        case .preBreakWarning(let secondsLeft):
            notifications.postPreBreak(
                secondsLeft: secondsLeft,
                breakTitle: engine.upcomingBreak.title,
                snoozeMinutes: prefs.snoozeMinutes,
                canSnooze: engine.snoozesLeft > 0
            )

        case .paused(let reason):
            if openPauses[reason] == nil { openPauses[reason] = stats.beginPause(reason: reason, at: t) }

        case .resumed:
            break

        case .stopped:
            closeOpenPauses(at: t)
            overlay.hide()
            breakPlan = nil
        }
    }

    private func resume(_ reason: PauseReason) {
        if let pause = openPauses.removeValue(forKey: reason) { stats.endPause(pause, at: Date()) }
        engine.resume(reason)
    }

    private func closeOpenPauses(at date: Date) {
        for pause in openPauses.values { stats.endPause(pause, at: date) }
        openPauses.removeAll()
    }

    private func smartPauseChanged(added: Set<PauseReason>, removed: Set<PauseReason>) {
        for reason in added {
            engine.pause(reason, since: reason == .idle ? smartPause.idleSince : nil)
        }
        for reason in removed {
            resume(reason)
        }
    }

    // MARK: Preferences

    private func watchPreferences() {
        let prefs = self.prefs

        watchers.append(Task { [weak self] in
            var lastMode = prefs.mode
            var lastConfig = prefs.timerConfig
            for await (mode, config) in Observations({ @MainActor in (prefs.mode, prefs.timerConfig) }) {
                guard let self else { return }
                if mode != lastMode {
                    self.engine.reconfigure(restart: true)
                } else if config != lastConfig {
                    self.engine.reconfigure()
                }
                lastMode = mode
                lastConfig = config
            }
        })

        watchers.append(Task { [weak self] in
            for await enabled in Observations({ @MainActor in prefs.globalShortcutsEnabled }) {
                guard self != nil else { return }
                enabled ? self?.registerHotKeys() : HotKeyCenter.shared.unregisterAll()
            }
        })

        watchers.append(Task {
            for await enabled in Observations({ @MainActor in prefs.launchAtLogin }) {
                LoginItem.set(enabled)
            }
        })

        watchers.append(Task { [weak self] in
            for await enabled in Observations({ @MainActor in prefs.trackingEnabled }) {
                guard let self, !Self.isDemo else { return }
                enabled ? self.tracker.start() : self.tracker.stop()
            }
        })

        // Smart Pause settings take effect immediately.
        watchers.append(Task { [weak self] in
            let changes = Observations({ @MainActor in
                [prefs.pauseForCalls, prefs.pauseWhenIdle, prefs.pauseWhenLocked, prefs.pauseForFullscreen,
                 prefs.pauseForGames, prefs.skipWeekends, prefs.workingHoursEnabled]
                    .map { $0 ? "1" : "0" }.joined()
                    + "\(prefs.idleMinutes)-\(prefs.workStartHour)-\(prefs.workEndHour)-\(prefs.focusAppBundleIDs)"
            })
            for await _ in changes { self?.smartPause.evaluate() }
        })
    }

    // MARK: Hotkeys

    static let hotKeyDescriptions: [(keys: String, title: String)] = [
        ("\(HotKey.modifierSymbols)P", "Pause or resume"),
        ("\(HotKey.modifierSymbols)B", "Take a break now"),
        ("\(HotKey.modifierSymbols)N", "Snooze the next break"),
        ("\(HotKey.modifierSymbols)D", "Open the dashboard"),
    ]

    private func registerHotKeys() {
        guard prefs.globalShortcutsEnabled else { return }
        HotKeyCenter.shared.register([
            HotKey(id: 1, keyCode: kVK_ANSI_P_, title: "Pause or resume") { [weak self] in self?.togglePause() },
            HotKey(id: 2, keyCode: kVK_ANSI_B_, title: "Take a break now") { [weak self] in self?.engine.startBreak() },
            HotKey(id: 3, keyCode: kVK_ANSI_N_, title: "Snooze") { [weak self] in self?.engine.snooze() },
            HotKey(id: 4, keyCode: kVK_ANSI_D_, title: "Open dashboard") { [weak self] in self?.openDashboard() },
        ])
    }
}

// Carbon virtual key codes (Events.h).
private let kVK_ANSI_P_ = 0x23
private let kVK_ANSI_B_ = 0x0B
private let kVK_ANSI_N_ = 0x2D
private let kVK_ANSI_D_ = 0x02

enum WindowID {
    static let dashboard = "dashboard"
    static let onboarding = "onboarding"
    static let moveToApplications = "move-to-applications"
}
