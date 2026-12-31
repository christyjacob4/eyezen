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
    let license: LicenseManager
    /// The day's three rings and the awards.
    let rings: RingsModel
    /// Each finished day's print, kept as a collection.
    let prints: DayPrintStore

    @ObservationIgnored let notifications = NotificationService()
    @ObservationIgnored let media = MediaController()
    @ObservationIgnored private let sceneSound = SceneSound()
    @ObservationIgnored private let headsUp = HeadsUpController()
    /// The next break's theme, picked early when the heads-up needs its colours.
    @ObservationIgnored private var upcomingTheme: BreakTheme?
    @ObservationIgnored private(set) lazy var overlay = BreakOverlayController(model: self)
    @ObservationIgnored var openWindowAction: OpenWindowAction?
    #if DEBUG
    /// Demo renders draw the break screen offscreen instead of covering the displays.
    @ObservationIgnored var suppressesBreakOverlay = false
    #endif

    /// What the dashboard window shows: one of its pages or a settings pane. Kept here so
    /// the menu bar, shortcuts and ⌘, can open the window at the right place.
    var dashboardRoute: DashboardRoute = .page(.today) {
        didSet { if case .page(let page) = dashboardRoute { lastDashboardPage = page } }
    }
    /// The page to go back to when leaving Settings.
    private(set) var lastDashboardPage: DashboardView.Page = .today

    /// The routine for the break in progress.
    private(set) var breakPlan: BreakPlan?
    /// What this break looks like. A different one each time.
    private(set) var breakTheme: BreakTheme = .pond

    @ObservationIgnored private var forcedPlan: BreakPlan?
    @ObservationIgnored private var forcedTheme: BreakTheme?
    @ObservationIgnored private var themes = ThemeRotation()
    @ObservationIgnored private var breakRotation = Int.random(in: 0..<8)
    @ObservationIgnored private var ticker: Timer?
    @ObservationIgnored private var openPauses: [PauseReason: Pause] = [:]
    @ObservationIgnored private var watchers: [AnyObject] = []
    @ObservationIgnored private var launched = false
    @ObservationIgnored var isQuitting = false

    init(container: ModelContainer = SharedModelContainer.shared, defaults: UserDefaults = .standard,
         claudeRoot: URL = ClaudeCodeLog.defaultRoot) {
        let prefs = Preferences(defaults: defaults)
        self.prefs = prefs
        let engine = FocusEngine(
            config: { prefs.timerConfig },
            settings: {
                EngineSettings(
                    snoozeSeconds: TimeInterval(max(1, prefs.snoozeMinutes) * 60),
                    snoozeLimit: max(0, prefs.snoozeLimit),
                    warningSeconds: TimeInterval(max(0, prefs.preBreakWarningSeconds))
                )
            }
        )
        self.engine = engine
        let stats = StatsStore(context: container.mainContext)
        self.stats = stats
        self.claude = ClaudeCodeMonitor(root: claudeRoot)
        self.tracker = ActivityTracker(prefs: prefs, modelContext: container.mainContext, claude: claude)
        self.smartPause = SmartPauseMonitor(prefs: prefs)
        self.license = LicenseManager(prefs: prefs, defaults: defaults)
        self.rings = RingsModel(stats: stats, prefs: prefs, defaults: defaults,
                                liveFocus: { engine.isFocusing ? engine.focusedSeconds : 0 })
        self.prints = DayPrintStore(context: container.mainContext)
        stats.goalProvider = { prefs.dailyBreakGoal }
        #if DEBUG
        if DemoMode.isOn { license.forcedAccess = DemoMode.proAccess }
        #endif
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
        smartPause.onChange = { [weak self] added, removed in self?.smartPauseChanged(added: added, removed: removed) }

        let ticker = Timer(timeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.engine.tick()
                self?.rings.tick()
            }
        }
        ticker.tolerance = 0.15
        RunLoop.main.add(ticker, forMode: .common)
        self.ticker = ticker

        smartPause.start()
        if !Self.isDemo { license.start() }
        if prefs.trackingEnabled, !Self.isDemo { tracker.start() }
        // The system is the source of truth: the user may have changed it in System Settings.
        prefs.launchAtLogin = LoginItem.isEnabled
        registerHotKeys()
        watchPreferences()
        #if DEBUG
        if DemoMode.isOn, DemoMode.storePath == nil { DemoMode.seed(stats.context) }
        #endif
        rings.onAwardEarned = { [weak self] award in self?.notifications.postAward(award) }
        rings.reload()
        engine.start()

        Task { await claude.refresh() }
        if !Self.isDemo { Task { await syncFocusFilter() } }
        // Save each finished day's print, now and every hour after, so a day stays collected
        // once its activity is purged.
        Task {
            while !Task.isCancelled {
                await collectDayPrints()
                try? await Task.sleep(for: .seconds(3600))
            }
        }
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
                              mode: prefs.activeMode.rawValue)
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

    /// A short break with this theme, to see and hear it.
    func preview(_ theme: BreakTheme) {
        forcedTheme = theme
        practice(ExerciseLibrary.farFocus)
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
        // Focus filters are part of Pro; turning one off always goes through, to tidy up.
        let turningOn = pauseBreaks || mode != nil
        guard prefs.proUnlocked || !turningOn else { return }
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

    /// Opens the dashboard at `page`, or where it was last (leaving Settings if it was there).
    func openDashboard(_ page: DashboardView.Page? = nil) {
        if let page {
            dashboardRoute = .page(page)
        } else if case .settings = dashboardRoute {
            dashboardRoute = .page(lastDashboardPage)
        }
        showDashboard()
    }

    /// Brings the dashboard window forward as it was left, page or settings.
    func showDashboard() {
        openWindowAction?(id: WindowID.dashboard)
        NSApp.activate()
    }

    /// Opens Settings, which live in the dashboard window, at `pane` or the one shown last.
    func openSettings(_ pane: SettingsPane? = nil) {
        if let pane {
            dashboardRoute = .settings(pane)
        } else if case .page = dashboardRoute {
            dashboardRoute = .settings(.general)
        }
        openWindowAction?(id: WindowID.dashboard)
        NSApp.activate()
    }

    /// Back from Settings to the dashboard page that was open before.
    func closeSettings() {
        dashboardRoute = .page(lastDashboardPage)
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

    /// The first time, the timer starts over, so nobody's first break comes straight after the welcome.
    func completeOnboarding() {
        guard prefs.needsOnboarding else { return }
        if prefs.onboardingVersion == 0 { engine.reconfigure(restart: true) }
        prefs.onboardingVersion = Preferences.currentOnboardingVersion
    }

    // MARK: Engine events

    private func handle(_ event: EngineEvent) {
        let t = Date()
        switch event {
        case .focusStarted:
            headsUp.hide()

        case .focusEnded(let focused, let startedAt, let endedAt):
            closeOpenPauses(at: t)
            stats.recordFocus(start: startedAt, end: endedAt, focused: focused, mode: prefs.activeMode.rawValue)

        case .breakStarted(let kind, let duration):
            breakRotation += 1
            let plan = forcedPlan ?? plannedBreak(kind, duration: duration, rotation: breakRotation)
            forcedPlan = nil
            breakPlan = plan
            breakTheme = forcedTheme ?? nextTheme()
            if forcedTheme == nil { upcomingTheme = nil }
            forcedTheme = nil
            headsUp.hide()
            // A scene stays quiet when there's music on already.
            var quiet = !prefs.sceneSounds || (SystemActivity.isAudioPlaying() && !prefs.pauseMediaDuringBreaks)
            var volume = prefs.soundVolume
            #if DEBUG
            if suppressesBreakOverlay { (quiet, volume) = (true, 0) }
            #endif
            if volume > 0 { SoundPlayer.play(prefs.activeBreakStartSound, volume: volume) }
            if prefs.pauseMediaDuringBreaks { media.pauseIfPlaying() }
            if !quiet, let scene = BreakScene.scene(breakTheme) {
                // Scenes are far softer than the system's sounds, so they don't need turning down as much.
                sceneSound.start(scene, volume: prefs.soundVolume.squareRoot(), withTone: prefs.backgroundTone, began: engine.phaseStart ?? t)
            }
            #if DEBUG
            if !suppressesBreakOverlay { overlay.show() }
            #else
            overlay.show()
            #endif

        case .breakEnded(let kind, let outcome, let rested, let startedAt):
            stats.recordBreak(kind: kind, outcome: outcome, start: startedAt, end: t, rested: rested,
                              exerciseIDs: breakPlan?.steps.map(\.exercise.id) ?? [], mode: prefs.activeMode.rawValue)
            overlay.hide()
            sceneSound.stop()
            if outcome == .completed { SoundPlayer.play(prefs.activeBreakEndSound, volume: prefs.soundVolume) }
            media.resumeIfPaused()
            breakPlan = nil

        case .naturalBreak(let awayFor):
            stats.recordNaturalBreak(at: t, awayFor: awayFor)

        case .preBreakWarning(let secondsLeft):
            showHeadsUp(TimeInterval(secondsLeft))

        case .paused(let reason):
            headsUp.hide()
            if openPauses[reason] == nil { openPauses[reason] = stats.beginPause(reason: reason, at: t) }

        case .resumed:
            // Held in the last minute: the heads-up comes back for what's left of it.
            let left = engine.remaining
            if engine.isFocusing, !engine.isPaused, left > 5, left < TimeInterval(prefs.preBreakWarningSeconds) { showHeadsUp(left.rounded()) }

        case .stopped:
            closeOpenPauses(at: t)
            overlay.hide()
            headsUp.hide()
            sceneSound.stop()
            breakPlan = nil
        }
    }

    private func plannedBreak(_ kind: BreakKind, duration: TimeInterval, rotation: Int) -> BreakPlan {
        BreakPlanner.plan(kind: kind, duration: duration, rotation: rotation, guided: prefs.guidedExercises, disabled: prefs.disabledExercises)
    }

    /// The theme picked for the heads-up, unless it's been turned off since.
    private func nextTheme() -> BreakTheme {
        if let upcomingTheme, prefs.activeThemes.contains(upcomingTheme) { return upcomingTheme }
        var chance = SystemRandomNumberGenerator()
        return themes.next(from: prefs.activeThemes, shuffled: prefs.shuffleThemes, using: &chance)
    }

    private func showHeadsUp(_ seconds: TimeInterval) {
        #if DEBUG
        if suppressesBreakOverlay { return }
        #endif
        let kind = engine.upcomingBreak, theme = nextTheme()
        upcomingTheme = theme
        let plan = plannedBreak(kind, duration: engine.duration(of: kind), rotation: breakRotation + 1)
        headsUp.show(HeadsUp(
            breakTitle: kind == .long ? "Long break" : "Break",
            next: plan.steps.first?.exercise.title.lowercasedFirst ?? "look into the distance",
            deadline: .now.addingTimeInterval(seconds), length: seconds,
            snoozeMinutes: engine.snoozesLeft > 0 ? prefs.snoozeMinutes : nil,
            colors: prefs.headsUpLook.colors(for: theme),
            start: { [weak self] in self?.engine.startBreak() },
            snooze: { [weak self] in
                self?.headsUp.hide()
                self?.engine.snooze()
            }
        ))
    }

    /// Shows the heads-up as it looks now, from Settings. Its buttons only put it away.
    func previewHeadsUp() {
        let away: () -> Void = { [weak self] in self?.headsUp.hide() }
        headsUp.show(HeadsUp(breakTitle: "Break", next: ExerciseLibrary.farFocus.title.lowercasedFirst, deadline: .now.addingTimeInterval(8), length: 8,
                             snoozeMinutes: prefs.snoozeMinutes, colors: prefs.headsUpLook.colors(for: prefs.activeThemes.randomElement() ?? .free),
                             start: away, snooze: away))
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

    private struct Rhythm: Equatable {
        let mode: FocusMode
        let config: TimerConfig
    }

    private func watchPreferences() {
        let prefs = self.prefs

        watchers.append(PreferenceWatch({ Rhythm(mode: prefs.activeMode, config: prefs.timerConfig) }) { [weak self] old, new in
            self?.engine.reconfigure(restart: new.mode != old.mode)
        })

        watchers.append(PreferenceWatch({ prefs.globalShortcutsEnabled }) { [weak self] _, enabled in
            enabled ? self?.registerHotKeys() : HotKeyCenter.shared.unregisterAll()
        })

        watchers.append(PreferenceWatch({ prefs.launchAtLogin }) { _, enabled in
            LoginItem.set(enabled)
        })

        // The rings follow every break and focus session recorded, and the goals.
        let stats = self.stats
        watchers.append(PreferenceWatch({ [stats.revision, prefs.focusGoalMinutes, prefs.dailyBreakGoal, prefs.eyesGoal] }) { [weak self] _, _ in
            self?.rings.reload()
        })

        watchers.append(PreferenceWatch({ prefs.trackingEnabled }) { [weak self] _, enabled in
            guard let self, !Self.isDemo else { return }
            enabled ? self.tracker.start() : self.tracker.stop()
        })

        // Smart Pause settings take effect immediately.
        watchers.append(PreferenceWatch({
            [prefs.pauseForCalls, prefs.pauseWhenIdle, prefs.pauseWhenLocked, prefs.pauseForFullscreen,
             prefs.pauseForGames, prefs.skipWeekendsActive, prefs.workingHoursActive]
                .map { $0 ? "1" : "0" }.joined()
                + "\(prefs.idleMinutes)-\(prefs.workStartHour)-\(prefs.workEndHour)-\(prefs.focusAppBundleIDs)"
        }) { [weak self] _, _ in
            self?.smartPause.evaluate()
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
