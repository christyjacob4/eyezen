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
    @Published var snoozesRemaining: Int = 3
    
    private var timer: AnyCancellable?
    private var autoPauseManager: AutoPauseManager?
    private var cancellables = Set<AnyCancellable>()
    private var wasAutoPaused = false
    private var hasShownPreBreakNotification = false

    var statisticsManager = StatisticsManager()
    private var workSessionStartTime: Date?
    
    // Computed properties for UI
    var currentSessionDuration: TimeInterval {
        guard let startTime = workSessionStartTime else { return 0 }
        return Date().timeIntervalSince(startTime)
    }
    
    var totalFocusTimeToday: TimeInterval {
        return statisticsManager.getTodayFocusTime()
    }
    
    var breaksTakenToday: Int {
        return statisticsManager.getTodayBreakCount()
    }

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
        startTimerInternal()
    }

    func startBreak() {
        // Record work time and clear session start so break time isn't counted as focus
        if let startTime = workSessionStartTime {
            let workDuration = Date().timeIntervalSince(startTime)
            statisticsManager.recordWorkTime(duration: workDuration)
            workSessionStartTime = nil
        }

        state = .onBreak
        totalDuration = breakDuration
        timeRemaining = breakDuration
        startTimerInternal()
    }
    
    func pauseTimer() {
        state = .paused
        timer?.cancel()
    }
    
    func resumeTimer() {
        if timeRemaining > 0 {
            state = (totalDuration == breakDuration) ? .onBreak : .working
            startTimerInternal()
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
            workSessionStartTime = Date()
            startTimerInternal()
        }
    }
    
    /// Add time to the current timer (for +1m, +5m, +15m buttons)
    func addTime(_ seconds: TimeInterval) {
        // Enforce snooze cap — don't extend if no snoozes left
        guard state != .working || snoozesRemaining > 0 else { return }

        timeRemaining += seconds
        totalDuration += seconds

        if state == .working {
            snoozesRemaining -= 1
        }
    }
    
    /// Start the timer (public version for idle state)
    func startTimer() {
        startWorkSession()
    }

    /// Take a quick 5-second micro-break
    func startMicroBreak() {
        if let startTime = workSessionStartTime {
            let workDuration = Date().timeIntervalSince(startTime)
            statisticsManager.recordWorkTime(duration: workDuration)
        }
        state = .onBreak
        totalDuration = 5
        timeRemaining = 5
        startTimerInternal()
    }
    
    private func startTimerInternal() {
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
            playBreakStartSound()
            startBreak()
        } else if state == .onBreak {
            playBreakEndSound()
            statisticsManager.recordBreakCompleted(duration: breakDuration)
            let limit = UserDefaults.standard.integer(forKey: StorageKeys.snoozeLimitPerCycle)
            snoozesRemaining = limit > 0 ? limit : 3
            startWorkSession()
        }
    }

    private func playBreakStartSound() {
        guard UserDefaults.standard.bool(forKey: StorageKeys.breakStartSoundEnabled) else { return }
        let soundName = UserDefaults.standard.string(forKey: StorageKeys.breakStartSound) ?? "Glass"
        let volume = UserDefaults.standard.double(forKey: StorageKeys.soundVolume)
        playSoundFile(soundName, volume: volume > 0 ? Float(volume) : 0.7)
    }

    private func playBreakEndSound() {
        guard UserDefaults.standard.bool(forKey: StorageKeys.breakEndSoundEnabled) else { return }
        let soundName = UserDefaults.standard.string(forKey: StorageKeys.breakEndSound) ?? "Hero"
        let volume = UserDefaults.standard.double(forKey: StorageKeys.soundVolume)
        playSoundFile(soundName, volume: volume > 0 ? Float(volume) : 0.7)
    }

    private func playSoundFile(_ name: String, volume: Float) {
        let path = "/System/Library/Sounds/\(name).aiff"
        if let sound = NSSound(contentsOfFile: path, byReference: true) {
            sound.volume = volume
            sound.play()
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
        let totalSeconds = Int(timeRemaining)
        if totalSeconds >= 60 {
            return "\(totalSeconds / 60)m"
        }
        return "\(totalSeconds)s"
    }
}

