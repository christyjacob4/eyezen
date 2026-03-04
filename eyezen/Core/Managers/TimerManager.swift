import SwiftUI
import SwiftData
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

    var statisticsManager: StatisticsManager
    private var workSessionStartTime: Date?

    // SwiftData session/pause tracking
    private var currentSession: Session?
    private var currentPause: Pause?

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

    init(modelContext: ModelContext) {
        self.statisticsManager = StatisticsManager(modelContext: modelContext)

        // Load persisted settings from UserDefaults
        loadPersistedSettings()

        requestNotificationPermissions()
        setupAutoPause()
        startWorkSession()
    }

    private func loadPersistedSettings() {
        let defaults = UserDefaults.standard

        let savedWorkMinutes = defaults.double(forKey: StorageKeys.workDurationMinutes)
        if savedWorkMinutes > 0 {
            workDuration = savedWorkMinutes * 60
        } else {
            workDuration = 3 * 60
            defaults.set(3.0, forKey: StorageKeys.workDurationMinutes)
        }

        let savedBreakSeconds = defaults.double(forKey: StorageKeys.breakDurationSeconds)
        if savedBreakSeconds > 0 {
            breakDuration = savedBreakSeconds
        } else {
            breakDuration = 20
            defaults.set(20.0, forKey: StorageKeys.breakDurationSeconds)
        }

        timeRemaining = workDuration
        totalDuration = workDuration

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

        autoPauseManager?.$shouldPause
            .dropFirst()
            .debounce(for: .seconds(1), scheduler: DispatchQueue.main)
            .sink { [weak self] shouldPause in
                self?.handleAutoPauseChange(shouldPause)
            }
            .store(in: &cancellables)
    }

    private func handleAutoPauseChange(_ shouldPause: Bool) {
        if shouldPause && !wasAutoPaused && (state == .working || state == .onBreak) {
            wasAutoPaused = true
            pauseTimer(reason: autoPauseManager?.currentPauseReason ?? "manual")
        } else if !shouldPause && wasAutoPaused {
            wasAutoPaused = false
            resumeTimer()
        }
    }

    func startWorkSession() {
        // Finalize previous session if any
        if let session = currentSession {
            statisticsManager.finalizeSession(session, outcome: "completed", snoozesUsed: 0)
        }

        state = .working
        totalDuration = workDuration
        timeRemaining = workDuration
        hasShownPreBreakNotification = false
        workSessionStartTime = Date()

        // Create new focus session
        currentSession = statisticsManager.createFocusSession()

        startTimerInternal()
    }

    func startBreak() {
        // Record work time and finalize focus session
        if let startTime = workSessionStartTime {
            let workDuration = Date().timeIntervalSince(startTime)
            statisticsManager.recordWorkTime(duration: workDuration)
            workSessionStartTime = nil
        }
        if let session = currentSession {
            statisticsManager.finalizeSession(session, outcome: "completed", snoozesUsed: 0)
            currentSession = nil
        }

        state = .onBreak
        totalDuration = breakDuration
        timeRemaining = breakDuration
        startTimerInternal()
    }

    func pauseTimer(reason: String = "manual") {
        state = .paused
        timer?.cancel()

        // Create pause record
        currentPause = statisticsManager.createPause(reason: reason, session: currentSession)
    }

    func resumeTimer() {
        // Finalize pause record
        if let pause = currentPause {
            statisticsManager.finalizePause(pause)
            currentPause = nil
        }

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
        if let session = currentSession {
            statisticsManager.finalizeSession(session, outcome: "completed", snoozesUsed: 0)
            currentSession = nil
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

        if state == .working && !hasShownPreBreakNotification {
            let preBreakWarningSeconds = UserDefaults.standard.integer(forKey: StorageKeys.preBreakWarningSeconds)
            if preBreakWarningSeconds > 0 && timeRemaining <= TimeInterval(preBreakWarningSeconds) {
                sendPreBreakNotification()
                hasShownPreBreakNotification = true
            }
        }
    }

    private func sendPreBreakNotification() {
        let style = UserDefaults.standard.string(forKey: StorageKeys.notificationStyle) ?? "banner"
        guard style != "none" else { return }

        let content = UNMutableNotificationContent()
        content.title = "Break Starting Soon"

        let seconds = Int(timeRemaining)
        if seconds >= 60 {
            let minutes = seconds / 60
            content.body = "Your break will start in \(minutes) minute\(minutes > 1 ? "s" : "")."
        } else {
            content.body = "Your break will start in \(seconds) seconds."
        }

        let soundName = UserDefaults.standard.string(forKey: StorageKeys.notificationSound) ?? "Ping"
        content.sound = UNNotificationSound(named: UNNotificationSoundName("\(soundName).aiff"))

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

    var formattedTimeShort: String {
        let totalSeconds = Int(timeRemaining)
        if totalSeconds >= 60 {
            return "\(totalSeconds / 60)m"
        }
        return "\(totalSeconds)s"
    }
}
