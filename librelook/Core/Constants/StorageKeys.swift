import Foundation

/// Centralized constants for UserDefaults keys used throughout the app.
/// Use these constants instead of hardcoded strings to prevent typos and improve maintainability.
enum StorageKeys {
    
    // MARK: - Onboarding
    static let hasCompletedOnboarding = "hasCompletedOnboarding"
    
    // MARK: - General Settings
    static let launchAtLogin = "launchAtLogin"
    static let showTimeInMenuBar = "showTimeInMenuBar"
    
    // MARK: - Timer Settings
    static let workDurationMinutes = "workDurationMinutes"
    static let breakDurationSeconds = "breakDurationSeconds"
    
    // MARK: - Break Behavior
    static let autoPauseMediaDuringBreak = "autoPauseMediaDuringBreak"
    
    // MARK: - Notification Settings
    static let preBreakWarningSeconds = "preBreakWarningSeconds"
    static let notificationStyle = "notificationStyle"
    static let notificationSound = "notificationSound"
    
    // MARK: - Smart Pause Settings
    static let smartPauseMeetings = "smartPauseMeetings"
    static let smartPauseVideo = "smartPauseVideo"
    static let smartPauseCalendar = "smartPauseCalendar"
    static let smartPauseFocus = "smartPauseFocus"
    static let smartPauseGaming = "smartPauseGaming"
    static let smartPauseScreenShare = "smartPauseScreenShare"
    static let smartPauseCooldown = "smartPauseCooldown"
    static let smartPauseAway = "smartPauseAway"
    
    // MARK: - Appearance Settings
    static let breakBackgroundType = "breakBackgroundType"
    static let breakBackgroundColor = "breakBackgroundColor"
    static let breakBackgroundOpacity = "breakBackgroundOpacity"
    static let breakBackgroundImagePath = "breakBackgroundImagePath"
    static let userPhotoPaths = "userPhotoPaths"
    
    // MARK: - Advanced Settings
    static let autoStartTimer = "autoStartTimer"
    static let weekendModeEnabled = "weekendModeEnabled"
    static let dailyBreakGoal = "dailyBreakGoal"
    static let strictModeEnabled = "strictModeEnabled"
    static let longBreakEnabled = "longBreakEnabled"
    static let longBreakInterval = "longBreakInterval"
    static let longBreakDurationSeconds = "longBreakDurationSeconds"
    static let breakStartSoundEnabled = "breakStartSoundEnabled"
    static let breakEndSoundEnabled = "breakEndSoundEnabled"
    static let breakStartSound = "breakStartSound"
    static let breakEndSound = "breakEndSound"
    static let soundVolume = "soundVolume"
    static let reduceMotion = "reduceMotion"
    static let customBreakMessage = "customBreakMessage"
    static let snoozeLimitPerCycle = "snoozeLimitPerCycle"
    static let snoozeDurationSeconds = "snoozeDurationSeconds"

    // MARK: - Statistics
    static let dailyStats = "dailyStats"
    static let sessionHistory = "sessionHistory"
}
