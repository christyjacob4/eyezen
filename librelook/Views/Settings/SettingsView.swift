import SwiftUI
import UniformTypeIdentifiers

struct SettingsView: View {
    @ObservedObject var timerManager: TimerManager
    @State private var selectedTab: SettingsTab? = .smartPause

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
            case .about: return Color(hex: 0x5E5CE6)
            }
        }
    }

    var body: some View {
        NavigationSplitView {
            List(selection: $selectedTab) {
                NavigationLink(value: SettingsTab.general) {
                    SettingsLabel(tab: .general)
                }
                NavigationLink(value: SettingsTab.smartPause) {
                    SettingsLabel(tab: .smartPause)
                }
                NavigationLink(value: SettingsTab.appearance) {
                    SettingsLabel(tab: .appearance)
                }
                NavigationLink(value: SettingsTab.notifications) {
                    SettingsLabel(tab: .notifications)
                }
                NavigationLink(value: SettingsTab.about) {
                    SettingsLabel(tab: .about)
                }
            }
            .navigationTitle("Settings")
            .frame(minWidth: 220)
            .listStyle(.sidebar)
            .scrollContentBackground(.hidden)
            .background(Theme.Colors.bgGradient.edgesIgnoringSafeArea(.all))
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
            }
        }
        .frame(width: 900, height: 600)
        .preferredColorScheme(.dark)
    }
}

struct SettingsLabel: View {
    let tab: SettingsView.SettingsTab

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: tab.icon)
                .font(.system(size: 13))
                .foregroundStyle(.white)
                .frame(width: 26, height: 26)
                .background(tab.color)
                .clipShape(RoundedRectangle(cornerRadius: 6))

            Text(tab.rawValue)
                .font(.system(size: 13))
                .foregroundStyle(Theme.Colors.textPrimary)
        }
        .padding(.vertical, 4)
    }
}

struct GeneralSettingsView: View {
    @ObservedObject var timerManager: TimerManager
    @AppStorage(StorageKeys.launchAtLogin) private var launchAtLogin = true
    @AppStorage(StorageKeys.showTimeInMenuBar) private var showTimeInMenuBar = false
    @AppStorage(StorageKeys.workDurationMinutes) private var workDurationMinutes: Double = 3
    @AppStorage(StorageKeys.breakDurationSeconds) private var breakDurationSeconds: Double = 20
    @AppStorage(StorageKeys.autoPauseMediaDuringBreak) private var autoPauseMediaDuringBreak = true

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // General Section
                VStack(alignment: .leading, spacing: 12) {
                    Text("General")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textPrimary)

                    VStack(spacing: 0) {
                        // Launch at Login Row
                        HStack {
                            Text("Launch at Login")
                                .font(.system(size: 13))
                                .foregroundStyle(Theme.Colors.textPrimary)
                            Spacer()
                            Toggle("", isOn: $launchAtLogin)
                                .toggleStyle(.switch)
                                .labelsHidden()
                                                                .tint(Theme.Colors.primary)
                        }
                        .padding(16)
                        .background(Theme.Colors.cardColor)

                        Divider()
                            .background(Color.white.opacity(0.1))

                        // Show Time Row
                        HStack {
                            Text("Show time remaining in menu bar")
                                .font(.system(size: 13))
                                .foregroundStyle(Theme.Colors.textPrimary)
                            Spacer()
                            Toggle("", isOn: $showTimeInMenuBar)
                                .toggleStyle(.switch)
                                .labelsHidden()
                                                                .tint(Theme.Colors.primary)
                        }
                        .padding(16)
                        .background(Theme.Colors.cardColor)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                    )
                }

                // Timer Settings Section
                VStack(alignment: .leading, spacing: 12) {
                    Text("Timer Settings")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textPrimary)

                    VStack(spacing: 0) {
                        // Work Interval Row
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("Work Interval")
                                    .font(.system(size: 13))
                                    .foregroundStyle(Theme.Colors.textPrimary)
                                Spacer()
                                Text("\(Int(workDurationMinutes)) minutes")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(Theme.Colors.textSecondary)
                            }
                            Slider(value: $workDurationMinutes, in: 1...60, step: 1)
                                .tint(Color(hex: 0x5E5CE6))
                        }
                        .padding(16)
                        .background(Theme.Colors.cardColor)

                        Divider()
                            .background(Color.white.opacity(0.1))

                        // Break Duration Row
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("Break Duration")
                                    .font(.system(size: 13))
                                    .foregroundStyle(Theme.Colors.textPrimary)
                                Spacer()
                                Text("\(Int(breakDurationSeconds)) seconds")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(Theme.Colors.textSecondary)
                            }
                            Slider(value: $breakDurationSeconds, in: 10...300, step: 10)
                                                                .tint(Theme.Colors.primary)
                        }
                        .padding(16)
                        .background(Theme.Colors.cardColor)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                    )
                }

                // Break Behavior Section
                VStack(alignment: .leading, spacing: 12) {
                    Text("Break Behavior")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textPrimary)

                    VStack(spacing: 0) {
                        // Auto-pause Media Row
                        HStack(alignment: .top, spacing: 12) {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("Auto-pause media during breaks")
                                    .font(.system(size: 13))
                                    .foregroundStyle(Theme.Colors.textPrimary)
                                Text("Automatically pause music and videos when a break starts, so you can fully rest your eyes")
                                    .font(.system(size: 11))
                                    .foregroundStyle(Theme.Colors.textSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer()
                            Toggle("", isOn: $autoPauseMediaDuringBreak)
                                .toggleStyle(.switch)
                                .labelsHidden()
                                                                .tint(Theme.Colors.primary)
                        }
                        .padding(16)
                        .background(Theme.Colors.cardColor)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                    )
                }
            }
            .padding(24)
        }
        .background(Theme.Colors.bgGradient.edgesIgnoringSafeArea(.all))
        .navigationTitle("General")
        .onChange(of: workDurationMinutes) { oldValue, newValue in
            timerManager.updateSettings(workMinutes: newValue, breakSeconds: breakDurationSeconds)
        }
        .onChange(of: breakDurationSeconds) { oldValue, newValue in
            timerManager.updateSettings(workMinutes: workDurationMinutes, breakSeconds: newValue)
        }
    }
}

struct NotificationsSettingsView: View {
    @AppStorage(StorageKeys.preBreakWarningSeconds) private var preBreakWarningSeconds: Int = 60
    @AppStorage(StorageKeys.notificationStyle) private var notificationStyle: String = "banner"
    @AppStorage(StorageKeys.notificationSound) private var notificationSound: String = "Ping"

    @State private var systemSounds: [String] = []

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Notification Style Section
                VStack(alignment: .leading, spacing: 12) {
                    Text("Notification Style")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textPrimary)

                    VStack(spacing: 0) {
                        HStack {
                            Text("macOS Notification Type")
                                .font(.system(size: 13))
                                .foregroundStyle(Theme.Colors.textPrimary)
                            Spacer()
                            Picker("", selection: $notificationStyle) {
                                Text("Banner").tag("banner")
                                Text("Alert").tag("alert")
                                Text("None").tag("none")
                            }
                            .labelsHidden()
                            .frame(width: 130)
                        }
                        .padding(16)
                        .background(Theme.Colors.cardColor)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                    )

                    Text("Banners appear briefly and then disappear. Alerts stay on screen until dismissed.")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.Colors.textSecondary)
                }

                // Notification Sound Section
                VStack(alignment: .leading, spacing: 12) {
                    Text("Notification Sound")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textPrimary)

                    VStack(spacing: 0) {
                        HStack {
                            Text("Sound")
                                .font(.system(size: 13))
                                .foregroundStyle(Theme.Colors.textPrimary)
                            Spacer()
                            Picker("", selection: $notificationSound) {
                                ForEach(systemSounds, id: \.self) { sound in
                                    Text(sound).tag(sound)
                                }
                            }
                            .labelsHidden()
                            .frame(width: 130)
                            .onChange(of: notificationSound) { _, newValue in
                                playSound(newValue)
                            }
                        }
                        .padding(16)
                        .background(Theme.Colors.cardColor)

                        Divider()
                            .background(Color.white.opacity(0.1))

                        HStack {
                            Spacer()
                            Button("Preview Sound") {
                                playSound(notificationSound)
                            }
                            .buttonStyle(.bordered)
                            .controlSize(.small)
                        }
                        .padding(16)
                        .background(Theme.Colors.cardColor)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                    )
                }

                // Pre-Break Warning Section
                VStack(alignment: .leading, spacing: 12) {
                    Text("Pre-Break Warning")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textPrimary)

                    VStack(spacing: 0) {
                        HStack {
                            Text("Notify me before break")
                                .font(.system(size: 13))
                                .foregroundStyle(Theme.Colors.textPrimary)
                            Spacer()
                            Picker("", selection: $preBreakWarningSeconds) {
                                Text("Off").tag(0)
                                Text("30 seconds").tag(30)
                                Text("1 minute").tag(60)
                                Text("2 minutes").tag(120)
                                Text("5 minutes").tag(300)
                            }
                            .labelsHidden()
                            .frame(width: 130)
                        }
                        .padding(16)
                        .background(Theme.Colors.cardColor)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                    )

                    if preBreakWarningSeconds > 0 {
                        Text("You'll receive a notification \(formatSeconds(preBreakWarningSeconds)) before each break starts.")
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.Colors.textSecondary)
                    }
                }
            }
            .padding(24)
        }
        .background(Theme.Colors.bgGradient.edgesIgnoringSafeArea(.all))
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
            sound.play()
        }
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

struct AboutSettingsView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // App Icon and Title
                VStack(spacing: 12) {
                    Image(systemName: "eyes")
                        .font(.system(size: 64))
                        .foregroundStyle(Theme.Colors.primary)
                        .shadow(color: Theme.Colors.primary.opacity(0.4), radius: 12)

                    Text("Librelook")
                        .font(Theme.Fonts.header(size: 28))
                        .foregroundStyle(Theme.Colors.textPrimary)

                    Text("Version 1.0.0")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.Colors.textSecondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 24)

                // About Section
                VStack(alignment: .leading, spacing: 12) {
                    Text("About")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textPrimary)

                    Text("Librelook helps reduce eye strain and promote healthy work habits through smart break reminders. Built with care for your wellbeing.")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.Colors.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(16)
                .background(Theme.Colors.cardColor)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                )

                // Credits Section
                VStack(alignment: .leading, spacing: 12) {
                    Text("Credits")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textPrimary)

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Developed by Christy Jacob")
                            .font(.system(size: 13))
                            .foregroundStyle(Theme.Colors.textPrimary)

                        Link("GitHub Repository", destination: URL(string: "https://github.com/christyjacob4/lookaway")!)
                            .font(.system(size: 13))
                    }
                }
                .padding(16)
                .background(Theme.Colors.cardColor)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                )
            }
            .padding(24)
        }
        .background(Theme.Colors.bgGradient.edgesIgnoringSafeArea(.all))
        .navigationTitle("About")
    }
}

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
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Auto Pause During Section
                VStack(alignment: .leading, spacing: 12) {
                    Text("Automatically pause Librelook during")
                        .font(.system(size: 13))
                        .foregroundStyle(Theme.Colors.textSecondary)

                    VStack(spacing: 0) {
                        SmartPauseRow(
                            icon: "headphones",
                            color: .purple,
                            title: "Meetings or Calls",
                            description: "Pauses breaks during calls and online meetings",
                            isOn: $smartPauseMeetings
                        )
                        Divider().padding(.leading, 56).background(Color.white.opacity(0.1))

                        SmartPauseRow(
                            icon: "video.fill",
                            color: .red,
                            title: "Video playback",
                            description: "Pauses breaks while any video is playing",
                            isOn: $smartPauseVideo
                        )
                        Divider().padding(.leading, 56).background(Color.white.opacity(0.1))

                        SmartPauseRow(
                            icon: "calendar",
                            color: .orange,
                            title: "Calendar Events",
                            description: "Pauses breaks when a calendar event is ongoing",
                            isOn: $smartPauseCalendar
                        )
                        Divider().padding(.leading, 56).background(Color.white.opacity(0.1))

                        SmartPauseRow(
                            icon: "moon.fill",
                            color: .indigo,
                            title: "Deep focus apps",
                            description: "Pauses breaks when your chosen apps are active",
                            isOn: $smartPauseFocus
                        )
                        Divider().padding(.leading, 56).background(Color.white.opacity(0.1))

                        SmartPauseRow(
                            icon: "gamecontroller.fill",
                            color: .green,
                            title: "Gaming",
                            description: "Pauses breaks while you play fullscreen games",
                            isOn: $smartPauseGaming
                        )
                        Divider().padding(.leading, 56).background(Color.white.opacity(0.1))

                        SmartPauseRow(
                            icon: "rectangle.on.rectangle.fill",
                            color: .blue,
                            title: "Screen recording or sharing",
                            description: "Pauses breaks when you're sharing or recording your screen",
                            isOn: $smartPauseScreenShare
                        )
                    }
                    .background(Theme.Colors.cardColor)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                    )
                }

                // Cooldown Section
                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        HStack(spacing: 6) {
                            Text("Cooldown after smart pause ends")
                                .font(.system(size: 13))
                                .foregroundStyle(Theme.Colors.textPrimary)
                            Image(systemName: "questionmark.circle")
                                .font(.system(size: 12))
                                .foregroundStyle(Theme.Colors.textSecondary)
                        }
                        Spacer()
                        Picker("", selection: $smartPauseCooldown) {
                            Text("1 minute").tag(1)
                            Text("2 minutes").tag(2)
                            Text("5 minutes").tag(5)
                        }
                        .labelsHidden()
                        .frame(width: 130)
                    }
                    .padding(16)
                    .background(Theme.Colors.cardColor)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                    )
                }

                // When Away Section
                VStack(alignment: .leading, spacing: 12) {
                    Text("When you're away")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textPrimary)

                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Text("Pause or resume Librelook when I step away")
                                .font(.system(size: 13))
                                .foregroundStyle(Theme.Colors.textPrimary)
                            Spacer()
                            Picker("", selection: $smartPauseAway) {
                                Text("Automatic").tag("Automatic")
                                Text("Always Pause").tag("Always Pause")
                                Text("Never").tag("Never")
                            }
                            .labelsHidden()
                            .frame(width: 130)
                        }

                        Text("When set to automatic, Librelook intelligently pauses or resumes timers when you step away based on your activity and settings.")
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.Colors.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(16)
                    .background(Theme.Colors.cardColor)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                    )
                }
            }
            .padding(24)
        }
        .background(Theme.Colors.bgGradient.edgesIgnoringSafeArea(.all))
        .navigationTitle("Smart Pause")
    }
}

struct SmartPauseRow: View {
    let icon: String
    let color: Color
    let title: String
    let description: String
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 18))
                .foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(color)
                .clipShape(Circle())

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Theme.Colors.textPrimary)
                Text(description)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.Colors.textSecondary)
            }

            Spacer()

            Button("Options...") {
                // Placeholder action
            }
            .buttonStyle(.borderless)
            .foregroundStyle(.secondary)
            .font(.system(size: 13))

            Toggle("", isOn: $isOn)
                .toggleStyle(.switch)
                .labelsHidden()
                                                .tint(Theme.Colors.primary)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
    }
}

struct AppearanceSettingsView: View {
    @AppStorage(StorageKeys.breakBackgroundType) private var backgroundType: String = "Gradient"
    @AppStorage(StorageKeys.breakBackgroundColor) private var backgroundColor: String = "blue"
    @AppStorage(StorageKeys.breakBackgroundOpacity) private var backgroundOpacity: Double = 0.8

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // Break Screen Background Section
                VStack(alignment: .leading, spacing: 12) {
                    Text("Break Screen Background")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textPrimary)

                    VStack(spacing: 0) {
                        HStack {
                            Text("Background Type")
                                .font(.system(size: 13))
                                .foregroundStyle(Theme.Colors.textPrimary)
                            Spacer()
                            Picker("", selection: $backgroundType) {
                                Text("Gradient").tag("Gradient")
                                Text("Solid Color").tag("Solid Color")
                                Text("Custom Image").tag("Custom Image")
                            }
                            .labelsHidden()
                            .frame(width: 150)
                        }
                        .padding(16)
                        .background(Theme.Colors.cardColor)

                        Divider()
                            .background(Color.white.opacity(0.1))

                        HStack {
                            Text("Color Theme")
                                .font(.system(size: 13))
                                .foregroundStyle(Theme.Colors.textPrimary)
                            Spacer()
                            Picker("", selection: $backgroundColor) {
                                Text("Blue").tag("blue")
                                Text("Green").tag("green")
                                Text("Orange").tag("orange")
                                Text("Purple").tag("purple")
                                Text("Red").tag("red")
                                Text("Black").tag("black")
                            }
                            .labelsHidden()
                            .frame(width: 150)
                        }
                        .padding(16)
                        .background(Theme.Colors.cardColor)

                        Divider()
                            .background(Color.white.opacity(0.1))

                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Text("Opacity")
                                    .font(.system(size: 13))
                                    .foregroundStyle(Theme.Colors.textPrimary)
                                Spacer()
                                Text("\(Int(backgroundOpacity * 100))%")
                                    .font(.system(size: 13, weight: .medium))
                                    .foregroundStyle(Theme.Colors.textSecondary)
                            }
                            Slider(value: $backgroundOpacity, in: 0.1...1.0, step: 0.1)
                                .tint(Color(hex: 0x5E5CE6))
                        }
                        .padding(16)
                        .background(Theme.Colors.cardColor)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                    )
                }

                // Custom Image Section
                if backgroundType == "Custom Image" {
                    VStack(alignment: .leading, spacing: 12) {
                        Button("Choose Image...") {
                            selectImage()
                        }
                        .buttonStyle(.bordered)

                        if let imagePath = UserDefaults.standard.string(forKey: StorageKeys.breakBackgroundImagePath) {
                            Text("Current: \(URL(fileURLWithPath: imagePath).lastPathComponent)")
                                .font(.system(size: 11))
                                .foregroundStyle(Theme.Colors.textSecondary)
                        }
                    }
                    .padding(16)
                    .background(Theme.Colors.cardColor)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                    )
                }
            }
            .padding(24)
        }
        .background(Theme.Colors.bgGradient.edgesIgnoringSafeArea(.all))
        .navigationTitle("Appearance")
    }

    private func selectImage() {
        let panel = NSOpenPanel()
        panel.allowsMultipleSelection = false
        panel.canChooseDirectories = false
        panel.canChooseFiles = true
        panel.allowedContentTypes = [.image]

        if panel.runModal() == .OK, let url = panel.url {
            UserDefaults.standard.set(url.path, forKey: StorageKeys.breakBackgroundImagePath)
        }
    }
}

struct KeyboardShortcutsSettingsView: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                VStack(alignment: .leading, spacing: 16) {
                    Text("Global Keyboard Shortcuts")
                        .font(.system(size: 16, weight: .semibold))

                    Text("These shortcuts work even when the app is in the background.")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)

                    VStack(spacing: 0) {
                        ShortcutRow(
                            action: "Pause/Resume Timer",
                            shortcut: "⌘⇧P"
                        )
                        Divider().padding(.leading, 16)

                        ShortcutRow(
                            action: "Skip Break",
                            shortcut: "⌘⇧S"
                        )
                        Divider().padding(.leading, 16)

                        ShortcutRow(
                            action: "Delay Break (+1 min)",
                            shortcut: "⌘⇧D"
                        )
                    }
                    .background(Theme.Colors.cardColor)
                    .cornerRadius(8)
                }
            }
            .padding(24)
        }
        .background(Theme.Colors.bgGradient.edgesIgnoringSafeArea(.all))
        .navigationTitle("Keyboard Shortcuts")
    }
}

struct ShortcutRow: View {
    let action: String
    let shortcut: String

    var body: some View {
        HStack {
            Text(action)
                .font(.system(size: 13))
                .foregroundStyle(Theme.Colors.textPrimary)
            Spacer()
            Text(shortcut)
                .font(.system(size: 13, design: .monospaced))
                .foregroundStyle(Theme.Colors.textSecondary)
                .padding(.horizontal, 8)
                .padding(.vertical, 4)
                .background(Theme.Colors.cardColor.opacity(0.5))
                .cornerRadius(4)
        }
        .padding(16)
    }
}
