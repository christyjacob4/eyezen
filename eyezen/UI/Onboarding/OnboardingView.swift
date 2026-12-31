import SwiftUI

enum OnboardingStep: Int, CaseIterable {
    case welcome, menuBar, breaks, yourDay
}

/// Where someone is in the welcome.
@Observable
final class OnboardingPath {
    private(set) var step: OnboardingStep
    private(set) var forward = true

    init(step: OnboardingStep = .welcome) { self.step = step }

    /// One step on, or back. Nothing happens past either end.
    func move(by steps: Int) {
        guard let next = OnboardingStep(rawValue: step.rawValue + steps) else { return }
        forward = steps > 0
        withAnimation(.smooth(duration: 0.45)) { step = next }
    }
}

/// The welcome: what Eyezen does, in four screens that look like eyezen.dev, whatever the time of day. There's nothing
/// to choose in it; that's what Settings are for. It opens by itself the first time, and from the menu bar panel or
/// Settings whenever you like. The arrow keys go back and forth.
struct OnboardingView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismissWindow) private var dismissWindow
    @State private var path: OnboardingPath
    @State private var opened = Date.now

    private static let sea = BreakPicture(scene: .opening, length: 86_400, showsGuides: false)

    init(path: OnboardingPath = OnboardingPath()) {
        _path = State(initialValue: path)
    }

    private var step: OnboardingStep { path.step }

    var body: some View {
        ZStack {
            Paint.ink.ignoresSafeArea()
            if step == .welcome {
                DotScreen(picture: Self.sea, began: opened)
                    .ignoresSafeArea()
                    .transition(.opacity)
            }

            Group {
                switch step {
                case .welcome: WelcomeStep { next }
                case .menuBar: MenuBarStep()
                case .breaks: BreaksStep()
                case .yourDay: YourDayStep()
                }
            }
            .padding(.bottom, step == .welcome ? 0 : 76)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .transition(.asymmetric(
                insertion: .opacity.combined(with: .offset(x: path.forward ? 40 : -40)),
                removal: .opacity.combined(with: .offset(x: path.forward ? -40 : 40))
            ))
            .id(step)

            if step != .welcome {
                VStack { Spacer(); bottomBar }
                    .transition(.opacity)
            }
        }
        .background { ArrowKeys { path.move(by: $0) } }
        .foregroundStyle(Paint.cream)
        .environment(\.textInk, Paint.cream)
        .preferredColorScheme(.dark)
        .frame(width: 780, height: 560)
        // Closing the window is as good as finishing. After quitting, it opens again next time.
        .onDisappear { if !model.isQuitting { model.completeOnboarding() } }
    }

    @ViewBuilder private var next: some View {
        if step != .yourDay {
            SetupButton(title: "Next", symbol: "arrow.right") { path.move(by: 1) }
        } else {
            SetupButton(title: "Start using Eyezen") { dismissWindow(id: WindowID.onboarding) }
        }
    }

    private var bottomBar: some View {
        HStack {
            SetupButton(title: "Back", leading: "arrow.left", isMain: false) { path.move(by: -1) }
            Spacer()
            next
        }
        .overlay { dots }
        .padding(.horizontal, 28)
        .padding(.bottom, 26)
    }

    private var dots: some View {
        HStack(spacing: 6) {
            ForEach(OnboardingStep.allCases, id: \.self) { s in
                Circle()
                    .fill(s == step ? Paint.sun : Paint.cream.opacity(0.4))
                    .frame(width: s == step ? 11 : 6, height: s == step ? 11 : 6)
                    .frame(width: 13, height: 13)
            }
        }
        .animation(.smooth, value: step)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Step \(step.rawValue + 1) of \(OnboardingStep.allCases.count)")
    }
}

/// The left and right arrows, heard before anything else in the window gets them. As shortcuts on Next and Back, which
/// come and go with the steps, they stopped working after the first one.
private struct ArrowKeys: NSViewRepresentable {
    let move: (Int) -> Void

    func makeNSView(context: Context) -> Listener { Listener() }
    func updateNSView(_ view: Listener, context: Context) { view.move = move }

    final class Listener: NSView {
        var move: (Int) -> Void = { _ in }
        private var monitor: Any?

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            if let monitor { NSEvent.removeMonitor(monitor) }
            monitor = window == nil ? nil : NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
                guard let self, event.window === self.window, event.modifierFlags.isDisjoint(with: [.command, .option, .control, .shift]),
                      event.keyCode == 123 || event.keyCode == 124 else { return event }
                self.move(event.keyCode == 124 ? 1 : -1)
                return nil
            }
        }
    }
}

/// A picture on top, then a title and a line or two about it.
private struct StepLayout<Picture: View>: View {
    let title: String
    let text: String
    @ViewBuilder var picture: Picture

    var body: some View {
        VStack(spacing: 0) {
            picture
                .frame(width: 660, height: 292)
                .padding(.top, 34)
            Text(title)
                .title(42)
                .padding(.top, 22)
            Text(text)
                .font(.system(size: 15))
                .foregroundStyle(QuietInk(strength: 0.86))
                .multilineTextAlignment(.center)
                .lineSpacing(3)
                .frame(maxWidth: 540)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 10)
            Spacer(minLength: 0)
        }
    }
}

// MARK: - Welcome

/// Laid out like the top of eyezen.dev: words on the left, the sun on the right.
private struct WelcomeStep<Next: View>: View {
    @ViewBuilder let next: Next
    @State private var appeared = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Welcome\nto Eyezen")
                .title(74)
                .lineSpacing(-10)
            Text("Every 20 minutes, Eyezen gets you to look up, stretch and relax your eyes. It takes 30 seconds.")
                .font(.system(size: 16))
                .lineSpacing(4)
                .foregroundStyle(QuietInk(strength: 0.86))
                .frame(maxWidth: 370, alignment: .leading)
                .padding(.top, 14)
            next.padding(.top, 26)
        }
        .padding(.leading, 48)
        .padding(.bottom, 70)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .opacity(appeared ? 1 : 0)
        .offset(y: appeared ? 0 : 10)
        .onAppear { withAnimation(.smooth(duration: 0.9).delay(0.1)) { appeared = true } }
    }
}

// MARK: - Menu bar

private struct MenuBarStep: View {
    var body: some View {
        StepLayout(
            title: "Eyezen lives in your menu bar",
            text: "The timer shows how long until your next break.\nClick it to pause, or to take a break early."
        ) {
            VStack(alignment: .trailing, spacing: 8) {
                MenuBarMock(remaining: 744)
                PanelMock().padding(.trailing, 30)
                Spacer(minLength: 0)
            }
            .padding(14)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Paint.sky)
            .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("The menu bar, with Eyezen's timer in it and its panel open underneath")
        }
    }
}

/// A miniature menu bar with Eyezen's timer in it.
private struct MenuBarMock: View {
    let remaining: TimeInterval

    var body: some View {
        HStack(spacing: 15) {
            Image(systemName: "apple.logo").font(.system(size: 13))
            Text("Notes").font(.system(size: 12, weight: .semibold))
            Text("File").font(.system(size: 12))
            Text("Edit").font(.system(size: 12))
            Spacer()
            StatusItemLabel(mark: .make(phase: .focus, paused: false, remaining: remaining, duration: 1200), time: Format.clock(remaining))
            Image(systemName: "wifi").font(.system(size: 12))
            Image(systemName: "battery.75percent").font(.system(size: 13))
            Image(systemName: "switch.2").font(.system(size: 12))
            Text("9:41").font(.system(size: 12))
        }
        .padding(.horizontal, 14)
        .frame(height: 30)
        .onPaint()
        .background(Paint.cream, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
    }
}

/// The top of the menu bar panel: the timer in dots on its green block.
private struct PanelMock: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            HStack {
                Label("Focusing", systemImage: "eye").font(.system(size: 12.5, weight: .medium))
                Spacer()
                Text("Break at 9:53").font(.system(size: 12.5)).foregroundStyle(.soft)
            }
            DotClock(text: "12:24", pitch: 7)
            DotCountdown(remaining: 0.62, count: 20, perRow: 20, maxDot: 8.5)
            HStack(spacing: 7) {
                mini("Pause")
                mini("Break now", prominent: true)
                mini("+5m")
            }
        }
        .block(Paint.leaf, padding: 15)
        .padding(9)
        .frame(width: 320)
        .background(Paint.cream, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private func mini(_ title: String, prominent: Bool = false) -> some View {
        Text(title)
            .fixedSize()
            .font(.system(size: 12, weight: .medium))
            .foregroundStyle(prominent ? Paint.cream : Paint.ink)
            .frame(maxWidth: .infinity)
            .frame(height: 30)
            .background(prominent ? Paint.ink : Paint.ink.opacity(0.12), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
    }
}

// MARK: - Breaks

private struct BreaksStep: View {
    var body: some View {
        StepLayout(
            title: "A 30-second break, every 20 minutes",
            text: "A small card tells you first, and breaks wait while you're on a call. Once an hour, there are 5 minutes to stretch and walk. Press Esc to end one early."
        ) {
            BreakMock()
                .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("The card that comes before a break, then the break itself, a different one each time")
        }
    }
}

/// What a break is like, over and over: the card, then a scene with an exercise in it.
private struct BreakMock: View {
    /// Scenes with a colour of their own, which stand out from the window.
    private static let acts: [(theme: BreakTheme, exercise: Exercise)] = [
        (.pond, ExerciseLibrary.farFocus), (.petals, ExerciseLibrary.blinkReset), (.snow, ExerciseLibrary.stretch), (.deep, ExerciseLibrary.palming),
    ]

    @State private var act = 0
    @State private var resting = false
    @State private var began = Date.now
    @State private var deadline = Date.now.addingTimeInterval(60)

    var body: some View {
        let (theme, exercise) = Self.acts[act]
        ZStack {
            VStack(alignment: .trailing, spacing: 12) {
                MenuBarMock(remaining: 60)
                HeadsUpView(card: HeadsUp(breakTitle: "Break", next: exercise.title.lowercasedFirst, deadline: deadline, length: 60, snoozeMinutes: 5,
                                          colors: HeadsUpLook.cream.colors(for: theme)))
                    .shadow(color: .black.opacity(0.16), radius: 18, y: 7)
                    .allowsHitTesting(false)
                Spacer(minLength: 0)
            }
            .padding(14)
            .background(Paint.leaf)

            if resting, let scene = BreakScene.scene(theme) {
                rest(scene, exercise).transition(.opacity)
            }
        }
        .task {
            while !Task.isCancelled {
                deadline = .now.addingTimeInterval(60)
                try? await Task.sleep(for: .seconds(3.4))
                began = .now
                withAnimation(.easeInOut(duration: 0.9)) { resting = true }
                try? await Task.sleep(for: .seconds(8.5))
                withAnimation(.easeInOut(duration: 0.7)) { resting = false }
                try? await Task.sleep(for: .seconds(0.8))
                // Once it's out of sight.
                act = (act + 1) % Self.acts.count
            }
        }
    }

    private func rest(_ scene: BreakScene, _ exercise: Exercise) -> some View {
        let guided = exercise.guide != .distance
        // Stretching is for the longer break.
        let length = exercise.focus == .body ? 300.0 : 30
        let picture = BreakPicture(scene: scene, guides: guided ? [.init(style: exercise.guide, start: 0, duration: length)] : [], length: length)
        return ZStack {
            DotScreen(picture: picture, began: began)
            VStack(spacing: 5) {
                Text(exercise.title).title(guided ? 28 : 38)
                TimelineView(.periodic(from: began, by: 1)) { context in
                    let left = max(1, length - context.date.timeIntervalSince(began).rounded(.down))
                    Text(left < 60 ? "\(Int(left)) seconds left" : "\(Format.clock(left)) left")
                        .font(.system(size: 13))
                        .monospacedDigit()
                        .opacity(0.86)
                }
            }
            .foregroundStyle(Color(hex: UInt(scene.text)))
            .offset(y: guided ? 66 : 0)
        }
    }
}

// MARK: - Your day

/// What the dashboard keeps: a day in dots, the rings and an award.
private struct YourDayStep: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var filled = false

    var body: some View {
        StepLayout(
            title: "See where your day went",
            text: "The dashboard shows your focus, your breaks and the awards you earn, and it all stays on your Mac. You can change how Eyezen works in Settings."
        ) {
            VStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("\(Format.duration(Sample.records.reduce(0) { $0 + $1.duration })) focused").title(28)
                        Spacer()
                        Text("\(Sample.breaks.count) breaks").font(.system(size: 13.5)).foregroundStyle(.soft)
                    }
                    RhythmRibbon(records: Sample.records, breaks: Sample.breaks, range: Sample.range, stripHeight: 36,
                                 tickColor: Paint.ink, trackColor: Paint.ink.opacity(0.16), labelColor: Paint.ink.opacity(0.75))
                }
                .onPaint()
                .padding(18)
                .frame(maxHeight: .infinity)
                .background(Paint.cream, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))

                HStack(spacing: 12) {
                    card(Color(hex: 0x26332D), title: "Three rings a day", detail: "For focus, breaks and eye exercises.") {
                        RingsView(rings: filled ? DayRings(focus: 1, rest: 0.86, eyes: 0.67) : .empty, lineWidth: 7.5)
                    }
                    card(Paint.sun, title: "First Look", detail: "Your first award comes with your first break.") {
                        PremiumMedal(award: AwardCatalog.firstLook, shine: true, reservesCountSpace: false)
                    }
                    .onPaint()
                }
                .frame(height: 120)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("A day on the dashboard: the hours in dots, the three rings and an award")
        }
        .onAppear { withAnimation(reduceMotion ? nil : .smooth(duration: 1).delay(0.3)) { filled = true } }
    }

    private func card(_ paint: Color, title: String, detail: String, @ViewBuilder picture: () -> some View) -> some View {
        HStack(spacing: 16) {
            picture().frame(width: 88, height: 88)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).title(21)
                Text(detail).font(.system(size: 13)).foregroundStyle(.soft).fixedSize(horizontal: false, vertical: true)
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(paint, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
    }

    /// An ordinary day at a desk.
    private enum Sample {
        static let nine = Calendar.current.startOfDay(for: .now).addingTimeInterval(9 * 3600)
        static let range = nine...nine.addingTimeInterval(9 * 3600)

        private static func at(_ hours: Double) -> Date { nine.addingTimeInterval(hours * 3600) }

        static let records: [SegmentRecord] = [
            (0, 0.6, .communication), (0.65, 1.9, .writing), (1.95, 2.4, .research), (2.45, 3.1, .writing), (4, 4.75, .meetings),
            (4.8, 6.1, .design), (6.15, 6.5, .communication), (6.6, 7.7, .planning), (7.75, 8.2, .research), (8.25, 8.8, .writing),
        ].map { (start, end, category: ActivityCategory) in
            SegmentRecord(start: at(start), end: at(end), bundleID: "", appName: "", category: category)
        }
        static let breaks = [0.35, 0.7, 1.05, 1.4, 1.95, 2.45, 2.8, 4.8, 5.15, 5.5, 6.15, 6.55, 7.0, 7.75].map { at($0) }
    }
}
