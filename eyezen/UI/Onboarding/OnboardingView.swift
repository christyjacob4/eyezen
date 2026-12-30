import SwiftUI
import UserNotifications

enum OnboardingStep: Int, CaseIterable {
    case welcome, menuBar, rhythm, tryBreak, smartPause, permissions, ready

    var ground: SetupGround {
        switch self {
        case .welcome: .meadow(cat: true)
        case .tryBreak: .meadow(cat: false)
        case .menuBar, .rhythm, .smartPause, .permissions: .page
        case .ready: .leaf
        }
    }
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
            SetupBackground(ground: step.ground)
                .ignoresSafeArea()
                .id(step)
                .transition(.opacity)

            Group {
                switch step {
                case .welcome: WelcomeStep { go(to: .menuBar) }
                case .menuBar: MenuBarStep()
                case .rhythm: RhythmStep()
                case .tryBreak: TryBreakStep()
                case .smartPause: SmartPauseStep()
                case .permissions: PermissionsStep()
                case .ready: ReadyStep(finish: finish)
                }
            }
            .padding(.bottom, step == .welcome || step == .ready ? 0 : 64)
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
        .text(on: step.ground)
        .frame(width: 780, height: 560)
    }

    // MARK: Navigation

    private func go(to next: OnboardingStep) {
        forward = next.rawValue > step.rawValue
        withAnimation(.smooth(duration: 0.45)) { step = next }
    }

    private func finish(openDashboard: Bool) {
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
                    .padding(.horizontal, onGrass ? 12 : 0)
                    .frame(height: 40)
                    .background(onGrass ? Theme.ground : .clear, in: RoundedRectangle(cornerRadius: Theme.buttonRadius, style: .continuous))
            }
            .buttonStyle(.plain)
            .foregroundStyle(QuietInk(strength: 0.86))
            .keyboardShortcut(.leftArrow, modifiers: [])

            Spacer()

            if step != .ready {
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
    }

    /// Whether the bar sits over the grass, where bare text would be hard to read.
    private var onGrass: Bool { step == .tryBreak }

    private var dots: some View {
        HStack(spacing: 6) {
            ForEach(OnboardingStep.allCases.dropFirst(), id: \.self) { s in
                Circle()
                    .fill(Theme.text.opacity(s.rawValue <= step.rawValue ? 1 : 0.4))
                    .frame(width: s == step ? 11 : 6, height: s == step ? 11 : 6)
                    .frame(width: 12, height: 12)
            }
        }
        .padding(.horizontal, onGrass ? 14 : 0)
        .frame(height: 28)
        .background(onGrass ? Theme.ground : .clear, in: RoundedRectangle(cornerRadius: Theme.buttonRadius, style: .continuous))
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
                    .title(42)
                Text(subtitle)
                    .font(.system(size: 14.5))
                    .foregroundStyle(QuietInk(strength: 0.86))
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
            Text("Welcome to Eyezen")
                .title(64)
            Text("It tells you when to look up, knows when to wait,\nand keeps a private record of where your day went.")
                .font(.system(size: 15.5))
                .foregroundStyle(QuietInk(strength: 0.86))
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .padding(.top, 12)
            HStack(spacing: 14) {
                OnboardingPrimaryButton(title: "Begin setup", action: begin)
                Text("About a minute")
                    .font(.system(size: 13))
                    .foregroundStyle(QuietInk(strength: 0.86))
            }
            .padding(.top, 22)
            Spacer(minLength: 0)
        }
        .padding(.top, 50)
        .overlay(alignment: .bottomTrailing) {
            // What the cat is looking at: something far away, for twenty seconds.
            ZStack {
                DotRing(progress: 1, count: 20, dot: 4.4, lit: Theme.text)
                Circle().fill(Paint.sun).frame(width: 25, height: 25)
            }
            .frame(width: 58, height: 58)
            .padding(.trailing, 168)
            .padding(.bottom, 212)
        }
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 10)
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
            VStack(spacing: 16) {
                MenuBarMock()
                HStack(spacing: 34) {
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
                .foregroundStyle(.soft)
            }
        }
    }

    private func shortcut(_ keys: [String], _ title: String) -> some View {
        HStack(spacing: 11) {
            KeyCombo(keys: keys, size: 12)
            Text(title).font(.system(size: 13))
        }
    }
}

/// A miniature menu bar with Eyezen's eye pressed and its panel open beneath it.
private struct MenuBarMock: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pulse = false

    var body: some View {
        VStack(alignment: .trailing, spacing: 6) {
            HStack(spacing: 15) {
                Image(systemName: "apple.logo").font(.system(size: 13))
                Text("Xcode").font(.system(size: 12, weight: .semibold))
                Text("File").font(.system(size: 12))
                Text("Edit").font(.system(size: 12))
                Spacer()
                StatusItemLabel(pose: .make(phase: .focus, paused: false, remaining: 744, duration: 1200), time: "12:24")
                    .padding(.horizontal, 7)
                    .padding(.vertical, 4)
                    .foregroundStyle(Paint.ink)
                    .background(Paint.sun, in: RoundedRectangle(cornerRadius: 5, style: .continuous))
                    .scaleEffect(pulse ? 1.06 : 1)
                Image(systemName: "wifi").font(.system(size: 12))
                Image(systemName: "battery.75percent").font(.system(size: 13))
                Image(systemName: "switch.2").font(.system(size: 12))
                Text("Sun 22 Nov  9:41").font(.system(size: 12))
            }
            .padding(.horizontal, 14)
            .frame(height: 28)
            .onPaint()
            .background(Paint.cream, in: RoundedRectangle(cornerRadius: 6, style: .continuous))

            // Dropping from the eye, as the real panel does.
            PanelMock()
                .padding(.trailing, 24)
        }
        .padding(12)
        .frame(width: 620, height: 196, alignment: .top)
        .background(Paint.sky)
        .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) { pulse = true }
        }
    }
}

/// The top of the menu bar panel: the timer in dots on its green block.
private struct PanelMock: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack {
                Label("Focusing", systemImage: "eye").font(.system(size: 11, weight: .medium))
                Spacer()
                Text("Break at 9:53").font(.system(size: 11)).foregroundStyle(.soft)
            }
            DotClock(text: "12:24", pitch: 5.6)
            DotCountdown(remaining: 0.62, count: 20, perRow: 20, maxDot: 7)
            HStack(spacing: 6) {
                mini("Pause")
                mini("Break now", prominent: true)
                mini("+5m")
            }
        }
        .block(Paint.leaf, padding: 11)
        .padding(8)
        .frame(width: 262)
        .background(Paint.cream, in: RoundedRectangle(cornerRadius: 14, style: .continuous))
        .accessibilityHidden(true)
    }

    private func mini(_ title: String, prominent: Bool = false) -> some View {
        Text(title)
            .fixedSize()
            .font(.system(size: 10.5, weight: .medium))
            .foregroundStyle(prominent ? Paint.cream : Paint.ink)
            .frame(maxWidth: .infinity)
            .frame(height: 24)
            .background(prominent ? Paint.ink : Paint.ink.opacity(0.12), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
    }
}

// MARK: - Rhythm

private struct RhythmStep: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        StepLayout(
            title: "Choose your rhythm",
            subtitle: "Each picture is an hour, a dot a minute. Switch any time from the menu bar, or let a macOS Focus switch it for you."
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
            VStack(alignment: .leading, spacing: 13) {
                HourOfDots(config: config, work: selected ? Paint.ink : Paint.leaf, rest: selected ? Paint.cream : Theme.calm)
                VStack(alignment: .leading, spacing: 3) {
                    Text(mode.title).title(25)
                    Text(config.shortLabel).font(.system(size: 12.5)).foregroundStyle(.soft).monospacedDigit()
                }
                Text(tagline)
                    .font(.system(size: 12.5))
                    .foregroundStyle(.soft)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
            }
            .multilineTextAlignment(.leading)
            .padding(18)
            .frame(width: 222, height: 212, alignment: .topLeading)
            .modifier(Chosen(selected: selected))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Try a break

private struct TryBreakStep: View {
    @State private var startedAt: Date?
    @State private var finished = false
    @Environment(\.colorScheme) private var scheme
    private let duration: TimeInterval = 20

    var body: some View {
        StepLayout(
            title: finished ? "That's all a break takes" : "A break takes 20 seconds",
            subtitle: "When it's time, Eyezen softly covers your screens and guides you. Look at something about 20 feet (6 m) away and let your eyes relax."
        ) {
            VStack(spacing: 12) {
                TimelineView(.animation(minimumInterval: 1 / 30, paused: startedAt == nil)) { context in
                    let elapsed = startedAt.map { context.date.timeIntervalSince($0) }
                    let done = (elapsed ?? 0) >= duration
                    // The break screen in miniature: the far view, in a ring of twenty seconds.
                    GuideInRing(style: .distance, elapsed: finished ? duration : elapsed, duration: duration,
                                inks: scheme == .dark ? .onDark : .onPaint, showsCue: false)
                        .frame(width: 232, height: 232)
                        .onChange(of: done) { _, done in
                            if done, !finished {
                                withAnimation(.smooth) { finished = true; startedAt = nil }
                            }
                        }
                }

                ZStack {
                    if let startedAt {
                        TimelineView(.periodic(from: startedAt, by: 1)) { context in
                            let left = max(0, Int(ceil(duration - context.date.timeIntervalSince(startedAt))))
                            // The break screen's own words for the time left.
                            Text(left == 1 ? "1 second left" : "\(left) seconds left")
                                .font(.system(size: 13.5, weight: .medium))
                                .monospacedDigit()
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
                        .buttonStyle(FlatButtonStyle(height: 34))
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
        ("video.fill", "Calls", "Camera or mic on"),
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
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(Paint.ink)
                            .frame(width: 38, height: 38)
                            .background([Paint.sky, Paint.leaf, Paint.sun][(index + index / 3) % 3],
                                        in: RoundedRectangle(cornerRadius: Theme.buttonRadius, style: .continuous))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(item.title).font(.system(size: 13.5, weight: .medium))
                            Text(item.detail).font(.system(size: 12)).foregroundStyle(.soft)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(12)
                    .background(Theme.cardFill, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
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
            .buttonStyle(FlatButtonStyle(kind: .quiet, height: 30))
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
                    symbol: "bell.badge.fill", tint: Paint.sun, title: "Notifications",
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
                    symbol: "accessibility", tint: Paint.sky, title: "Accessibility",
                    detail: "Window titles for your activity timeline, and pausing music during breaks.",
                    granted: accessibility, buttonTitle: "Grant Access"
                ) {
                    Permissions.requestAccessibility()
                    Permissions.openAccessibilitySettings()
                }
                HStack(spacing: 14) {
                    PermissionIcon(symbol: "power", tint: Paint.leaf)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Open at login").font(.system(size: 13, weight: .semibold))
                        Text("Start Eyezen quietly when you log in.").font(.system(size: 12)).foregroundStyle(.soft)
                    }
                    Spacer()
                    Toggle("Open at login", isOn: $prefs.launchAtLogin)
                        .toggleStyle(.switch)
                        .labelsHidden()
                        .tint(Theme.accent)
                }
                .padding(14)
                .background(Theme.cardFill, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
            }
            .frame(width: 540)
            .padding(.top, 30)
        } footer: {
            Label("Everything stays on this Mac. No account, no analytics.", systemImage: "lock.fill")
                .font(.system(size: 12))
                .foregroundStyle(.soft)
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
            .font(.system(size: 15, weight: .medium))
            .foregroundStyle(Paint.ink)
            .frame(width: 38, height: 38)
            .background(tint, in: RoundedRectangle(cornerRadius: Theme.buttonRadius, style: .continuous))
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
                Text(detail).font(.system(size: 12)).foregroundStyle(.soft)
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
                    .buttonStyle(FlatButtonStyle(kind: .quiet, height: 30))
            }
        }
        .padding(14)
        .background(Theme.cardFill, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
        .animation(.smooth, value: granted)
    }
}

// MARK: - Ready

private struct ReadyStep: View {
    /// Ends setup, and opens the dashboard if asked.
    let finish: (_ openDashboard: Bool) -> Void

    @Environment(AppModel.self) private var model
    @State private var risen = false
    @State private var look = CGPoint(x: -0.7, y: 0)

    var body: some View {
        HStack(alignment: .bottom, spacing: 20) {
            VStack(alignment: .leading, spacing: 12) {
                Text("You're all set")
                    .title(60)
                Text("Your first break is in \(Int(model.prefs.timerConfig.focus / 60)) minutes. Eyezen will be waiting in the menu bar.")
                    .font(.system(size: 15))
                    .lineSpacing(3)
                    .foregroundStyle(.soft)
                    .fixedSize(horizontal: false, vertical: true)
                VStack(alignment: .leading, spacing: 10) {
                    hint(["⌃", "⌥", "⌘", "P"], "Pause or resume")
                    hint(["⌃", "⌥", "⌘", "B"], "Take a break now")
                    hint(["⌃", "⌥", "⌘", "N"], "Snooze the next break")
                    hint(["⌃", "⌥", "⌘", "D"], "Open the dashboard")
                }
                .padding(.top, 14)
                HStack(spacing: 10) {
                    OnboardingPrimaryButton(title: "Start Focusing") { finish(false) }
                    Button("Open Dashboard") { finish(true) }
                        .buttonStyle(FlatButtonStyle(kind: .wash, height: 40))
                }
                .padding(.top, 22)
            }
            .frame(width: 350, alignment: .leading)
            .frame(maxHeight: .infinity, alignment: .center)
            // It comes up over the window's edge.
            WatchingCat(look: look)
                .frame(width: 330)
                .offset(y: risen ? 0 : 420)
        }
        .padding(.leading, 44)
        .padding(.trailing, 20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .clipped()
        .contentShape(Rectangle())
        .onContinuousHover { phase in
            guard case .active(let point) = phase else { return }
            let dx = (point.x - 595) / 260, dy = (point.y - 310) / 260
            let far = max(1, hypot(dx, dy))
            look = CGPoint(x: dx / far, y: dy / far)
        }
        .onAppear { withAnimation(.spring(duration: 1.1, bounce: 0.22).delay(0.35)) { risen = true } }
    }

    private func hint(_ keys: [String], _ title: String) -> some View {
        HStack(spacing: 12) {
            KeyCombo(keys: keys, size: 10.5)
            Text(title).font(.system(size: 13.5))
        }
    }
}
