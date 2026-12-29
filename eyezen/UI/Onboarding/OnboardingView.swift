import SwiftUI
import UserNotifications

enum OnboardingStep: Int, CaseIterable {
    case welcome, menuBar, rhythm, tryBreak, smartPause, permissions, ready
}

/// First-run setup: one idea per screen, a big visual on top, one clear action.
struct OnboardingView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismissWindow) private var dismissWindow
    @State private var step: OnboardingStep
    @State private var forward = true

    init(step: OnboardingStep = .welcome) {
        _step = State(initialValue: step)
    }

    var body: some View {
        ZStack {
            AuroraBackground(intensity: step == .welcome || step == .ready ? 1.2 : 0.8)
                .animation(.smooth(duration: 0.8), value: step)

            Group {
                switch step {
                case .welcome: WelcomeStep { go(to: .menuBar) }
                case .menuBar: MenuBarStep()
                case .rhythm: RhythmStep()
                case .tryBreak: TryBreakStep()
                case .smartPause: SmartPauseStep()
                case .permissions: PermissionsStep()
                case .ready: ReadyStep()
                }
            }
            .padding(.bottom, step == .welcome ? 0 : 64)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .transition(.asymmetric(
                insertion: .opacity.combined(with: .offset(x: forward ? 40 : -40)),
                removal: .opacity.combined(with: .offset(x: forward ? -40 : 40))
            ))
            .id(step)

            if step != .welcome {
                VStack { Spacer(); bottomBar }
                    .transition(.opacity)
            }
        }
        .frame(width: 780, height: 560)
    }

    // MARK: Navigation

    private func go(to next: OnboardingStep) {
        forward = next.rawValue > step.rawValue
        withAnimation(.smooth(duration: 0.45)) { step = next }
    }

    private func finish(openDashboard: Bool = false) {
        model.completeOnboarding()
        dismissWindow(id: WindowID.onboarding)
        if model.engine.phase == .idle { model.engine.start() }
        if openDashboard { model.openDashboard() }
    }

    private var bottomBar: some View {
        HStack(spacing: 12) {
            Button {
                if let previous = OnboardingStep(rawValue: step.rawValue - 1) { go(to: previous) }
            } label: {
                Label("Back", systemImage: "chevron.left")
                    .font(.system(size: 13, weight: .medium))
            }
            .buttonStyle(.plain)
            .foregroundStyle(.secondary)
            .keyboardShortcut(.leftArrow, modifiers: [])

            Spacer()

            if step == .ready {
                Button("Open Dashboard") { finish(openDashboard: true) }
                    .buttonStyle(QuietButtonStyle())
                OnboardingPrimaryButton(title: "Start Focusing") { finish() }
            } else {
                OnboardingPrimaryButton(title: "Continue") {
                    if let next = OnboardingStep(rawValue: step.rawValue + 1) { go(to: next) }
                }
            }
        }
        .padding(.horizontal, 28)
        .frame(height: 64)
        // In the middle of the window whatever the buttons' widths; the last screen has two
        // buttons and nothing left to count.
        .overlay { if step != .ready { dots.transition(.opacity) } }
        .background(alignment: .top) {
            Rectangle().fill(Color.primary.opacity(0.08)).frame(height: 1)
        }
        .background(Color.primary.opacity(0.025))
    }

    private var dots: some View {
        HStack(spacing: 6) {
            ForEach(OnboardingStep.allCases.dropFirst(), id: \.self) { s in
                Capsule()
                    .fill(s == step ? Theme.accent : Color.primary.opacity(s.rawValue < step.rawValue ? 0.35 : 0.14))
                    .frame(width: s == step ? 20 : 6, height: 6)
            }
        }
        .animation(.smooth, value: step)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Step \(step.rawValue) of \(OnboardingStep.allCases.count - 1)")
    }
}

// MARK: - Layout

/// The shared layout: a visual on top, then a title and a line of explanation.
private struct StepLayout<Hero: View, Footer: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder var hero: Hero
    @ViewBuilder var footer: Footer

    var body: some View {
        VStack(spacing: 0) {
            hero
                .frame(height: 270)
                .frame(maxWidth: .infinity)
                .padding(.top, 36)
            VStack(spacing: 10) {
                Text(title)
                    .font(.system(size: 30, weight: .semibold))
                    .tracking(-0.4)
                Text(subtitle)
                    .font(.system(size: 14))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(2)
                    .frame(maxWidth: 500)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(.top, 18)
            footer.padding(.top, 16)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 40)
    }
}

extension StepLayout where Footer == EmptyView {
    init(title: String, subtitle: String, @ViewBuilder hero: () -> Hero) {
        self.init(title: title, subtitle: subtitle, hero: hero, footer: { EmptyView() })
    }
}

// MARK: - Welcome

private struct WelcomeStep: View {
    let begin: () -> Void
    @State private var appeared = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 20)
            GlowingAppIcon(size: 128)
                .scaleEffect(appeared ? 1 : 0.85)
                .opacity(appeared ? 1 : 0)
            VStack(spacing: 12) {
                Text("Welcome to Eyezen")
                    .font(.system(size: 38, weight: .semibold))
                    .tracking(-0.6)
                Text("Calm reminders to rest your eyes, a focus timer that knows when to wait,\nand a private record of where your day went.")
                    .font(.system(size: 15))
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
            }
            .offset(y: appeared ? 0 : 12)
            .opacity(appeared ? 1 : 0)
            .padding(.top, 4)

            OnboardingPrimaryButton(title: "Begin Setup", width: 180, action: begin)
                .padding(.top, 34)
                .opacity(appeared ? 1 : 0)
            Text("Takes about a minute")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .padding(.top, 12)
                .opacity(appeared ? 1 : 0)
            Spacer(minLength: 20)
        }
        .onAppear { withAnimation(.smooth(duration: 0.9).delay(0.1)) { appeared = true } }
    }
}

// MARK: - Menu bar

private struct MenuBarStep: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        StepLayout(
            title: "Eyezen lives in your menu bar",
            subtitle: "Click the eye to see your timer, pause, or take a break early. Or use the shortcuts from anywhere."
        ) {
            VStack(spacing: 26) {
                MenuBarMock()
                HStack(spacing: 28) {
                    shortcut(["⌃", "⌥", "⌘", "P"], "Pause or resume")
                    shortcut(["⌃", "⌥", "⌘", "B"], "Break now")
                }
            }
        } footer: {
            VStack(spacing: 6) {
                Button {
                    Permissions.openMenuBarSettings()
                } label: {
                    Text("Don't see it? macOS may be hiding it. **Open Menu Bar Settings**")
                        .font(.system(size: 12))
                }
                .buttonStyle(.plain)
                .foregroundStyle(.secondary)
            }
        }
    }

    private func shortcut(_ keys: [String], _ title: String) -> some View {
        VStack(spacing: 8) {
            KeyCombo(keys: keys, size: 14)
            Text(title).font(.system(size: 12)).foregroundStyle(.secondary)
        }
    }
}

/// A miniature menu bar with Eyezen's eye pressed and its panel open beneath it.
private struct MenuBarMock: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulse = false

    var body: some View {
        VStack(alignment: .trailing, spacing: 6) {
            HStack(spacing: 16) {
                Image(systemName: "apple.logo").font(.system(size: 13))
                Text("Xcode").font(.system(size: 12, weight: .semibold))
                Text("File").font(.system(size: 12))
                Text("Edit").font(.system(size: 12))
                Spacer()
                StatusItemLabel(pose: .make(phase: .focus, paused: false, remaining: 744, duration: 1200), time: "12:24")
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .background(Color.primary.opacity(0.12), in: Capsule())
                    .overlay(
                        Capsule()
                            .strokeBorder(Theme.accent.opacity(pulse ? 0 : 0.7), lineWidth: 1.5)
                            .scaleEffect(pulse ? 1.35 : 1)
                    )
                Image(systemName: "wifi").font(.system(size: 12))
                Image(systemName: "battery.75percent").font(.system(size: 13))
                Image(systemName: "switch.2").font(.system(size: 12))
                Text("Sun 22 Nov  9:41").font(.system(size: 12))
            }
            .padding(.horizontal, 14)
            .frame(height: 28)
            .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 9, style: .continuous))

            // Dropping from the eye, as the real panel does.
            PanelMock()
                .padding(.trailing, 24)
        }
        .frame(width: 600)
        .foregroundStyle(.primary.opacity(0.85))
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeOut(duration: 1.6).repeatForever(autoreverses: false)) { pulse = true }
        }
    }
}

/// The top of the menu bar panel: the timer on its green card.
private struct PanelMock: View {
    private let card = RoundedRectangle(cornerRadius: 12, style: .continuous)

    var body: some View {
        VStack(spacing: 9) {
            HStack(spacing: 11) {
                ZStack {
                    ProgressRing(progress: 0.62, lineWidth: 4.5)
                    Text("12:24").font(Theme.countdown(12.5))
                }
                .frame(width: 52, height: 52)
                VStack(alignment: .leading, spacing: 3) {
                    Label("Focusing", systemImage: "eye")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(Theme.accent)
                    Text("Break at 9:53").font(.system(size: 13, weight: .semibold))
                }
                Spacer(minLength: 0)
            }
            HStack(spacing: 6) {
                mini("Pause", symbol: "pause.fill")
                mini("Break now", symbol: "leaf.fill", prominent: true)
                mini("+5m")
            }
        }
        .padding(10)
        .background(Theme.accent.opacity(0.09), in: card)
        .overlay(card.strokeBorder(Theme.accent.opacity(0.18), lineWidth: 1))
        .padding(9)
        .frame(width: 276)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityHidden(true)
    }

    private func mini(_ title: String, symbol: String? = nil, prominent: Bool = false) -> some View {
        HStack(spacing: 4) {
            if let symbol { Image(systemName: symbol).font(.system(size: 8.5)) }
            Text(title).fixedSize()
        }
        .font(.system(size: 10, weight: .medium))
        .foregroundStyle(prominent ? AnyShapeStyle(.white) : AnyShapeStyle(.primary))
        .padding(.horizontal, 9)
        .frame(height: 22)
        .frame(maxWidth: symbol == nil ? nil : .infinity)
        .background(prominent ? AnyShapeStyle(Color(hex: 0x15803D)) : AnyShapeStyle(Color.primary.opacity(0.07)), in: Capsule())
    }
}

// MARK: - Rhythm

private struct RhythmStep: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        StepLayout(
            title: "Choose your rhythm",
            subtitle: "Switch any time from the menu bar, or let a macOS Focus switch it for you."
        ) {
            HStack(spacing: 14) {
                ForEach([FocusMode.eyeCare, .pomodoro, .deepWork]) { mode in
                    RhythmCard(mode: mode, selected: model.prefs.mode == mode) {
                        withAnimation(.smooth) { model.setMode(mode) }
                    }
                }
            }
            .padding(.top, 20)
        }
    }
}

private struct RhythmCard: View {
    let mode: FocusMode
    let selected: Bool
    let action: () -> Void

    private var config: TimerConfig { TimerConfig.preset(mode)! }

    private var tagline: String {
        switch mode {
        case .eyeCare: "The 20-20-20 rule, plus a longer rest every hour. Best for your eyes."
        case .pomodoro: "Classic sprints with short breaks and a long one every four rounds."
        case .deepWork: "Long stretches for deep work, with real breaks in between."
        case .custom: ""
        }
    }

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Image(systemName: mode.symbol)
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(selected ? .white : Theme.accent)
                        .frame(width: 34, height: 34)
                        .background(selected ? Theme.accent : Theme.accent.opacity(0.14), in: Circle())
                    Spacer()
                    Image(systemName: selected ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 18))
                        .foregroundStyle(selected ? Theme.accent : Color.primary.opacity(0.2))
                }
                VStack(alignment: .leading, spacing: 3) {
                    Text(mode.title).font(.system(size: 16, weight: .semibold))
                    Text(config.shortLabel).font(.system(size: 12, weight: .medium)).foregroundStyle(.secondary).monospacedDigit()
                }
                RhythmTimeline(config: config, highlighted: selected)
                Text(tagline)
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .padding(16)
            .frame(width: 214, height: 206, alignment: .topLeading)
            .glassEffect(.regular.tint(selected ? Theme.accent.opacity(0.12) : .clear),
                         in: RoundedRectangle(cornerRadius: 18, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .strokeBorder(selected ? Theme.accent : Color.primary.opacity(0.08), lineWidth: selected ? 1.5 : 1)
            )
            .scaleEffect(selected ? 1.02 : 1)
            .contentShape(RoundedRectangle(cornerRadius: 18))
        }
        .buttonStyle(.plain)
    }
}

/// One hour of the rhythm: focus blocks with breaks between them.
private struct RhythmTimeline: View {
    let config: TimerConfig
    let highlighted: Bool

    var body: some View {
        GeometryReader { geo in
            let blocks = segments()
            let total = blocks.reduce(0) { $0 + $1.length }
            HStack(spacing: 2) {
                ForEach(Array(blocks.enumerated()), id: \.offset) { _, block in
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(block.isBreak ? Theme.accent : Theme.accent.opacity(highlighted ? 0.32 : 0.2))
                        .frame(width: max(3, (geo.size.width - CGFloat(blocks.count - 1) * 2) * block.length / total))
                }
            }
        }
        .frame(height: 10)
    }

    private func segments() -> [(length: Double, isBreak: Bool)] {
        var result: [(Double, Bool)] = []
        var elapsed = 0.0
        var cycle = 0
        while elapsed < 3600 {
            result.append((config.focus, false))
            elapsed += config.focus
            cycle += 1
            let isLong = config.longBreak != nil && cycle % config.longBreakEvery == 0
            let rest = isLong ? config.longBreak! : config.shortBreak
            result.append((max(rest, 60), true))
            elapsed += rest
        }
        return result.map { (length: $0.0, isBreak: $0.1) }
    }
}

// MARK: - Try a break

private struct TryBreakStep: View {
    @State private var startedAt: Date?
    @State private var finished = false
    private let duration: TimeInterval = 20

    var body: some View {
        StepLayout(
            title: finished ? "That's all a break takes" : "A break takes 20 seconds",
            subtitle: "When it's time, Eyezen softly covers your screens and guides you. Look at something about 20 feet (6 m) away and let your eyes relax."
        ) {
            VStack(spacing: 18) {
                TimelineView(.animation(minimumInterval: 1 / 30, paused: startedAt == nil)) { context in
                    let elapsed = startedAt.map { context.date.timeIntervalSince($0) } ?? 0
                    let progress = min(1, elapsed / duration)
                    // The break screen in miniature: the far view in ink, inside an ensō
                    // that paints itself over the 20 seconds.
                    ZStack {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(RadialGradient(colors: BreakBackdropView.colors(for: .paper), center: UnitPoint(x: 0.5, y: 0.4),
                                                 startRadius: 0, endRadius: 240))
                        if finished {
                            // The circle the break painted, whole, with nothing left inside but the tick.
                            FinishedEnso()
                                .padding(.vertical, 5)
                                .transition(.opacity)
                            Image(systemName: "checkmark")
                                .font(.system(size: 30, weight: .medium))
                                .foregroundStyle(Ink.jade)
                                .transition(.scale(scale: 0.8).combined(with: .opacity))
                        } else {
                            ExerciseGuideView(style: .distance,
                                              elapsed: startedAt == nil ? 6 : elapsed,
                                              duration: startedAt == nil ? .greatestFiniteMagnitude : duration)
                                .padding(10)
                                .transition(.opacity)
                        }
                    }
                    .frame(width: 308, height: 220)
                    .environment(\.colorScheme, .dark)
                    .onChange(of: progress >= 1) { _, done in
                        if done, !finished {
                            withAnimation(.smooth) { finished = true; startedAt = nil }
                        }
                    }
                }
                .shadow(color: .black.opacity(0.25), radius: 24, y: 10)

                ZStack {
                    if let startedAt {
                        TimelineView(.periodic(from: startedAt, by: 1)) { context in
                            let left = max(0, Int(ceil(duration - context.date.timeIntervalSince(startedAt))))
                            // The break screen's own words for the time left.
                            Text(left == 1 ? "1 second left" : "\(left) seconds left")
                                .font(.system(size: 13, weight: .medium))
                                .monospacedDigit()
                                .foregroundStyle(.secondary)
                        }
                    } else {
                        Button {
                            withAnimation(.smooth) {
                                finished = false
                                startedAt = .now
                            }
                        } label: {
                            Label(finished ? "Try again" : "Try it now",
                                  systemImage: finished ? "arrow.counterclockwise" : "play.fill")
                        }
                        .buttonStyle(QuietButtonStyle(height: 34))
                    }
                }
                .frame(height: 34)
            }
        }
        .onAppear {
            #if DEBUG
            if UserDefaults.standard.bool(forKey: "EyezenOnboardingTry") {
                startedAt = Date.now.addingTimeInterval(-7)
            }
            #endif
        }
    }
}

// MARK: - Smart pause

private struct SmartPauseStep: View {
    @State private var shown = 0

    private let conditions: [(symbol: String, title: String, detail: String)] = [
        ("video.fill", "Calls", "Camera or mic in use"),
        ("gamecontroller.fill", "Games", "Any game in front"),
        ("moon.zzz.fill", "Away", "Counts as a break"),
        ("lock.fill", "Screen off", "Locked or asleep"),
        ("moon.fill", "Focus", "Per-Focus filters"),
        ("calendar", "Schedule", "Working hours only"),
    ]

    var body: some View {
        StepLayout(
            title: "Breaks wait when they should",
            subtitle: "Eyezen holds your timer during calls and games. Step away long enough and it counts as a break, so you start fresh."
        ) {
            LazyVGrid(columns: Array(repeating: GridItem(.fixed(200), spacing: 12), count: 3), spacing: 12) {
                ForEach(Array(conditions.enumerated()), id: \.offset) { index, item in
                    HStack(spacing: 11) {
                        Image(systemName: item.symbol)
                            .font(.system(size: 14, weight: .medium))
                            .foregroundStyle(Theme.accent)
                            .frame(width: 34, height: 34)
                            .background(Theme.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.title).font(.system(size: 13, weight: .semibold))
                            Text(item.detail).font(.system(size: 11)).foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(12)
                    .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                    .opacity(index < shown ? 1 : 0)
                    .offset(y: index < shown ? 0 : 10)
                }
            }
        } footer: {
            Button {
                Permissions.openFocusSettings()
            } label: {
                Label("Set up Focus filters in System Settings", systemImage: "moon.circle")
                    .font(.system(size: 12, weight: .medium))
            }
            .buttonStyle(QuietButtonStyle(height: 30))
        }
        .task {
            for i in 1...conditions.count {
                withAnimation(.smooth(duration: 0.4)) { shown = i }
                try? await Task.sleep(for: .milliseconds(70))
            }
        }
    }
}

// MARK: - Permissions

private struct PermissionsStep: View {
    @Environment(AppModel.self) private var model
    @State private var notificationStatus: UNAuthorizationStatus = .notDetermined
    @State private var accessibility = Permissions.accessibilityGranted

    var body: some View {
        @Bindable var prefs = model.prefs
        StepLayout(
            title: "A few permissions",
            subtitle: "All optional. Eyezen works without them, and each one unlocks a little more."
        ) {
            VStack(spacing: 10) {
                OnboardingPermissionRow(
                    symbol: "bell.badge.fill", tint: Color(hex: 0xF43F5E), title: "Notifications",
                    detail: "A heads-up before each break, with Start now and Snooze.",
                    granted: notificationStatus == .authorized || notificationStatus == .provisional,
                    buttonTitle: notificationStatus == .denied ? "Open Settings" : "Allow"
                ) {
                    if notificationStatus == .denied {
                        Permissions.openNotificationSettings()
                    } else {
                        Task {
                            _ = await model.notifications.requestAuthorization()
                            notificationStatus = await model.notifications.authorizationStatus()
                        }
                    }
                }
                OnboardingPermissionRow(
                    symbol: "accessibility", tint: Color(hex: 0x3B82F6), title: "Accessibility",
                    detail: "Window titles for your activity timeline, and pausing music during breaks.",
                    granted: accessibility, buttonTitle: "Grant Access"
                ) {
                    Permissions.requestAccessibility()
                    Permissions.openAccessibilitySettings()
                }
                HStack(spacing: 14) {
                    PermissionIcon(symbol: "power", tint: Color(hex: 0x16A34A))
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Open at login").font(.system(size: 13, weight: .semibold))
                        Text("Start Eyezen quietly when you log in.").font(.system(size: 12)).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Toggle("Open at login", isOn: $prefs.launchAtLogin)
                        .toggleStyle(.switch)
                        .labelsHidden()
                        .tint(Theme.accent)
                }
                .padding(14)
                .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            }
            .frame(width: 540)
            .padding(.top, 30)
        } footer: {
            Label("Everything stays on this Mac. No account, no analytics.", systemImage: "lock.fill")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
        }
        .task {
            while !Task.isCancelled {
                notificationStatus = await model.notifications.authorizationStatus()
                accessibility = Permissions.accessibilityGranted
                try? await Task.sleep(for: .seconds(1))
            }
        }
    }
}

private struct PermissionIcon: View {
    let symbol: String
    let tint: Color

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 15, weight: .semibold))
            .foregroundStyle(.white)
            .frame(width: 36, height: 36)
            .background(LinearGradient(colors: [tint.opacity(0.85), tint], startPoint: .top, endPoint: .bottom),
                        in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

private struct OnboardingPermissionRow: View {
    let symbol: String
    let tint: Color
    let title: String
    let detail: String
    let granted: Bool
    let buttonTitle: String
    let action: () -> Void

    var body: some View {
        HStack(spacing: 14) {
            PermissionIcon(symbol: symbol, tint: tint)
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 13, weight: .semibold))
                Text(detail).font(.system(size: 12)).foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 12)
            if granted {
                Label("Granted", systemImage: "checkmark.circle.fill")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.accent)
                    .transition(.scale.combined(with: .opacity))
            } else {
                Button(buttonTitle, action: action)
                    .buttonStyle(QuietButtonStyle(height: 30))
            }
        }
        .padding(14)
        .glassEffect(.regular, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
        .animation(.smooth, value: granted)
    }
}

// MARK: - Ready

private struct ReadyStep: View {
    @Environment(AppModel.self) private var model
    @State private var burst = false

    var body: some View {
        StepLayout(
            title: "You're all set",
            subtitle: "Your first break is in \(Int(model.prefs.timerConfig.focus / 60)) minutes. Eyezen will be waiting in the menu bar."
        ) {
            ZStack {
                ForEach(0..<14) { i in
                    let angle = Double(i) / 14 * 2 * .pi
                    Circle()
                        .fill(i.isMultiple(of: 3) ? Theme.calm : Theme.accent)
                        .frame(width: i.isMultiple(of: 2) ? 7 : 5)
                        .offset(x: cos(angle) * (burst ? 128 : 40), y: sin(angle) * (burst ? 118 : 36))
                        .opacity(burst ? 0.85 : 0)
                }
                GlowingAppIcon(size: 112)
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 34))
                    .symbolRenderingMode(.palette)
                    .foregroundStyle(.white, Theme.accent)
                    .background(Circle().fill(.background).padding(3))
                    .offset(x: 44, y: 44)
                    .scaleEffect(burst ? 1 : 0.2)
                    .opacity(burst ? 1 : 0)
            }
        } footer: {
            Grid(alignment: .leading, horizontalSpacing: 14, verticalSpacing: 10) {
                GridRow {
                    hint(["⌃", "⌥", "⌘", "P"], "Pause or resume")
                    hint(["⌃", "⌥", "⌘", "B"], "Take a break now")
                }
                GridRow {
                    hint(["⌃", "⌥", "⌘", "N"], "Snooze the next break")
                    hint(["⌃", "⌥", "⌘", "D"], "Open the dashboard")
                }
            }
        }
        .onAppear { withAnimation(.spring(duration: 0.9, bounce: 0.35).delay(0.15)) { burst = true } }
    }

    private func hint(_ keys: [String], _ title: String) -> some View {
        HStack(spacing: 10) {
            KeyCombo(keys: keys, size: 10)
            Text(title).font(.system(size: 12)).foregroundStyle(.secondary)
        }
        .frame(width: 250, alignment: .leading)
    }
}
