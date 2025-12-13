import SwiftUI
import Combine
import UserNotifications

enum TimerState {
    case idle
    case working
    case onBreak
    case paused
}

class TimerManager: ObservableObject {
    @Published var state: TimerState = .idle
    @Published var timeRemaining: TimeInterval = 3 * 60
    @Published var totalDuration: TimeInterval = 3 * 60
    @Published var breakDuration: TimeInterval = 20
    @Published var workDuration: TimeInterval = 3 * 60

    private var timer: AnyCancellable?
    private var autoPauseManager: AutoPauseManager?
    private var cancellables = Set<AnyCancellable>()
    private var wasAutoPaused = false
    private var hasShownPreBreakNotification = false

    var statisticsManager = StatisticsManager()
    private var workSessionStartTime: Date?

    init() {
        // Load persisted settings from UserDefaults
        loadPersistedSettings()
        
        requestNotificationPermissions()
        setupAutoPause()
        startWorkSession()
    }
    
    private func loadPersistedSettings() {
        // Read from UserDefaults (same keys used by @AppStorage in SettingsView)
        let defaults = UserDefaults.standard
        
        // Work duration stored in minutes, default to 3 if not set
        let savedWorkMinutes = defaults.double(forKey: StorageKeys.workDurationMinutes)
        if savedWorkMinutes > 0 {
            workDuration = savedWorkMinutes * 60
        } else {
            // Set default and persist it
            workDuration = 3 * 60
            defaults.set(3.0, forKey: StorageKeys.workDurationMinutes)
        }
        
        // Break duration stored in seconds, default to 20 if not set
        let savedBreakSeconds = defaults.double(forKey: StorageKeys.breakDurationSeconds)
        if savedBreakSeconds > 0 {
            breakDuration = savedBreakSeconds
        } else {
            // Set default and persist it
            breakDuration = 20
            defaults.set(20.0, forKey: StorageKeys.breakDurationSeconds)
        }
        
        // Update the time remaining and total duration to match
        timeRemaining = workDuration
        totalDuration = workDuration
        
        // Initialize pre-break warning if not set
        if defaults.object(forKey: StorageKeys.preBreakWarningSeconds) == nil {
            defaults.set(60, forKey: StorageKeys.preBreakWarningSeconds)
        }
        
        print("Loaded settings - Work: \(workDuration/60) min, Break: \(breakDuration) sec")
    }

    private func requestNotificationPermissions() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if granted {
                print("Notification permission granted")
            } else if let error = error {
                print("Notification permission error: \(error.localizedDescription)")
            }
        }
    }

    private func setupAutoPause() {
        autoPauseManager = AutoPauseManager()

        // Observe auto-pause state changes
        // Use dropFirst() to skip the initial value emission
        autoPauseManager?.$shouldPause
            .dropFirst()
            .debounce(for: .seconds(1), scheduler: DispatchQueue.main) // Debounce to avoid flickering
            .sink { [weak self] shouldPause in
                self?.handleAutoPauseChange(shouldPause)
            }
            .store(in: &cancellables)
    }

    private func handleAutoPauseChange(_ shouldPause: Bool) {
        if shouldPause && !wasAutoPaused && (state == .working || state == .onBreak) {
            // Auto-pause the timer
            wasAutoPaused = true
            pauseTimer()
        } else if !shouldPause && wasAutoPaused {
            // Resume from auto-pause
            wasAutoPaused = false
            resumeTimer()
        }
    }
    
    func startWorkSession() {
        state = .working
        totalDuration = workDuration
        timeRemaining = workDuration
        hasShownPreBreakNotification = false
        workSessionStartTime = Date()
        startTimer()
    }

    func startBreak() {
        // Record work time
        if let startTime = workSessionStartTime {
            let workDuration = Date().timeIntervalSince(startTime)
            statisticsManager.recordWorkTime(duration: workDuration)
        }

        state = .onBreak
        totalDuration = breakDuration
        timeRemaining = breakDuration
        startTimer()
    }
    
    func pauseTimer() {
        state = .paused
        timer?.cancel()
    }
    
    func resumeTimer() {
        if timeRemaining > 0 {
            state = (totalDuration == breakDuration) ? .onBreak : .working
            startTimer()
        }
    }
    
    func skipBreak() {
        statisticsManager.recordBreakSkipped()
        startWorkSession()
    }
    
    func delayBreak(by seconds: TimeInterval) {
        timeRemaining += seconds
        if state != .working {
            state = .working
            startTimer()
        }
    }
    
    private func startTimer() {
        timer?.cancel()
        timer = Timer.publish(every: 1, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.tick()
            }
    }
    
    private func tick() {
        guard timeRemaining > 0 else {
            timer?.cancel()
            handleTimerComplete()
            return
        }
        timeRemaining -= 1

        // Check for pre-break notification
        if state == .working && !hasShownPreBreakNotification {
            let preBreakWarningSeconds = UserDefaults.standard.integer(forKey: StorageKeys.preBreakWarningSeconds)
            if preBreakWarningSeconds > 0 && timeRemaining <= TimeInterval(preBreakWarningSeconds) {
                sendPreBreakNotification()
                hasShownPreBreakNotification = true
            }
        }
    }

    private func sendPreBreakNotification() {
        // Check notification style setting
        let style = UserDefaults.standard.string(forKey: StorageKeys.notificationStyle) ?? "banner"
        guard style != "none" else { return }

        let content = UNMutableNotificationContent()
        content.title = "Break Starting Soon"
        
        // Format the remaining time for the message
        let seconds = Int(timeRemaining)
        if seconds >= 60 {
            let minutes = seconds / 60
            content.body = "Your break will start in \(minutes) minute\(minutes > 1 ? "s" : "")."
        } else {
            content.body = "Your break will start in \(seconds) seconds."
        }

        // Use custom sound from settings
        let soundName = UserDefaults.standard.string(forKey: StorageKeys.notificationSound) ?? "Ping"
        content.sound = UNNotificationSound(named: UNNotificationSoundName("\(soundName).aiff"))
        
        // Create functionality for the notification
        // We use an instant trigger since we're firing it when the timer condition is met
        let request = UNNotificationRequest(identifier: "pre_break_warning", content: content, trigger: nil)
        
        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("Error sending notification: \(error.localizedDescription)")
            }
        }
    }
    
    private func handleTimerComplete() {
        if state == .working {
            startBreak()
        } else if state == .onBreak {
            statisticsManager.recordBreakCompleted(duration: breakDuration)
            startWorkSession()
        }
    }
    
    func updateSettings(workMinutes: Double, breakSeconds: Double) {
        let newWorkDuration = workMinutes * 60
        let newBreakDuration = breakSeconds
        
        let workChanged = abs(workDuration - newWorkDuration) > 1
        let breakChanged = abs(breakDuration - newBreakDuration) > 1
        
        workDuration = newWorkDuration
        breakDuration = newBreakDuration
        
        // Immediately reflect changes if active
        if workChanged && state == .working {
            startWorkSession()
        } else if breakChanged && state == .onBreak {
            startBreak()
        } else if state == .idle {
            timeRemaining = workDuration
            totalDuration = workDuration
        }
    }
    
    var progress: Double {
        guard totalDuration > 0 else { return 0 }
        return 1 - (timeRemaining / totalDuration)
    }
    
    var formattedTime: String {
        let minutes = Int(timeRemaining) / 60
        let seconds = Int(timeRemaining) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}
