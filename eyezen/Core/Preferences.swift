import Foundation
import Observation

/// User settings, observable by SwiftUI and readable by the engines.
/// Every property persists to `UserDefaults` on write.
@Observable
final class Preferences {
    @ObservationIgnored private let defaults: UserDefaults

    // MARK: General

    var onboardingVersion: Int { didSet { set(onboardingVersion, .onboardingVersion) } }
    var launchAtLogin: Bool { didSet { set(launchAtLogin, .launchAtLogin) } }
    /// The time left beside the mark in the menu bar. Off, the mark itself still shows it.
    var menuBarShowsTime: Bool { didSet { set(menuBarShowsTime, .showTimeInMenuBar) } }
    var globalShortcutsEnabled: Bool { didSet { set(globalShortcutsEnabled, .globalShortcutsEnabled) } }
    var dailyBreakGoal: Int { didSet { set(dailyBreakGoal, .dailyBreakGoal) } }

    // MARK: Timer

    var mode: FocusMode { didSet { set(mode.rawValue, .mode) } }
    /// The rhythm to go back to when a Focus filter that changed it turns off.
    var modeBeforeFocusFilter: FocusMode? { didSet { set(modeBeforeFocusFilter?.rawValue ?? "", .modeBeforeFocusFilter) } }
    var customFocusMinutes: Double { didSet { set(customFocusMinutes, .customFocusMinutes) } }
    var customBreakSeconds: Double { didSet { set(customBreakSeconds, .customBreakSeconds) } }
    var customLongBreaksEnabled: Bool { didSet { set(customLongBreaksEnabled, .customLongBreaksEnabled) } }
    var customLongBreakMinutes: Double { didSet { set(customLongBreakMinutes, .customLongBreakMinutes) } }
    var customLongBreakEvery: Int { didSet { set(customLongBreakEvery, .customLongBreakEvery) } }
    var snoozeMinutes: Int { didSet { set(snoozeMinutes, .snoozeMinutes) } }
    var snoozeLimit: Int { didSet { set(snoozeLimit, .snoozeLimit) } }
    var preBreakWarningSeconds: Int { didSet { set(preBreakWarningSeconds, .preBreakWarningSeconds) } }
    var headsUpLook: HeadsUpLook { didSet { set(headsUpLook.rawValue, .headsUpLook) } }

    // MARK: Breaks

    var guidedExercises: Bool { didSet { set(guidedExercises, .guidedExercises) } }
    var disabledExercises: Set<String> { didSet { set(Array(disabledExercises).sorted(), .disabledExercises) } }
    var strictMode: Bool { didSet { set(strictMode, .strictMode) } }
    var breakOnAllDisplays: Bool { didSet { set(breakOnAllDisplays, .breakOnAllDisplays) } }
    /// The themes that take turns, in the order they come round.
    var breakThemes: [BreakTheme] { didSet { set(breakThemes.map(\.rawValue), .breakThemes) } }
    var shuffleThemes: Bool { didSet { set(shuffleThemes, .shuffleThemes) } }
    /// Each scene's own sound, while its break lasts.
    var sceneSounds: Bool { didSet { set(sceneSounds, .sceneSounds) } }
    /// A soft, slow tone under them.
    var backgroundTone: Bool { didSet { set(backgroundTone, .backgroundTone) } }
    var breakImagePath: String { didSet { set(breakImagePath, .breakImagePath) } }
    var customBreakMessage: String { didSet { set(customBreakMessage, .customBreakMessage) } }
    var pauseMediaDuringBreaks: Bool { didSet { set(pauseMediaDuringBreaks, .pauseMediaDuringBreaks) } }
    var breakStartSound: String { didSet { set(breakStartSound, .breakStartSound) } }
    var breakEndSound: String { didSet { set(breakEndSound, .breakEndSound) } }
    var soundVolume: Double { didSet { set(soundVolume, .soundVolume) } }

    // MARK: Smart Pause

    var pauseForCalls: Bool { didSet { set(pauseForCalls, .pauseForCalls) } }
    var pauseWhenIdle: Bool { didSet { set(pauseWhenIdle, .pauseWhenIdle) } }
    var idleMinutes: Int { didSet { set(idleMinutes, .idleMinutes) } }
    var pauseWhenLocked: Bool { didSet { set(pauseWhenLocked, .pauseWhenLocked) } }
    var pauseForFullscreen: Bool { didSet { set(pauseForFullscreen, .pauseForFullscreen) } }
    var pauseForGames: Bool { didSet { set(pauseForGames, .pauseForGames) } }
    var focusAppBundleIDs: [String] { didSet { set(focusAppBundleIDs, .focusAppBundleIDs) } }
    var skipWeekends: Bool { didSet { set(skipWeekends, .skipWeekends) } }
    var workingHoursEnabled: Bool { didSet { set(workingHoursEnabled, .workingHoursEnabled) } }
    var workStartHour: Int { didSet { set(workStartHour, .workStartHour) } }
    var workEndHour: Int { didSet { set(workEndHour, .workEndHour) } }

    // MARK: Activity

    var trackingEnabled: Bool { didSet { set(trackingEnabled, .trackingEnabled) } }
    var trackBrowserTabs: Bool { didSet { set(trackBrowserTabs, .trackBrowserTabs) } }
    var trackWindowTitles: Bool { didSet { set(trackWindowTitles, .trackWindowTitles) } }
    var trackClaudeCode: Bool { didSet { set(trackClaudeCode, .trackClaudeCode) } }
    var storeFullURLs: Bool { didSet { set(storeFullURLs, .storeFullURLs) } }
    /// Each site's own icon in the Sites list, fetched once from the site itself.
    var showSiteIcons: Bool { didSet { set(showSiteIcons, .showSiteIcons) } }
    var excludedBundleIDs: [String] { didSet { set(excludedBundleIDs, .excludedBundleIDs) } }
    /// What closes the Focus ring each day, in minutes.
    var focusGoalMinutes: Int { didSet { set(focusGoalMinutes, .focusGoalMinutes) } }
    /// What closes the Eyes ring each day: guided eye exercises finished.
    var eyesGoal: Int { didSet { set(eyesGoal, .eyesGoal) } }
    /// Your own categories (bundle ID or domain → category), which come before the catalog.
    var appCategories: [String: String] { didSet { set(appCategories, .appCategories) } }
    var siteCategories: [String: String] { didSet { set(siteCategories, .siteCategories) } }
    var retentionDays: Int { didSet { set(retentionDays, .retentionDays) } }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        func value<T>(_ key: Key, _ fallback: T) -> T { defaults.object(forKey: key.rawValue) as? T ?? fallback }

        onboardingVersion = value(.onboardingVersion, 0)
        launchAtLogin = value(.launchAtLogin, false)
        menuBarShowsTime = value(.showTimeInMenuBar, true)
        globalShortcutsEnabled = value(.globalShortcutsEnabled, true)
        dailyBreakGoal = value(.dailyBreakGoal, 12)

        mode = FocusMode(rawValue: value(.mode, "")) ?? .eyeCare
        modeBeforeFocusFilter = FocusMode(rawValue: value(.modeBeforeFocusFilter, ""))
        customFocusMinutes = value(.customFocusMinutes, 30)
        customBreakSeconds = value(.customBreakSeconds, 60)
        customLongBreaksEnabled = value(.customLongBreaksEnabled, true)
        customLongBreakMinutes = value(.customLongBreakMinutes, 10)
        customLongBreakEvery = value(.customLongBreakEvery, 3)
        snoozeMinutes = value(.snoozeMinutes, 5)
        snoozeLimit = value(.snoozeLimit, 2)
        preBreakWarningSeconds = value(.preBreakWarningSeconds, 60)
        headsUpLook = HeadsUpLook(rawValue: value(.headsUpLook, "")) ?? .cream

        guidedExercises = value(.guidedExercises, true)
        disabledExercises = Set(value(.disabledExercises, [String]()))
        strictMode = value(.strictMode, false)
        breakOnAllDisplays = value(.breakOnAllDisplays, true)
        let themes = value(.breakThemes, [String]()).compactMap(BreakTheme.init(rawValue:))
        breakThemes = !themes.isEmpty ? themes : BreakTheme.carriedOver(from: value(.breakBackdrop, "")) ?? BreakTheme.scenes
        shuffleThemes = value(.shuffleThemes, true)
        sceneSounds = value(.sceneSounds, true)
        backgroundTone = value(.backgroundTone, true)
        breakImagePath = value(.breakImagePath, "")
        customBreakMessage = value(.customBreakMessage, "")
        pauseMediaDuringBreaks = value(.pauseMediaDuringBreaks, false)
        breakStartSound = value(.breakStartSound, Self.defaultBreakStartSound)
        breakEndSound = value(.breakEndSound, Self.defaultBreakEndSound)
        soundVolume = value(.soundVolume, 0.5)

        pauseForCalls = value(.pauseForCalls, true)
        pauseWhenIdle = value(.pauseWhenIdle, true)
        idleMinutes = value(.idleMinutes, 3)
        pauseWhenLocked = value(.pauseWhenLocked, true)
        pauseForFullscreen = value(.pauseForFullscreen, false)
        pauseForGames = value(.pauseForGames, true)
        focusAppBundleIDs = value(.focusAppBundleIDs, [String]())
        skipWeekends = value(.skipWeekends, false)
        workingHoursEnabled = value(.workingHoursEnabled, false)
        workStartHour = value(.workStartHour, 9)
        workEndHour = value(.workEndHour, 18)

        trackingEnabled = value(.trackingEnabled, true)
        trackBrowserTabs = value(.trackBrowserTabs, true)
        trackWindowTitles = value(.trackWindowTitles, true)
        trackClaudeCode = value(.trackClaudeCode, true)
        storeFullURLs = value(.storeFullURLs, false)
        showSiteIcons = value(.showSiteIcons, true)
        excludedBundleIDs = value(.excludedBundleIDs, [String]())
        focusGoalMinutes = value(.focusGoalMinutes, 240)
        eyesGoal = value(.eyesGoal, 6)
        appCategories = value(.appCategories, [String: String]())
        siteCategories = value(.siteCategories, [String: String]())
        retentionDays = value(.retentionDays, 90)
    }

    // MARK: Derived

    /// Raised when the welcome has enough new in it to show again after an update.
    static let currentOnboardingVersion = 3

    var needsOnboarding: Bool { onboardingVersion < Self.currentOnboardingVersion }

    // MARK: Pro

    /// False once the free week is over without a license. Set by `LicenseManager`, never saved:
    /// Pro settings keep their values and come back as they were once Pro is unlocked.
    var proUnlocked = true

    /// The rhythm in use. Custom needs Pro; without it, Eye Care stands in.
    var activeMode: FocusMode { mode == .custom && !proUnlocked ? .eyeCare : mode }
    var strictModeActive: Bool { strictMode && proUnlocked }
    /// Still water comes with Eyezen; the other scenes, and choosing between them, come with Pro.
    var activeThemes: [BreakTheme] {
        guard proUnlocked else { return [.free] }
        let usable = breakThemes.filter { $0 != .photo || !breakImagePath.isEmpty }
        return usable.isEmpty ? BreakTheme.scenes : usable
    }
    var activeBreakMessage: String { proUnlocked ? customBreakMessage : "" }
    var activeBreakStartSound: String { proUnlocked ? breakStartSound : Self.defaultBreakStartSound }
    var activeBreakEndSound: String { proUnlocked ? breakEndSound : Self.defaultBreakEndSound }
    var skipWeekendsActive: Bool { skipWeekends && proUnlocked }
    var workingHoursActive: Bool { workingHoursEnabled && proUnlocked }

    /// Whether anything can hold the timer by itself.
    var smartPauseOn: Bool {
        pauseForCalls || pauseWhenIdle || pauseWhenLocked || pauseForFullscreen || pauseForGames
            || !focusAppBundleIDs.isEmpty || skipWeekendsActive || workingHoursActive
    }

    static let defaultBreakStartSound = SoundPlayer.bell
    static let defaultBreakEndSound = SoundPlayer.bell

    var timerConfig: TimerConfig {
        let mode = activeMode
        if let preset = TimerConfig.preset(mode) { return preset }
        return TimerConfig(
            focus: max(1, customFocusMinutes) * 60,
            shortBreak: max(Exercise.shortest, customBreakSeconds),
            longBreak: customLongBreaksEnabled ? max(1, customLongBreakMinutes) * 60 : nil,
            longBreakEvery: max(2, customLongBreakEvery)
        )
    }

    /// Restores everything except onboarding and Focus filter state.
    func resetToDefaults() {
        let onboarding = onboardingVersion
        for key in Key.allCases where key != .onboardingVersion && key != .modeBeforeFocusFilter {
            defaults.removeObject(forKey: key.rawValue)
        }
        let fresh = Preferences(defaults: defaults)
        fresh.onboardingVersion = onboarding
        copy(from: fresh)
    }

    private func copy(from other: Preferences) {
        launchAtLogin = other.launchAtLogin
        menuBarShowsTime = other.menuBarShowsTime
        globalShortcutsEnabled = other.globalShortcutsEnabled
        dailyBreakGoal = other.dailyBreakGoal
        mode = other.mode
        customFocusMinutes = other.customFocusMinutes
        customBreakSeconds = other.customBreakSeconds
        customLongBreaksEnabled = other.customLongBreaksEnabled
        customLongBreakMinutes = other.customLongBreakMinutes
        customLongBreakEvery = other.customLongBreakEvery
        snoozeMinutes = other.snoozeMinutes
        snoozeLimit = other.snoozeLimit
        preBreakWarningSeconds = other.preBreakWarningSeconds
        headsUpLook = other.headsUpLook
        guidedExercises = other.guidedExercises
        disabledExercises = other.disabledExercises
        strictMode = other.strictMode
        breakOnAllDisplays = other.breakOnAllDisplays
        breakThemes = other.breakThemes
        shuffleThemes = other.shuffleThemes
        sceneSounds = other.sceneSounds
        backgroundTone = other.backgroundTone
        breakImagePath = other.breakImagePath
        customBreakMessage = other.customBreakMessage
        pauseMediaDuringBreaks = other.pauseMediaDuringBreaks
        breakStartSound = other.breakStartSound
        breakEndSound = other.breakEndSound
        soundVolume = other.soundVolume
        pauseForCalls = other.pauseForCalls
        pauseWhenIdle = other.pauseWhenIdle
        idleMinutes = other.idleMinutes
        pauseWhenLocked = other.pauseWhenLocked
        pauseForFullscreen = other.pauseForFullscreen
        pauseForGames = other.pauseForGames
        focusAppBundleIDs = other.focusAppBundleIDs
        skipWeekends = other.skipWeekends
        workingHoursEnabled = other.workingHoursEnabled
        workStartHour = other.workStartHour
        workEndHour = other.workEndHour
        trackingEnabled = other.trackingEnabled
        trackBrowserTabs = other.trackBrowserTabs
        trackWindowTitles = other.trackWindowTitles
        trackClaudeCode = other.trackClaudeCode
        storeFullURLs = other.storeFullURLs
        showSiteIcons = other.showSiteIcons
        excludedBundleIDs = other.excludedBundleIDs
        focusGoalMinutes = other.focusGoalMinutes
        eyesGoal = other.eyesGoal
        appCategories = other.appCategories
        siteCategories = other.siteCategories
        retentionDays = other.retentionDays
    }

    private func set(_ value: some Any, _ key: Key) {
        defaults.set(value, forKey: key.rawValue)
    }

    enum Key: String, CaseIterable {
        case onboardingVersion, launchAtLogin, showTimeInMenuBar, globalShortcutsEnabled, dailyBreakGoal
        case mode = "focusMode"
        case customFocusMinutes, customBreakSeconds, customLongBreaksEnabled, customLongBreakMinutes, customLongBreakEvery
        case snoozeMinutes, snoozeLimit = "snoozeLimitPerCycle", preBreakWarningSeconds, headsUpLook
        case guidedExercises, disabledExercises, strictMode = "strictModeEnabled", breakOnAllDisplays
        /// `breakBackdrop` is only read, for what was picked before themes took turns.
        case breakThemes, shuffleThemes, sceneSounds, backgroundTone, breakBackdrop, breakImagePath, customBreakMessage, pauseMediaDuringBreaks
        case breakStartSound, breakEndSound, soundVolume
        case pauseForCalls, pauseWhenIdle, idleMinutes, pauseWhenLocked, pauseForFullscreen, pauseForGames
        case focusAppBundleIDs, modeBeforeFocusFilter
        case skipWeekends, workingHoursEnabled, workStartHour, workEndHour
        case trackingEnabled, trackBrowserTabs, trackWindowTitles, trackClaudeCode, storeFullURLs, showSiteIcons
        case excludedBundleIDs, appCategories, siteCategories, retentionDays
        case focusGoalMinutes, eyesGoal
    }

    var categoryOverrides: CategoryOverrides {
        CategoryOverrides(apps: appCategories.compactMapValues(ActivityCategory.init(rawValue:)),
                          sites: siteCategories.compactMapValues(ActivityCategory.init(rawValue:)))
    }
}
