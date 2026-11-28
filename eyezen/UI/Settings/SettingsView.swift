import SwiftUI
import UniformTypeIdentifiers
import UserNotifications

/// The settings sections, shown in the dashboard's sidebar once you open Settings.
enum SettingsPane: String, CaseIterable, Identifiable {
    case general, timer, breaks, smartPause, activity, pro, about
    var id: String { rawValue }

    var title: String {
        switch self {
        case .general: "General"
        case .timer: "Timer"
        case .breaks: "Breaks"
        case .smartPause: "Smart Pause"
        case .activity: "Activity"
        case .pro: "Eyezen Pro"
        case .about: "About"
        }
    }

    var symbol: String {
        switch self {
        case .general: "gearshape"
        case .timer: "timer"
        case .breaks: "leaf"
        case .smartPause: "pause.circle"
        case .activity: "chart.bar.xaxis"
        case .pro: "star.circle"
        case .about: "info.circle"
        }
    }
}

/// A settings pane in the dashboard's detail column: a large title like the other pages,
/// over the pane's form at a readable width.
struct SettingsPage: View {
    let pane: SettingsPane
    /// Side margin that keeps the form at a readable width while the scroll view (and its
    /// scroll bar) still spans the whole column.
    @State private var margin: CGFloat = 0

    private static let readableWidth: CGFloat = 720

    var body: some View {
        content
            .scrollContentBackground(.hidden)
            .scrollEdgeEffectStyle(.soft, for: .top)
            .contentMargins(.horizontal, margin, for: .scrollContent)
            .safeAreaInset(edge: .top, spacing: 0) {
                Text(pane.title)
                    .font(.system(size: 26, weight: .semibold))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, margin + 28)
                    .padding(.top, 20)
                    .padding(.bottom, 2)
            }
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width in
                margin = max(0, (width - Self.readableWidth) / 2)
            }
            // Each pane keeps its own scroll position and state.
            .id(pane)
    }

    @ViewBuilder
    private var content: some View {
        switch pane {
        case .general: GeneralPane()
        case .timer: TimerPane()
        case .breaks: BreaksPane()
        case .smartPause: SmartPausePane()
        case .activity: ActivityPane()
        case .pro: ProPane()
        case .about: AboutPane()
        }
    }
}

// MARK: - General

private struct GeneralPane: View {
    @Environment(AppModel.self) private var model
    @State private var notificationStatus: UNAuthorizationStatus = .notDetermined
    @State private var accessibility = Permissions.accessibilityGranted
    @State private var confirmReset = false

    var body: some View {
        @Bindable var prefs = model.prefs
        Form {
            Section {
                Toggle("Open Eyezen at login", isOn: $prefs.launchAtLogin)
            }

            Section {
                Picker("Show the time in", selection: $prefs.timerPlacement) {
                    ForEach(TimerPlacement.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
            } header: {
                Text("Timer")
            } footer: {
                Text(prefs.timerPlacement == .notch
                     ? "The time sits beside the notch, and the menu bar keeps just the ring. Without a notch display, or with the notch turned off below, the time moves back to the menu bar."
                     : "The time sits in the menu bar. The notch still opens Eyezen when you click it.")
            }

            Section {
                StepperRow(title: "Focus", value: $prefs.focusGoalMinutes, range: 30...600, step: 30) {
                    Format.duration(TimeInterval($0) * 60)
                }
                StepperRow(title: "Rest", value: $prefs.dailyBreakGoal, range: 2...40) { "\($0) breaks" }
                StepperRow(title: "Eyes", value: $prefs.eyesGoal, range: 1...30) { $0 == 1 ? "1 eye exercise" : "\($0) eye exercises" }
            } header: {
                ProSectionHeader(title: "Daily goals")
            } footer: {
                Text(prefs.proUnlocked
                     ? "Close all three rings each day: time focused, breaks taken, and guided eye exercises finished during breaks."
                     : "The break goal counts towards your day. The rings, with all three goals, come with Eyezen Pro.")
            }

            Section {
                Toggle("Show Eyezen in the notch", isOn: $prefs.notchIslandEnabled)
                Toggle("On displays without a notch, open it from the top edge", isOn: $prefs.notchIslandWithoutNotch)
                    .disabled(!prefs.notchIslandEnabled)
            } header: {
                Text("Notch")
            } footer: {
                Text("Point at the notch to see your timer and controls, even when the menu bar is too full for macOS to show Eyezen.")
            }

            Section {
                Toggle("Enable global shortcuts", isOn: $prefs.globalShortcutsEnabled)
                ForEach(AppModel.hotKeyDescriptions, id: \.keys) { item in
                    LabeledContent(item.title) {
                        Text(item.keys)
                            .font(.system(size: 12, design: .monospaced))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(.quaternary, in: RoundedRectangle(cornerRadius: 5))
                    }
                    .foregroundStyle(prefs.globalShortcutsEnabled ? .primary : .tertiary)
                }
            } header: {
                Text("Keyboard shortcuts")
            } footer: {
                Text("Eyezen also adds actions to the Shortcuts app: start focus, pause, take a break, skip, and get status.")
            }

            Section("Permissions") {
                PermissionRow(
                    title: "Notifications",
                    detail: "A heads-up before each break, with Snooze and Start now.",
                    granted: notificationStatus == .authorized || notificationStatus == .provisional,
                    action: notificationStatus == .notDetermined ? "Allow" : "Open Settings"
                ) {
                    if notificationStatus == .notDetermined {
                        Task {
                            await model.notifications.requestAuthorization()
                            await refresh()
                        }
                    } else {
                        Permissions.openNotificationSettings()
                    }
                }
                PermissionRow(
                    title: "Accessibility",
                    detail: "Window titles for activity insights, and pausing media during breaks.",
                    granted: accessibility,
                    action: "Grant…"
                ) {
                    Permissions.requestAccessibility()
                    Permissions.openAccessibilitySettings()
                }
            }

            Section {
                Button("Reset all settings…", role: .destructive) { confirmReset = true }
            } footer: {
                Text("Your statistics and activity history are kept.")
            }
        }
        .formStyle(.grouped)
        .confirmationDialog("Reset all settings to their defaults?", isPresented: $confirmReset) {
            Button("Reset", role: .destructive) { model.prefs.resetToDefaults() }
        }
        .task {
            while !Task.isCancelled {
                await refresh()
                try? await Task.sleep(for: .seconds(2))
            }
        }
    }

    private func refresh() async {
        notificationStatus = await model.notifications.authorizationStatus()
        accessibility = Permissions.accessibilityGranted
    }
}

struct PermissionRow: View {
    let title: String
    let detail: String
    let granted: Bool
    let action: String
    let perform: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: granted ? "checkmark.circle.fill" : "circle.dashed")
                .foregroundStyle(granted ? Theme.accent : .secondary)
                .font(.system(size: 15))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                Text(detail).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            if granted {
                Text("Allowed").font(.caption).foregroundStyle(.secondary)
            } else {
                Button(action, action: perform)
            }
        }
    }
}

// MARK: - Timer

private struct TimerPane: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        @Bindable var prefs = model.prefs
        Form {
            Section("Rhythm") {
                LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                    ForEach(FocusMode.allCases) { mode in
                        let locked = mode == .custom && !prefs.proUnlocked
                        ModeCard(mode: mode, selected: prefs.activeMode == mode, locked: locked) {
                            if locked { model.openSettings(.pro) } else { prefs.mode = mode }
                        }
                    }
                }
                .padding(.vertical, 4)
            }

            if prefs.mode == .custom && prefs.proUnlocked {
                Section("Custom rhythm") {
                    SliderRow(title: "Focus", value: $prefs.customFocusMinutes, range: 5...120, step: 5) {
                        "\(Int($0)) min"
                    }
                    SliderRow(title: "Break", value: $prefs.customBreakSeconds, range: 10...900, step: 10) {
                        Format.duration($0, showSeconds: true)
                    }
                    Toggle("Long breaks", isOn: $prefs.customLongBreaksEnabled)
                    if prefs.customLongBreaksEnabled {
                        StepperRow(title: "After every", value: $prefs.customLongBreakEvery, range: 2...8) { "\($0) focus sessions" }
                        SliderRow(title: "Long break", value: $prefs.customLongBreakMinutes, range: 2...30, step: 1) {
                            "\(Int($0)) min"
                        }
                    }
                }
            } else {
                Section {
                    let config = prefs.timerConfig
                    LabeledContent("Focus", value: Format.duration(config.focus))
                    LabeledContent("Break", value: Format.duration(config.shortBreak, showSeconds: true))
                    if let long = config.longBreak {
                        LabeledContent("Long break", value: "\(Format.duration(long)) after every \(config.longBreakEvery) sessions")
                    }
                } footer: {
                    Text(prefs.mode.blurb)
                }
            }

            Section {
                Picker("Heads-up before a break", selection: $prefs.preBreakWarningSeconds) {
                    Text("Off").tag(0)
                    Text("15 seconds").tag(15)
                    Text("30 seconds").tag(30)
                    Text("1 minute").tag(60)
                    Text("2 minutes").tag(120)
                }
                Picker("Snooze length", selection: $prefs.snoozeMinutes) {
                    ForEach([1, 2, 5, 10, 15], id: \.self) { Text("\($0) min").tag($0) }
                }
                StepperRow(title: "Snoozes per break", value: $prefs.snoozeLimit, range: 0...5) { $0 == 0 ? "None" : "\($0)" }
            } header: {
                Text("Reminders")
            } footer: {
                Text("The heads-up arrives as a notification with Start now and Snooze buttons.")
            }
        }
        .formStyle(.grouped)
    }
}

struct ModeCard: View {
    let mode: FocusMode
    let selected: Bool
    /// Custom needs Eyezen Pro once the free week is over.
    var locked = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Image(systemName: mode.symbol)
                        .foregroundStyle(selected ? Theme.accent : .secondary)
                    Text(mode.title).font(.system(size: 13, weight: .semibold))
                    Spacer()
                    if locked {
                        Label("Pro", systemImage: "lock.fill")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(Theme.accent)
                    } else if let config = TimerConfig.preset(mode) {
                        Text(config.shortLabel).font(.system(size: 11)).foregroundStyle(.secondary).monospacedDigit()
                    }
                }
                Text(mode.blurb)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 86, alignment: .topLeading)
            .background(selected ? Theme.accent.opacity(0.1) : Color.primary.opacity(0.03),
                        in: RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(selected ? Theme.accent : Theme.cardStroke, lineWidth: selected ? 1.5 : 1)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

struct StepperRow: View {
    let title: String
    @Binding var value: Int
    let range: ClosedRange<Int>
    var step = 1
    let format: (Int) -> String

    var body: some View {
        LabeledContent(title) {
            HStack(spacing: 8) {
                Text(format(value)).foregroundStyle(.secondary).monospacedDigit()
                Stepper(title, value: $value, in: range, step: step).labelsHidden()
            }
        }
    }
}

struct SliderRow: View {
    let title: String
    @Binding var value: Double
    let range: ClosedRange<Double>
    let step: Double
    let format: (Double) -> String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            LabeledContent(title, value: format(value))
            Slider(value: $value, in: range, step: step)
        }
    }
}

// MARK: - About

private struct AboutPane: View {
    private var version: String {
        let short = Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1"
        return "Version \(short) (\(build))"
    }

    var body: some View {
        Form {
            Section {
                VStack(spacing: 10) {
                    Image(nsImage: NSApp.applicationIconImage)
                        .resizable()
                        .frame(width: 88, height: 88)
                    Text("Eyezen").font(.system(size: 22, weight: .semibold))
                    Text(version).foregroundStyle(.secondary)
                    Text("Focus deeply. Rest your eyes.")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
            }

            Section("Privacy") {
                Label("Everything you record stays on your Mac. No accounts, no analytics.",
                      systemImage: "lock.shield")
                Label("Eyezen only goes online to check an Eyezen Pro license key with Dodo Payments.",
                      systemImage: "network")
                Label("Activity is stored locally with SwiftData and can be deleted any time.",
                      systemImage: "externaldrive")
            }

            Section("Research behind the exercises") {
                ForEach(Array(Set(ExerciseLibrary.all.flatMap(\.citations))).sorted { $0.label < $1.label }, id: \.self) {
                    Link($0.label, destination: $0.url)
                }
            }

            Section {
                Link("eyezen.dev", destination: URL(string: "https://eyezen.dev")!)
                Link("Report an issue", destination: URL(string: "https://github.com/christyjacob4/eyezen-releases/issues")!)
            } footer: {
                Text("Free to use, with Eyezen Pro for more.")
            }
        }
        .formStyle(.grouped)
    }
}

// MARK: - Helpers

enum AppPicker {
    /// Lets the user choose an app and returns its bundle identifier.
    static func chooseApp() -> String? {
        let panel = NSOpenPanel()
        panel.directoryURL = URL(fileURLWithPath: "/Applications")
        panel.allowedContentTypes = [.application]
        panel.allowsMultipleSelection = false
        panel.prompt = "Choose"
        guard panel.runModal() == .OK, let url = panel.url else { return nil }
        return Bundle(url: url)?.bundleIdentifier
    }

    static func name(for bundleID: String) -> String {
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return bundleID }
        return FileManager.default.displayName(atPath: url.path).replacingOccurrences(of: ".app", with: "")
    }
}

struct AppListEditor: View {
    @Binding var bundleIDs: [String]
    let addTitle: String

    var body: some View {
        ForEach(bundleIDs, id: \.self) { id in
            HStack(spacing: 8) {
                AppIcon(bundleID: id, size: 18)
                Text(AppPicker.name(for: id))
                Spacer()
                Button {
                    bundleIDs.removeAll { $0 == id }
                } label: {
                    Image(systemName: "minus.circle.fill").foregroundStyle(.secondary)
                }
                .buttonStyle(.plain)
                .help("Remove")
            }
        }
        Button(addTitle) {
            if let id = AppPicker.chooseApp(), !bundleIDs.contains(id) { bundleIDs.append(id) }
        }
    }
}
