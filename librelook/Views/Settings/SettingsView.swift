import SwiftUI
import UniformTypeIdentifiers
import UserNotifications

struct SettingsView: View {
    @ObservedObject var timerManager: TimerManager
    @State private var selectedTab: SettingsTab? = .general
    @State private var searchText = ""

    enum SettingsTab: String, CaseIterable, Identifiable {
        case general = "General"
        case smartPause = "Smart Pause"
        case appearance = "Appearance"
        case notifications = "Notifications"
        case about = "About"

        var id: String { self.rawValue }

        var icon: String {
            switch self {
            case .general: return "gearshape.fill"
            case .smartPause: return "pause.circle.fill"
            case .appearance: return "paintbrush.fill"
            case .notifications: return "bell.fill"
            case .about: return "eyes"
            }
        }

        var color: Color {
            switch self {
            case .general: return Color(hex: 0x8E8E93)
            case .smartPause: return Color(hex: 0xBF5AF2)
            case .appearance: return Color(hex: 0x0A84FF)
            case .notifications: return Color(hex: 0xFF9F0A)
            case .about: return Theme.Colors.primary
            }
        }
    }

    private var filteredTabs: [SettingsTab] {
        if searchText.isEmpty {
            return SettingsTab.allCases
        }
        return SettingsTab.allCases.filter {
            $0.rawValue.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationSplitView {
            List(selection: $selectedTab) {
                ForEach(filteredTabs) { tab in
                    NavigationLink(value: tab) {
                        Label {
                            Text(tab.rawValue)
                        } icon: {
                            Image(systemName: tab.icon)
                                .font(.system(size: 11))
                                .foregroundStyle(.white)
                                .frame(width: 22, height: 22)
                                .background(tab.color.gradient, in: RoundedRectangle(cornerRadius: 5))
                        }
                    }
                }
            }
            .listStyle(.sidebar)
            .searchable(text: $searchText, placement: .sidebar, prompt: "Search")
            .navigationSplitViewColumnWidth(min: 200, ideal: 220, max: 260)
        } detail: {
            switch selectedTab {
            case .general:
                GeneralSettingsView(timerManager: timerManager)
            case .smartPause:
                SmartPauseSettingsView()
            case .appearance:
                AppearanceSettingsView()
            case .notifications:
                NotificationsSettingsView()
            case .about:
                AboutSettingsView()
            case .none:
                Text("Select a setting")
                    .foregroundStyle(.secondary)
            }
        }
        .navigationSplitViewStyle(.balanced)
        .toolbar(removing: .sidebarToggle)
        .frame(width: 900, height: 600)
    }
}

// MARK: - General Settings

struct GeneralSettingsView: View {
    @ObservedObject var timerManager: TimerManager
    @AppStorage(StorageKeys.launchAtLogin) private var launchAtLogin = true
    @AppStorage(StorageKeys.showTimeInMenuBar) private var showTimeInMenuBar = false
    @AppStorage(StorageKeys.workDurationMinutes) private var workDurationMinutes: Double = 3
    @AppStorage(StorageKeys.breakDurationSeconds) private var breakDurationSeconds: Double = 20
    @AppStorage(StorageKeys.autoPauseMediaDuringBreak) private var autoPauseMediaDuringBreak = true
    @AppStorage(StorageKeys.autoStartTimer) private var autoStartTimer = true
    @AppStorage(StorageKeys.weekendModeEnabled) private var weekendModeEnabled = false
    @AppStorage(StorageKeys.strictModeEnabled) private var strictMode = false
    @AppStorage(StorageKeys.dailyBreakGoal) private var dailyBreakGoal: Int = 8
    @AppStorage(StorageKeys.longBreakEnabled) private var longBreakEnabled = false
    @AppStorage(StorageKeys.longBreakInterval) private var longBreakInterval: Int = 4
    @AppStorage(StorageKeys.longBreakDurationSeconds) private var longBreakDuration: Double = 300
    @AppStorage(StorageKeys.snoozeLimitPerCycle) private var snoozeLimit: Int = 3
    @AppStorage(StorageKeys.snoozeDurationSeconds) private var snoozeDuration: Int = 60
    @State private var showingResetAlert = false

    var body: some View {
        Form {
            Section {
                Toggle("Launch at Login", isOn: $launchAtLogin)
                Toggle("Show time remaining in menu bar", isOn: $showTimeInMenuBar)
                Toggle(isOn: $autoStartTimer) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Auto-start timer on launch")
                        Text("Begin tracking immediately when app opens")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Toggle(isOn: $weekendModeEnabled) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Weekend mode")
                        Text("Automatically disable break reminders on weekends")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section("Quick Presets") {
                HStack(spacing: 10) {
                    timerPresetButton(label: "20-20-20", work: 20, breakSec: 20)
                    timerPresetButton(label: "Pomodoro", work: 25, breakSec: 300)
                    timerPresetButton(label: "Deep Focus", work: 45, breakSec: 60)
                }
                .padding(.vertical, 4)
            }

            Section {
                HStack {
                    Text("Work Interval")
                    Spacer()
                    Text("\(Int(workDurationMinutes)) minutes")
                        .foregroundStyle(.secondary)
                }
                Slider(value: $workDurationMinutes, in: 1...60, step: 1)

                HStack {
                    Text("Break Duration")
                    Spacer()
                    Text("\(Int(breakDurationSeconds)) seconds")
                        .foregroundStyle(.secondary)
                }
                Slider(value: $breakDurationSeconds, in: 10...300, step: 10)
            } header: {
                Text("Timer Settings")
            } footer: {
                Text("The 20-20-20 rule recommends a 20-second break every 20 minutes, looking at something 20 feet away.")
            }

            Section {
                Toggle(isOn: $autoPauseMediaDuringBreak) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Auto-pause media during breaks")
                        Text("Automatically pause music and videos when a break starts")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Toggle(isOn: $strictMode) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Strict mode")
                        Text("Hide the skip button during breaks so you can't skip them")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            } header: {
                Text("Break Behavior")
            }

            Section {
                HStack {
                    Text("Daily break goal")
                    Spacer()
                    Text("\(dailyBreakGoal) breaks")
                        .foregroundStyle(.secondary)
                }
                Slider(value: Binding(
                    get: { Double(dailyBreakGoal) },
                    set: { dailyBreakGoal = Int($0) }
                ), in: 2...20, step: 1)
            } header: {
                Text("Goals")
            } footer: {
                Text("Set a target number of breaks per day to stay healthy.")
            }

            Section {
                Toggle(isOn: $longBreakEnabled) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Long break")
                        Text("Take a longer break after every \(longBreakInterval) short breaks")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                if longBreakEnabled {
                    Picker("Every", selection: $longBreakInterval) {
                        Text("3 breaks").tag(3)
                        Text("4 breaks").tag(4)
                        Text("5 breaks").tag(5)
                        Text("6 breaks").tag(6)
                    }
                    HStack {
                        Text("Long break duration")
                        Spacer()
                        Text("\(Int(longBreakDuration / 60)) minutes")
                            .foregroundStyle(.secondary)
                    }
                    Slider(value: $longBreakDuration, in: 60...600, step: 60)
                }
            } header: {
                Text("Long Breaks")
            }

            Section {
                HStack {
                    Text("Snoozes per break cycle")
                    Spacer()
                    Text("\(snoozeLimit)")
                        .foregroundStyle(.secondary)
                }
                Slider(value: Binding(
                    get: { Double(snoozeLimit) },
                    set: { snoozeLimit = Int($0) }
                ), in: 1...5, step: 1)

                Picker("Snooze duration", selection: $snoozeDuration) {
                    Text("30 seconds").tag(30)
                    Text("1 minute").tag(60)
                    Text("2 minutes").tag(120)
                    Text("5 minutes").tag(300)
                }
            } header: {
                Text("Snooze")
            }

            Section {
                Button("Reset All Settings to Defaults", role: .destructive) {
                    showingResetAlert = true
                }
            }
        }
        .formStyle(.grouped)
        .navigationTitle("General")
        .alert("Reset All Settings?", isPresented: $showingResetAlert) {
            Button("Cancel", role: .cancel) {}
            Button("Reset", role: .destructive) {
                resetAllSettings()
            }
        } message: {
            Text("This will restore all settings to their default values. Your statistics will not be affected.")
        }
        .onChange(of: workDurationMinutes) { oldValue, newValue in
            timerManager.updateSettings(workMinutes: newValue, breakSeconds: breakDurationSeconds)
        }
        .onChange(of: breakDurationSeconds) { oldValue, newValue in
            timerManager.updateSettings(workMinutes: workDurationMinutes, breakSeconds: newValue)
        }
    }

    private func timerPresetButton(label: String, work: Double, breakSec: Double) -> some View {
        let isActive = Int(workDurationMinutes) == Int(work) && Int(breakDurationSeconds) == Int(breakSec)
        return Button {
            workDurationMinutes = work
            breakDurationSeconds = breakSec
            timerManager.updateSettings(workMinutes: work, breakSeconds: breakSec)
        } label: {
            Text(label)
                .font(.system(size: 12, weight: .medium))
                .frame(maxWidth: .infinity)
                .padding(.vertical, 8)
                .background(isActive ? Theme.Colors.primary.opacity(0.15) : Color.primary.opacity(0.05))
                .foregroundStyle(isActive ? Theme.Colors.primary : .primary)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(isActive ? Theme.Colors.primary : .clear, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }

    private func resetAllSettings() {
        workDurationMinutes = 3
        breakDurationSeconds = 20
        launchAtLogin = true
        showTimeInMenuBar = false
        autoPauseMediaDuringBreak = true
        autoStartTimer = true
        weekendModeEnabled = false
        timerManager.updateSettings(workMinutes: 3, breakSeconds: 20)
    }
}

// MARK: - Notifications Settings

struct NotificationsSettingsView: View {
    @AppStorage(StorageKeys.preBreakWarningSeconds) private var preBreakWarningSeconds: Int = 60
    @AppStorage(StorageKeys.notificationStyle) private var notificationStyle: String = "banner"
    @AppStorage(StorageKeys.notificationSound) private var notificationSound: String = "Ping"
    @AppStorage(StorageKeys.breakStartSoundEnabled) private var breakStartSoundEnabled = true
    @AppStorage(StorageKeys.breakEndSoundEnabled) private var breakEndSoundEnabled = true
    @AppStorage(StorageKeys.breakStartSound) private var breakStartSound: String = "Glass"
    @AppStorage(StorageKeys.breakEndSound) private var breakEndSound: String = "Hero"
    @AppStorage(StorageKeys.soundVolume) private var soundVolume: Double = 0.7

    @State private var systemSounds: [String] = []

    var body: some View {
        Form {
            Section {
                Picker("Notification Type", selection: $notificationStyle) {
                    Text("Banner").tag("banner")
                    Text("Alert").tag("alert")
                    Text("None").tag("none")
                }
            } header: {
                Text("Notification Style")
            } footer: {
                Text("Banners appear briefly and then disappear. Alerts stay on screen until dismissed.")
            }

            Section("Pre-Break Warning Sound") {
                Picker("Sound", selection: $notificationSound) {
                    ForEach(systemSounds, id: \.self) { sound in
                        Text(sound).tag(sound)
                    }
                }
                .onChange(of: notificationSound) { _, newValue in
                    playSound(newValue)
                }

                Button("Preview Sound") {
                    playSound(notificationSound)
                }
            }

            Section("Break Start") {
                Toggle("Play sound when break starts", isOn: $breakStartSoundEnabled)
                if breakStartSoundEnabled {
                    Picker("Sound", selection: $breakStartSound) {
                        ForEach(systemSounds, id: \.self) { sound in
                            Text(sound).tag(sound)
                        }
                    }
                    .onChange(of: breakStartSound) { _, newValue in
                        playSound(newValue)
                    }
                }
            }

            Section("Break End") {
                Toggle("Play sound when break ends", isOn: $breakEndSoundEnabled)
                if breakEndSoundEnabled {
                    Picker("Sound", selection: $breakEndSound) {
                        ForEach(systemSounds, id: \.self) { sound in
                            Text(sound).tag(sound)
                        }
                    }
                    .onChange(of: breakEndSound) { _, newValue in
                        playSound(newValue)
                    }
                }
            }

            Section("Volume") {
                HStack {
                    Image(systemName: "speaker.fill")
                        .foregroundStyle(.secondary)
                    Slider(value: $soundVolume, in: 0...1, step: 0.1)
                    Image(systemName: "speaker.wave.3.fill")
                        .foregroundStyle(.secondary)
                }
            }

            Section {
                Picker("Notify me before break", selection: $preBreakWarningSeconds) {
                    Text("Off").tag(0)
                    Text("30 seconds").tag(30)
                    Text("1 minute").tag(60)
                    Text("2 minutes").tag(120)
                    Text("5 minutes").tag(300)
                }
            } header: {
                Text("Pre-Break Warning")
            } footer: {
                if preBreakWarningSeconds > 0 {
                    Text("You'll receive a notification \(formatSeconds(preBreakWarningSeconds)) before each break starts.")
                }
            }

            Section {
                Button("Send Test Notification") {
                    sendTestNotification()
                }
            } header: {
                Text("Test")
            } footer: {
                Text("Send a test notification to verify your settings work correctly.")
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Notifications")
        .onAppear {
            loadSystemSounds()
        }
    }

    private func loadSystemSounds() {
        let soundsPath = "/System/Library/Sounds"

        do {
            let fileManager = FileManager.default
            let soundFiles = try fileManager.contentsOfDirectory(atPath: soundsPath)

            systemSounds = soundFiles
                .filter { $0.hasSuffix(".aiff") }
                .map { $0.replacingOccurrences(of: ".aiff", with: "") }
                .sorted()
        } catch {
            print("Error loading system sounds: \(error)")
            systemSounds = ["Ping", "Glass", "Hero", "Basso", "Blow", "Bottle", "Frog", "Funk", "Morse", "Pop", "Purr", "Sosumi", "Submarine", "Tink"]
        }
    }

    private func playSound(_ soundName: String) {
        let soundPath = "/System/Library/Sounds/\(soundName).aiff"
        if let sound = NSSound(contentsOfFile: soundPath, byReference: true) {
            sound.volume = Float(soundVolume)
            sound.play()
        }
    }

    private func sendTestNotification() {
        let content = UNMutableNotificationContent()
        content.title = "Test Notification"
        content.body = "Your notification settings are working correctly!"
        let soundName = notificationSound
        content.sound = UNNotificationSound(named: UNNotificationSoundName("\(soundName).aiff"))

        let request = UNNotificationRequest(identifier: "test_notification", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }

    private func formatSeconds(_ seconds: Int) -> String {
        if seconds < 60 {
            return "\(seconds) seconds"
        } else {
            let minutes = seconds / 60
            return "\(minutes) minute\(minutes > 1 ? "s" : "")"
        }
    }
}

// MARK: - Smart Pause Settings

struct SmartPauseSettingsView: View {
    @AppStorage(StorageKeys.smartPauseMeetings) private var smartPauseMeetings = true
    @AppStorage(StorageKeys.smartPauseVideo) private var smartPauseVideo = true
    @AppStorage(StorageKeys.smartPauseCalendar) private var smartPauseCalendar = true
    @AppStorage(StorageKeys.smartPauseFocus) private var smartPauseFocus = true
    @AppStorage(StorageKeys.smartPauseGaming) private var smartPauseGaming = false
    @AppStorage(StorageKeys.smartPauseScreenShare) private var smartPauseScreenShare = false

    @AppStorage(StorageKeys.smartPauseCooldown) private var smartPauseCooldown = 2
    @AppStorage(StorageKeys.smartPauseAway) private var smartPauseAway = "Automatic"

    var body: some View {
        Form {
            Section {
                SmartPauseToggle(
                    icon: "headphones",
                    color: .purple,
                    title: "Meetings or Calls",
                    description: "Pauses breaks during calls and online meetings",
                    isOn: $smartPauseMeetings
                )
                SmartPauseToggle(
                    icon: "video.fill",
                    color: .red,
                    title: "Video playback",
                    description: "Pauses breaks while any video is playing",
                    isOn: $smartPauseVideo
                )
                SmartPauseToggle(
                    icon: "calendar",
                    color: .orange,
                    title: "Calendar Events",
                    description: "Pauses breaks when a calendar event is ongoing",
                    isOn: $smartPauseCalendar
                )
                SmartPauseToggle(
                    icon: "moon.fill",
                    color: .indigo,
                    title: "Deep focus apps",
                    description: "Pauses breaks when your chosen apps are active",
                    isOn: $smartPauseFocus
                )
                SmartPauseToggle(
                    icon: "gamecontroller.fill",
                    color: .green,
                    title: "Gaming",
                    description: "Pauses breaks while you play fullscreen games",
                    isOn: $smartPauseGaming
                )
                SmartPauseToggle(
                    icon: "rectangle.on.rectangle.fill",
                    color: .blue,
                    title: "Screen recording or sharing",
                    description: "Pauses breaks when you're sharing or recording your screen",
                    isOn: $smartPauseScreenShare
                )
            } header: {
                Text("Automatically pause Librelook during")
            }

            Section("Cooldown") {
                Picker("Cooldown after smart pause ends", selection: $smartPauseCooldown) {
                    Text("1 minute").tag(1)
                    Text("2 minutes").tag(2)
                    Text("5 minutes").tag(5)
                }
            }

            Section {
                Picker("When I step away", selection: $smartPauseAway) {
                    Text("Automatic").tag("Automatic")
                    Text("Always Pause").tag("Always Pause")
                    Text("Never").tag("Never")
                }
            } header: {
                Text("When you're away")
            } footer: {
                Text("When set to automatic, Librelook intelligently pauses or resumes timers when you step away based on your activity and settings.")
            }
        }
        .formStyle(.grouped)
        .navigationTitle("Smart Pause")
    }
}

struct SmartPauseToggle: View {
    let icon: String
    let color: Color
    let title: String
    let description: String
    @Binding var isOn: Bool

    var body: some View {
        Toggle(isOn: $isOn) {
            HStack(spacing: 12) {
                Image(systemName: icon)
                    .font(.system(size: 13))
                    .foregroundStyle(.white)
                    .frame(width: 28, height: 28)
                    .background(color.gradient, in: RoundedRectangle(cornerRadius: 7))

                VStack(alignment: .leading, spacing: 1) {
                    Text(title)
                    Text(description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

// MARK: - Appearance Settings

private struct GradientPreset: Identifiable {
    let id: String
    let colors: [Color]
    let name: String
}

private let gradientPresets: [GradientPreset] = [
    .init(id: "aurora", colors: [Color(hex: 0x3DFF88), Color(hex: 0x10B981)], name: "Aurora"),
    .init(id: "ocean", colors: [.blue, .cyan], name: "Ocean"),
    .init(id: "sunset", colors: [.orange, .pink], name: "Sunset"),
    .init(id: "twilight", colors: [.purple, .indigo], name: "Twilight"),
    .init(id: "rose", colors: [.pink, .red], name: "Rose"),
    .init(id: "midnight", colors: [Color(hex: 0x191970), Color(hex: 0x000033)], name: "Midnight"),
    .init(id: "ember", colors: [.red, .orange], name: "Ember"),
    .init(id: "forest", colors: [Color(hex: 0x228B22), Color(hex: 0x10B981)], name: "Forest"),
]

private struct SolidColorPreset: Identifiable {
    let id: String
    let color: Color
    let name: String
}

private let solidColorPresets: [SolidColorPreset] = [
    .init(id: "blue", color: .blue, name: "Blue"),
    .init(id: "cyan", color: .cyan, name: "Cyan"),
    .init(id: "teal", color: .teal, name: "Teal"),
    .init(id: "green", color: .green, name: "Green"),
    .init(id: "mint", color: .mint, name: "Mint"),
    .init(id: "yellow", color: .yellow, name: "Yellow"),
    .init(id: "orange", color: .orange, name: "Orange"),
    .init(id: "red", color: .red, name: "Red"),
    .init(id: "pink", color: .pink, name: "Pink"),
    .init(id: "purple", color: .purple, name: "Purple"),
    .init(id: "indigo", color: .indigo, name: "Indigo"),
    .init(id: "gray", color: .gray, name: "Gray"),
    .init(id: "black", color: Color(white: 0.15), name: "Black"),
]

struct AppearanceSettingsView: View {
    @AppStorage(StorageKeys.breakBackgroundType) private var backgroundType: String = "Gradient"
    @AppStorage(StorageKeys.breakBackgroundColor) private var backgroundColor: String = "blue"
    @AppStorage(StorageKeys.breakBackgroundOpacity) private var backgroundOpacity: Double = 0.8
    @AppStorage(StorageKeys.reduceMotion) private var reduceMotion = false
    @AppStorage(StorageKeys.customBreakMessage) private var customBreakMessage: String = ""
    @State private var imageRefreshToken = UUID()
    @State private var customPickerColor: Color = .blue
    @State private var pickerInitialized = false
    @State private var desktopPictureThumbnails: [URL] = []
    @State private var userPhotoPaths: [String] = []

    private let thumbWidth: CGFloat = 140
    private let thumbHeight: CGFloat = 88

    private var parsedType: BreakBackgroundType {
        BreakBackgroundType(rawValue: backgroundType) ?? .gradient
    }

    private var currentImagePath: String? {
        UserDefaults.standard.string(forKey: StorageKeys.breakBackgroundImagePath)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Live Preview
                previewCard
                    .frame(maxWidth: .infinity)
                    .frame(height: 200)
                    .clipShape(RoundedRectangle(cornerRadius: 12))

                // Solid Colors
                Text("Solid Colors")
                    .font(.headline)
                solidColorsCarousel

                // Gradients
                Text("Gradients")
                    .font(.headline)
                gradientsCarousel

                // Photos
                HStack {
                    Text("Photos")
                        .font(.headline)
                    Spacer()
                    if !userPhotoPaths.isEmpty {
                        Button("Remove All") {
                            userPhotoPaths.removeAll()
                            saveUserPhotos()
                        }
                        .font(.caption)
                        .foregroundStyle(.red)
                        .buttonStyle(.plain)
                    }
                }
                photosCarousel

                // Opacity
                if parsedType == .solidColor || parsedType == .image {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Opacity")
                            .font(.headline)
                        HStack {
                            Slider(value: $backgroundOpacity, in: 0.1...1.0, step: 0.1)
                            Text("\(Int(backgroundOpacity * 100))%")
                                .foregroundStyle(.secondary)
                                .frame(width: 40, alignment: .trailing)
                                .monospacedDigit()
                        }
                    }
                }

                Divider().padding(.vertical, 4)

                // Custom Break Message
                VStack(alignment: .leading, spacing: 8) {
                    Text("Custom Break Message")
                        .font(.headline)
                    TextField("e.g. Time to rest your eyes!", text: $customBreakMessage)
                        .textFieldStyle(.roundedBorder)
                    Text("Replaces the default message on the break screen. Leave empty for default.")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                // Accessibility
                VStack(alignment: .leading, spacing: 8) {
                    Text("Accessibility")
                        .font(.headline)
                    Toggle(isOn: $reduceMotion) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Reduce motion")
                            Text("Disable animations and transitions on the break screen")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
            .padding(20)
        }
        .navigationTitle("Appearance")
        .onAppear {
            loadDesktopPictures()
            loadUserPhotos()
            if backgroundColor.hasPrefix("hex:") {
                let hex = String(backgroundColor.dropFirst(4))
                if let value = UInt(hex, radix: 16) {
                    customPickerColor = Color(hex: value)
                }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                pickerInitialized = true
            }
        }
        .onChange(of: customPickerColor) { _, newColor in
            guard pickerInitialized else { return }
            backgroundColor = colorToHexString(newColor)
            backgroundType = BreakBackgroundType.solidColor.rawValue
        }
    }

    // MARK: - Preview

    private var previewCard: some View {
        ZStack {
            previewBackground

            VStack(spacing: 8) {
                Image(systemName: "eyes")
                    .font(.system(size: 28))
                    .foregroundStyle(Theme.Colors.primary)
                    .shadow(color: Theme.Colors.primary.opacity(0.5), radius: 10)

                Text("Look Away")
                    .font(Theme.Fonts.header(size: 18))
                    .foregroundStyle(.white)

                Text("0:20")
                    .font(.system(size: 32, weight: .thin, design: .monospaced))
                    .foregroundStyle(Theme.Colors.primary)
            }

            // Background type label
            VStack {
                HStack {
                    Spacer()
                    Text(parsedType.rawValue)
                        .font(.caption2)
                        .foregroundStyle(.white.opacity(0.7))
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(.ultraThinMaterial, in: Capsule())
                }
                Spacer()
            }
            .padding(10)
        }
    }

    @ViewBuilder
    private var previewBackground: some View {
        switch parsedType {
        case .gradient:
            ZStack {
                Color.black
                LinearGradient(
                    colors: resolveGradientColors(backgroundColor),
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .opacity(0.5)
            }
        case .solidColor:
            ZStack {
                Color.black
                resolveColor(backgroundColor)
                    .opacity(backgroundOpacity)
            }
        case .image:
            if let path = currentImagePath,
               let nsImage = NSImage(contentsOfFile: path) {
                ZStack {
                    Color.black
                    Image(nsImage: nsImage)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .opacity(backgroundOpacity)
                        .id(imageRefreshToken)
                }
            } else {
                ZStack {
                    Color.black
                    LinearGradient(
                        colors: [Theme.Colors.primary, Theme.Colors.emerald],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .opacity(0.5)
                }
            }
        }
    }

    // MARK: - Solid Colors Carousel

    private var solidColorsCarousel: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(solidColorPresets) { preset in
                    let isSelected = parsedType == .solidColor && backgroundColor == preset.id
                    Button {
                        backgroundColor = preset.id
                        backgroundType = BreakBackgroundType.solidColor.rawValue
                    } label: {
                        VStack(spacing: 6) {
                            RoundedRectangle(cornerRadius: 8)
                                .fill(preset.color)
                                .frame(width: thumbWidth, height: thumbHeight)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .strokeBorder(isSelected ? Color.accentColor : .clear, lineWidth: 3)
                                )

                            Text(preset.name)
                                .font(.caption2)
                                .foregroundStyle(isSelected ? .primary : .secondary)
                        }
                    }
                    .buttonStyle(.plain)
                }

                // Custom Color Picker
                let isCustom = parsedType == .solidColor && backgroundColor.hasPrefix("hex:")
                VStack(spacing: 6) {
                    ZStack {
                        AngularGradient(
                            colors: [.red, .yellow, .green, .cyan, .blue, .purple, .red],
                            center: .center
                        )
                        .frame(width: thumbWidth, height: thumbHeight)
                        .clipShape(RoundedRectangle(cornerRadius: 8))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .strokeBorder(isCustom ? Color.accentColor : .clear, lineWidth: 3)
                        )

                        ColorPicker("", selection: $customPickerColor, supportsOpacity: false)
                            .labelsHidden()
                            .opacity(0.015)
                            .frame(width: thumbWidth, height: thumbHeight)
                    }

                    Text("Custom")
                        .font(.caption2)
                        .foregroundStyle(isCustom ? .primary : .secondary)
                }
            }
        }
    }

    // MARK: - Gradients Carousel

    private var gradientsCarousel: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 12) {
                ForEach(gradientPresets) { preset in
                    let isSelected = parsedType == .gradient
                        && (backgroundColor == preset.id
                            || (preset.id == "aurora" && (backgroundColor == "blue" || backgroundColor == "green")))
                    Button {
                        backgroundColor = preset.id
                        backgroundType = BreakBackgroundType.gradient.rawValue
                    } label: {
                        VStack(spacing: 6) {
                            LinearGradient(
                                colors: preset.colors,
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                            .frame(width: thumbWidth, height: thumbHeight)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .strokeBorder(isSelected ? Color.accentColor : .clear, lineWidth: 3)
                            )

                            Text(preset.name)
                                .font(.caption2)
                                .foregroundStyle(isSelected ? .primary : .secondary)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    // MARK: - Photos Carousel

    private var photosCarousel: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            LazyHStack(spacing: 12) {
                // Add Photo button
                Button {
                    selectAndAddPhoto()
                } label: {
                    VStack(spacing: 6) {
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.primary.opacity(0.06))
                            .frame(width: thumbWidth, height: thumbHeight)
                            .overlay(
                                RoundedRectangle(cornerRadius: 8)
                                    .strokeBorder(Color.primary.opacity(0.15), style: StrokeStyle(lineWidth: 1, dash: [6]))
                            )
                            .overlay(
                                VStack(spacing: 4) {
                                    Image(systemName: "photo.badge.plus")
                                        .font(.title2)
                                        .foregroundStyle(.secondary)
                                    Text("Add Photo...")
                                        .font(.caption2)
                                        .foregroundStyle(.secondary)
                                }
                            )

                        Text(" ")
                            .font(.caption2)
                    }
                }
                .buttonStyle(.plain)

                // User photos
                ForEach(userPhotoPaths, id: \.self) { path in
                    let isSelected = parsedType == .image && currentImagePath == path
                    photoThumbnail(thumbnailPath: path, breakPath: path, isSelected: isSelected, isUserPhoto: true)
                }

                // System desktop pictures
                ForEach(desktopPictureThumbnails, id: \.path) { url in
                    let fullPath = fullSizeDesktopPicturePath(for: url)
                    let isSelected = parsedType == .image && currentImagePath == fullPath
                    photoThumbnail(thumbnailPath: url.path, breakPath: fullPath, isSelected: isSelected, isUserPhoto: false)
                }
            }
        }
    }

    private func photoThumbnail(thumbnailPath: String, breakPath: String, isSelected: Bool, isUserPhoto: Bool) -> some View {
        PhotoThumbnailButton(
            thumbnailPath: thumbnailPath,
            breakPath: breakPath,
            isSelected: isSelected,
            isUserPhoto: isUserPhoto,
            thumbWidth: thumbWidth,
            thumbHeight: thumbHeight,
            onSelect: {
                UserDefaults.standard.set(breakPath, forKey: StorageKeys.breakBackgroundImagePath)
                backgroundType = BreakBackgroundType.image.rawValue
                imageRefreshToken = UUID()
            },
            onRemove: isUserPhoto ? {
                userPhotoPaths.removeAll { $0 == thumbnailPath }
                saveUserPhotos()
            } : nil
        )
    }

    private struct PhotoThumbnailButton: View {
        let thumbnailPath: String
        let breakPath: String
        let isSelected: Bool
        let isUserPhoto: Bool
        let thumbWidth: CGFloat
        let thumbHeight: CGFloat
        let onSelect: () -> Void
        var onRemove: (() -> Void)?

        @State private var isHovered = false

    var body: some View {
        Button(action: onSelect) {
            VStack(spacing: 6) {
                Group {
                    if let nsImage = NSImage(contentsOfFile: thumbnailPath) {
                        Image(nsImage: nsImage)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                    } else {
                        Color.gray.opacity(0.2)
                            .overlay(
                                Image(systemName: "photo")
                                    .foregroundStyle(.secondary)
                            )
                    }
                }
                .frame(width: thumbWidth, height: thumbHeight)
                .clipShape(RoundedRectangle(cornerRadius: 8))
                .overlay(
                    RoundedRectangle(cornerRadius: 8)
                        .strokeBorder(isSelected ? Color.accentColor : .clear, lineWidth: 3)
                )
                .scaleEffect(isHovered ? 1.05 : 1.0)
                .shadow(color: isHovered ? .black.opacity(0.2) : .clear, radius: 4, y: 2)
                .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isHovered)

                Text(URL(fileURLWithPath: thumbnailPath).deletingPathExtension().lastPathComponent)
                    .font(.caption2)
                    .foregroundStyle(isSelected ? .primary : .secondary)
                    .lineLimit(1)
                    .frame(width: thumbWidth)
            }
        }
        .buttonStyle(.plain)
        .onHover { hovering in isHovered = hovering }
        .contextMenu {
            if isUserPhoto, let onRemove {
                Button("Remove", role: .destructive) {
                    onRemove()
                }
            }
        }
    }
    } // end PhotoThumbnailButton

    // MARK: - Helpers

    private func resolveGradientColors(_ id: String) -> [Color] {
        if let preset = gradientPresets.first(where: { $0.id == id }) {
            return preset.colors
        }
        switch id {
        case "blue", "green": return [Theme.Colors.primary, Theme.Colors.emerald]
        case "orange": return [.orange, .pink]
        case "purple": return [.purple, .indigo]
        default: return [Theme.Colors.primary, Theme.Colors.emerald]
        }
    }

    private func resolveColor(_ id: String) -> Color {
        if id.hasPrefix("hex:") {
            let hex = String(id.dropFirst(4))
            if let value = UInt(hex, radix: 16) {
                return Color(hex: value)
            }
            return .blue
        }
        if let preset = solidColorPresets.first(where: { $0.id == id }) {
            return preset.color
        }
        switch id {
        case "blue": return .blue
        case "green": return .green
        case "orange": return .orange
        case "purple": return .purple
        case "red": return .red
        case "black": return .black
        default: return .blue
        }
    }

    private func colorToHexString(_ color: Color) -> String {
        guard let c = NSColor(color).usingColorSpace(.deviceRGB) else { return "hex:0000FF" }
        let r = Int(c.redComponent * 255)
        let g = Int(c.greenComponent * 255)
        let b = Int(c.blueComponent * 255)
        return String(format: "hex:%02X%02X%02X", r, g, b)
    }

    private func fullSizeDesktopPicturePath(for thumbnailURL: URL) -> String {
        let name = thumbnailURL.deletingPathExtension().lastPathComponent
        let ext = thumbnailURL.pathExtension
        let parentDir = "/System/Library/Desktop Pictures"

        let fullPath = "\(parentDir)/\(name).\(ext)"
        if FileManager.default.fileExists(atPath: fullPath) {
            return fullPath
        }
        return thumbnailURL.path
    }

    private func selectAndAddPhoto() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.image]

        if panel.runModal() == .OK, let url = panel.url {
            let path = url.path
            if !userPhotoPaths.contains(path) {
                userPhotoPaths.insert(path, at: 0)
                saveUserPhotos()
            }
            UserDefaults.standard.set(path, forKey: StorageKeys.breakBackgroundImagePath)
            backgroundType = BreakBackgroundType.image.rawValue
            imageRefreshToken = UUID()
        }
    }

    private func loadDesktopPictures() {
        let thumbnailsDir = "/System/Library/Desktop Pictures/.thumbnails"
        let fm = FileManager.default

        guard let files = try? fm.contentsOfDirectory(atPath: thumbnailsDir) else { return }

        desktopPictureThumbnails = files
            .filter { $0.hasSuffix(".heic") && !$0.contains(" Dark") && !$0.contains(" Light") }
            .sorted()
            .map { URL(fileURLWithPath: thumbnailsDir).appendingPathComponent($0) }
    }

    private func loadUserPhotos() {
        if let data = UserDefaults.standard.data(forKey: StorageKeys.userPhotoPaths),
           let paths = try? JSONDecoder().decode([String].self, from: data) {
            userPhotoPaths = paths.filter { FileManager.default.fileExists(atPath: $0) }
        }
    }

    private func saveUserPhotos() {
        if let data = try? JSONEncoder().encode(userPhotoPaths) {
            UserDefaults.standard.set(data, forKey: StorageKeys.userPhotoPaths)
        }
    }
}

// MARK: - About Settings

struct AboutSettingsView: View {
    private var appVersion: String {
        Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0"
    }
    private var buildNumber: String {
        Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
    }

    var body: some View {
        Form {
            Section {
                VStack(spacing: 12) {
                    Image(systemName: "eyes")
                        .font(.system(size: 64))
                        .foregroundStyle(Theme.Colors.primary)
                        .shadow(color: Theme.Colors.primary.opacity(0.4), radius: 20)

                    Text("Librelook")
                        .font(.system(size: 24, weight: .bold, design: .rounded))

                    Text("Version \(appVersion) (\(buildNumber))")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
            }

            Section("About") {
                Text("Librelook helps reduce eye strain and promote healthy work habits through smart break reminders. Built with care for your wellbeing.")
                    .foregroundStyle(.secondary)
            }

            Section("Credits") {
                LabeledContent("Developer") {
                    Text("Christy Jacob")
                }
                Link("GitHub Repository", destination: URL(string: "https://github.com/christyjacob4/lookaway")!)
                Link("Website", destination: URL(string: "https://librelook.com")!)
            }

            Section {
                Button("Export Statistics to CSV") {
                    exportCSV()
                }
            } header: {
                Text("Data")
            }

            Section {
                Label("All data stays on your device. No analytics, no cloud, no tracking.", systemImage: "lock.shield.fill")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } header: {
                Text("Privacy")
            }
        }
        .formStyle(.grouped)
        .navigationTitle("About")
    }

    private func exportCSV() {
        let stats = StatisticsManager()
        let csv = stats.exportToCSV()

        let panel = NSSavePanel()
        panel.nameFieldStringValue = "librelook-stats.csv"
        panel.allowedContentTypes = [.commaSeparatedText]

        if panel.runModal() == .OK, let url = panel.url {
            try? csv.write(to: url, atomically: true, encoding: .utf8)
        }
    }
}
