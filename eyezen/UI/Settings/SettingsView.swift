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
            .buttonStyle(FlatButtonStyle(kind: .quiet, height: 28))
            .scrollContentBackground(.hidden)
            .scrollEdgeEffectStyle(.soft, for: .top)
            .contentMargins(.horizontal, margin, for: .scrollContent)
            .safeAreaInset(edge: .top, spacing: 0) {
                Text(pane.title)
                    .title(46)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, margin + 28)
                    .padding(.top, 20)
                    .padding(.bottom, 6)
                    // The form scrolls behind the title, so it needs the page's own ground.
                    .background { Theme.ground.ignoresSafeArea(edges: .top) }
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
                Toggle("Show the time left", isOn: $prefs.menuBarShowsTime)
            } header: {
                Text("Menu bar")
            } footer: {
                Text("Eyezen sits beside the system icons, where it stays in view. Without the time, its mark still shows how long is left: the lines turn to dots as your break gets closer.")
                    .foregroundStyle(.soft)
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
                    .foregroundStyle(.soft)
            }

            Section {
                Toggle("Enable global shortcuts", isOn: $prefs.globalShortcutsEnabled)
                ForEach(AppModel.hotKeyDescriptions, id: \.keys) { item in
                    LabeledContent(item.title) {
                        Text(item.keys)
                            .font(.system(size: 12, design: .monospaced))
                            .padding(.horizontal, 7)
                            .padding(.vertical, 2)
                            .background(Theme.text.opacity(0.09), in: RoundedRectangle(cornerRadius: 5))
                    }
                    .foregroundStyle(QuietInk(strength: prefs.globalShortcutsEnabled ? 1 : 0.5))
                }
            } header: {
                Text("Keyboard shortcuts")
            } footer: {
                Text("Eyezen also adds actions to the Shortcuts app: start focus, pause, take a break, skip, and get status.")
                    .foregroundStyle(.soft)
            }

            Section("Permissions") {
                PermissionRow(
                    title: "Notifications",
                    detail: "To hear when you've earned an award.",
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
                    title: Permissions.accessibilityName,
                    detail: "Optional. Window titles in your activity, and pausing media during breaks.",
                    steps: Permissions.accessibilitySteps,
                    granted: accessibility,
                    action: Permissions.accessibilitySteps == nil ? "Grant…" : "Open Settings"
                ) {
                    Permissions.askForAccessibility()
                }
            }

            Section {
                Button("Reset all settings…", role: .destructive) { confirmReset = true }
            } footer: {
                Text("Your statistics and activity history are kept.")
                    .foregroundStyle(.soft)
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
    /// What to do in System Settings, when it isn't just a switch.
    var steps: String?
    let granted: Bool
    let action: String
    let perform: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: granted ? "checkmark.circle.fill" : "circle.dashed")
                .foregroundStyle(granted ? Theme.accent : Theme.quiet)
                .font(.system(size: 15))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                Text(detail).font(.caption).foregroundStyle(.soft)
                if let steps, !granted {
                    Text(steps).font(.caption).foregroundStyle(.soft)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer()
            if granted {
                Text("Allowed").font(.caption).foregroundStyle(.soft)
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
            // The rhythms are cards already, so they sit on the page as the heading of the section
            // below, not inside a section card of their own. That section holds the chosen rhythm's
            // numbers: sliders for your own, read-only for the others (described on their cards).
            Section {
                if prefs.mode == .custom && prefs.proUnlocked {
                    SliderRow(title: "Focus", value: $prefs.customFocusMinutes, range: 5...120, step: 5) {
                        "\(Int($0)) min"
                    }
                    SliderRow(title: "Break", value: $prefs.customBreakSeconds, range: Exercise.shortest...900, step: 10) {
                        Format.duration($0, showSeconds: true)
                    }
                    Toggle("Long breaks", isOn: $prefs.customLongBreaksEnabled)
                    if prefs.customLongBreaksEnabled {
                        StepperRow(title: "After every", value: $prefs.customLongBreakEvery, range: 2...8) { "\($0) focus sessions" }
                        SliderRow(title: "Long break", value: $prefs.customLongBreakMinutes, range: 2...30, step: 1) {
                            "\(Int($0)) min"
                        }
                    }
                } else {
                    let config = prefs.timerConfig
                    LabeledContent("Focus", value: Format.duration(config.focus))
                    LabeledContent("Break", value: Format.duration(config.shortBreak, showSeconds: true))
                    if let long = config.longBreak {
                        LabeledContent("Long break", value: "\(Format.duration(long)) after every \(config.longBreakEvery) sessions")
                    }
                }
            } header: {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Rhythm")
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
                        ForEach(FocusMode.allCases) { mode in
                            let locked = mode == .custom && !prefs.proUnlocked
                            ModeCard(mode: mode, selected: prefs.activeMode == mode, locked: locked,
                                     customConfig: TimerConfig(focus: prefs.customFocusMinutes * 60, shortBreak: max(Exercise.shortest, prefs.customBreakSeconds),
                                                               longBreak: nil, longBreakEvery: 4)) {
                                if locked { model.openSettings(.pro) } else { prefs.mode = mode }
                            }
                        }
                    }
                }
                .padding(.bottom, 4)
            }

            Section {
                Picker("Heads-up before a break", selection: $prefs.preBreakWarningSeconds) {
                    Text("Off").tag(0)
                    Text("15 seconds").tag(15)
                    Text("30 seconds").tag(30)
                    Text("1 minute").tag(60)
                    Text("2 minutes").tag(120)
                }
                if prefs.preBreakWarningSeconds > 0 {
                    LabeledContent("Its colours") {
                        HStack(spacing: 14) {
                            HeadsUpLookPicker(selection: $prefs.headsUpLook, theme: prefs.activeThemes.first ?? .free)
                            Button("Preview") { model.previewHeadsUp() }
                        }
                    }
                    .onChange(of: prefs.headsUpLook) { model.previewHeadsUp() }
                }
                Picker("Snooze length", selection: $prefs.snoozeMinutes) {
                    ForEach([1, 2, 5, 10, 15], id: \.self) { Text("\($0) min").tag($0) }
                }
                StepperRow(title: "Snoozes per break", value: $prefs.snoozeLimit, range: 0...5) { $0 == 0 ? "None" : "\($0)" }
            } header: {
                Text("Reminders")
            } footer: {
                Text("The heads-up is a small card at the top right of your screen, with Start now and Snooze.")
                    .foregroundStyle(.soft)
            }
        }
        .formStyle(.grouped)
    }
}

/// The heads-up's looks as round swatches.
private struct HeadsUpLookPicker: View {
    @Binding var selection: HeadsUpLook
    let theme: BreakTheme

    var body: some View {
        HStack(spacing: 9) {
            ForEach(HeadsUpLook.allCases) { look in
                Button { selection = look } label: {
                    swatch(look)
                        .frame(width: 20, height: 20)
                        .overlay { Circle().strokeBorder(Theme.text.opacity(0.22), lineWidth: 1) }
                        .padding(3)
                        .overlay { Circle().strokeBorder(selection == look ? Theme.text : .clear, lineWidth: 1.5) }
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .help(look.title)
                .accessibilityLabel(look.title)
                .accessibilityAddTraits(selection == look ? .isSelected : [])
            }
        }
    }

    @ViewBuilder
    private func swatch(_ look: HeadsUpLook) -> some View {
        if look == .scene {
            // Two scenes' colours, side by side.
            Circle().fill(LinearGradient(stops: [
                .init(color: ground(.sunset), location: 0.5), .init(color: ground(.pond), location: 0.5),
            ], startPoint: .topLeading, endPoint: .bottomTrailing))
        } else {
            Circle().fill(Color(hex: UInt(look.colors(for: theme).ground)))
        }
    }

    private func ground(_ theme: BreakTheme) -> Color { Color(hex: UInt(HeadsUpLook.scene.colors(for: theme).ground)) }
}

struct ModeCard: View {
    let mode: FocusMode
    let selected: Bool
    /// Custom needs Eyezen Pro once the free week is over.
    var locked = false
    /// Your own numbers, for the Custom card's picture.
    var customConfig: TimerConfig?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline) {
                    Text(mode.title).title(19)
                    Spacer()
                    if locked {
                        Label("Pro", systemImage: "lock.fill")
                            .font(.system(size: 10, weight: .semibold))
                    } else if let config = TimerConfig.preset(mode) {
                        Text(config.shortLabel).font(.system(size: 11)).foregroundStyle(.soft).monospacedDigit()
                    }
                }
                if let config = TimerConfig.preset(mode) ?? customConfig {
                    HourOfDots(config: config, work: selected ? Paint.ink : Paint.leaf, rest: selected ? Paint.cream : Theme.calm)
                }
                Text(mode.blurb)
                    .font(.system(size: 11.5))
                    .foregroundStyle(.soft)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 118, alignment: .topLeading)
            .modifier(Chosen(selected: selected))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// The chosen one of a set of cards takes the green block; the rest stay plain.
struct Chosen: ViewModifier {
    let selected: Bool

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
        if selected {
            content.onPaint().background(Paint.leaf, in: shape)
        } else {
            content.pageText().background(Theme.cardFill, in: shape)
        }
    }
}

/// An hour of a rhythm, a dot a minute: work, then rest. A break shorter than a minute marks the
/// minute it falls in.
struct HourOfDots: View {
    let config: TimerConfig
    var work: Color = Paint.leaf
    var rest: Color = Paint.sun

    var body: some View {
        Canvas { context, size in
            let pitch = size.width / 20
            var on = Path(), off = Path()
            for (minute, resting) in Self.minutes(config).enumerated() {
                let centre = CGPoint(x: (CGFloat(minute % 20) + 0.5) * pitch, y: (CGFloat(minute / 20) + 0.5) * size.height / 3)
                if resting { off.addDot(centre, pitch * 0.76) } else { on.addDot(centre, pitch * 0.76) }
            }
            context.fill(on, with: .color(work))
            context.fill(off, with: .color(rest))
        }
        .aspectRatio(20 / 3, contentMode: .fit)
        .accessibilityHidden(true)
    }

    /// For each of sixty minutes, whether it's rest.
    static func minutes(_ config: TimerConfig) -> [Bool] {
        var result: [Bool] = []
        var round = 0
        while result.count < 60 {
            round += 1
            let long = config.longBreak != nil && round % max(1, config.longBreakEvery) == 0
            let rest = (long ? config.longBreak! : config.shortBreak) / 60
            let work = max(1, Int((config.focus / 60).rounded()))
            if rest < 1 {
                result += Array(repeating: false, count: work - 1) + [true]
            } else {
                result += Array(repeating: false, count: work) + Array(repeating: true, count: Int(rest.rounded()))
            }
        }
        return Array(result.prefix(60))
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
                Text(format(value)).foregroundStyle(.soft).monospacedDigit()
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
    @Environment(AppModel.self) private var model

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
                    Text("Eyezen").title(34)
                    Text(version).foregroundStyle(.soft)
                    Text("Tells you when to look up.")
                        .foregroundStyle(.soft)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
            }

            Section("Privacy") {
                Label("Everything you record stays on your Mac. No accounts, no analytics.",
                      systemImage: "lock.shield")
                Label("Eyezen only goes online to check an Eyezen Pro license key with Dodo Payments, and to fetch a site's icon from that site.",
                      systemImage: "network")
                Label("Activity is stored locally with SwiftData and can be deleted any time.",
                      systemImage: "externaldrive")
            }

            Section("Research behind the exercises") {
                ForEach(Array(Set(ExerciseLibrary.all.flatMap(\.citations))).sorted { $0.label < $1.label }, id: \.self) {
                    Link($0.label, destination: $0.url).buttonStyle(.link).foregroundStyle(Theme.accent)
                }
            }

            Section {
                Button("Take the welcome tour") { model.openOnboarding() }.buttonStyle(.link).foregroundStyle(Theme.accent)
                Link("eyezen.dev", destination: URL(string: "https://eyezen.dev")!).buttonStyle(.link).foregroundStyle(Theme.accent)
                Link("Report an issue", destination: URL(string: "https://github.com/christyjacob4/eyezen-releases/issues")!).buttonStyle(.link).foregroundStyle(Theme.accent)
            } footer: {
                Text("Free to use, with Eyezen Pro for more.")
                    .foregroundStyle(.soft)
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
                    Image(systemName: "minus.circle.fill").foregroundStyle(.soft)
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
