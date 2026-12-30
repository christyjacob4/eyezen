import SwiftUI

/// The break screen: a meadow in halftone, by day or by night, with the cat that has already
/// turned its back on the laptop. The exercise is acted out inside a ring of dots that goes out a
/// second at a time, with its name and a line of instruction beneath.
struct BreakOverlayView: View {
    let isPrimary: Bool

    @Environment(AppModel.self) private var model
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// For the arrival: the picture comes into focus, then the words, then the rest.
    @State private var arrived: Bool

    /// `skipsArrival` draws the screen as it is once it has arrived, for still renders.
    init(isPrimary: Bool, skipsArrival: Bool = false) {
        self.isPrimary = isPrimary
        _arrived = State(initialValue: skipsArrival)
    }

    private var engine: FocusEngine { model.engine }
    private var prefs: Preferences { model.prefs }

    var body: some View {
        let backdrop = prefs.activeBackdrop
        // Palming: night falls while your eyes are closed.
        let eyesShut = isPrimary && currentStep?.step.exercise.guide == .breathe
        let dark = colorScheme == .dark || eyesShut
        let scene = BreakScene.scene(backdrop, dark: dark)
        ZStack {
            BreakBackdropView(backdrop: backdrop, imagePath: prefs.breakImagePath, dark: dark, showsCat: isPrimary, moves: isPrimary)
                .id(dark)
                .transition(.opacity)
            if isPrimary {
                primary(scene)
            } else {
                // Other displays stay out of the way: the meadow and a quiet line, and nothing
                // that moves or counts down.
                Text("Resting your eyes")
                    .title(40)
                    .foregroundStyle(scene.text.opacity(0.75))
            }
        }
        .ignoresSafeArea()
        .animation(.easeInOut(duration: 1.6), value: dark)
        .onAppear { arrived = true }
    }

    // MARK: Primary display

    private func primary(_ scene: BreakScene) -> some View {
        GeometryReader { geometry in
            let height = geometry.size.height
            let current = currentStep
            VStack(spacing: 0) {
                topBar(current, scene)
                    .opacity(arrived || reduceMotion ? 1 : 0)
                    .animation(.easeOut(duration: 1.2).delay(0.9), value: arrived)
                Spacer(minLength: 8)
                if let current, let plan = model.breakPlan {
                    StepView(plan: plan, index: current.index, step: current.step, scene: scene, arrived: arrived || reduceMotion,
                             guideHeight: min(480, max(250, height * 0.42)), compact: height < 760)
                        .id(current.step.id)
                        .transition(ComeIntoFocus())
                }
                Spacer(minLength: 8)
                Spacer(minLength: 8)
                controls(current?.step, scene)
                    .opacity(arrived || reduceMotion ? 1 : 0)
                    .animation(.easeOut(duration: 1.2).delay(0.9), value: arrived)
            }
            .padding(.horizontal, 40)
            .padding(.top, 28)
            .padding(.bottom, max(28, height * 0.035))
            .frame(width: geometry.size.width, height: height)
            .animation(.smooth(duration: 0.9), value: current?.step.id)
        }
    }

    private var currentStep: (index: Int, step: BreakStep)? {
        guard let plan = model.breakPlan else { return nil }
        let elapsed = max(0, engine.phaseDuration - engine.remaining)
        if let found = plan.step(at: elapsed) { return (found.index, found.step) }
        return plan.steps.first.map { (0, $0) }
    }

    private func topBar(_ current: (index: Int, step: BreakStep)?, _ scene: BreakScene) -> some View {
        HStack {
            TimelineView(.everyMinute) { context in
                Text(Format.time(context.date)).monospacedDigit()
            }
            Spacer()
            if let plan = model.breakPlan, plan.steps.count > 1, let current {
                Text("\(plan.kind.title), step \(current.index + 1) of \(plan.steps.count)")
            } else {
                let today = model.stats.today
                let number = (today?.breaksCompleted ?? 0) + (today?.naturalBreaks ?? 0) + 1
                // Past the day's goal, "13 of 12" would only confuse.
                Text(number > prefs.dailyBreakGoal ? "Break \(number) today" : "Break \(number) of \(prefs.dailyBreakGoal) today")
                    .monospacedDigit()
            }
        }
        .font(.system(size: 14))
        .foregroundStyle(scene.text.opacity(0.78))
    }

    private func controls(_ step: BreakStep?, _ scene: BreakScene) -> some View {
        HStack(spacing: 10) {
            if engine.snoozesLeft > 0 {
                BreakButton(title: "Snooze \(prefs.snoozeMinutes) min", key: "S", scene: scene) { engine.snooze() }
                    .help("Postpone this break (\(engine.snoozesLeft) left)")
            }
            if prefs.strictModeActive {
                Text("Strict mode is on")
                    .font(.system(size: 13.5))
                    .foregroundStyle(scene.buttonText)
                    .padding(.horizontal, 16)
                    .frame(height: 42)
                    .background(scene.button.opacity(0.75), in: RoundedRectangle(cornerRadius: Theme.buttonRadius, style: .continuous))
            } else {
                BreakButton(title: "Skip", key: "esc", scene: scene) { engine.skipBreak() }
                    .help("Skip this break")
            }
            if let step, !step.exercise.why.isEmpty {
                WhyButton(exercise: step.exercise, scene: scene)
            }
        }
    }
}

// MARK: - A step

/// The guide in its ring, then the exercise's name, what to do and how long is left.
private struct StepView: View {
    let plan: BreakPlan
    let index: Int
    let step: BreakStep
    let scene: BreakScene
    let arrived: Bool
    let guideHeight: CGFloat
    let compact: Bool

    @Environment(AppModel.self) private var model

    var body: some View {
        let engine = model.engine
        let stepStart = (engine.phaseStart ?? .now).addingTimeInterval(step.start)
        VStack(spacing: 0) {
            TimelineView(.animation(minimumInterval: 1 / 30)) { context in
                GuideInRing(style: step.exercise.guide, elapsed: max(0, context.date.timeIntervalSince(stepStart)),
                            duration: step.duration, inks: scene.guide)
            }
            .frame(width: guideHeight, height: guideHeight)
            .opacity(arrived ? 1 : 0)
            .blur(radius: arrived ? 0 : 10)
            .animation(.easeOut(duration: 1.4).delay(0.15), value: arrived)

            VStack(spacing: compact ? 8 : 12) {
                Text(step.exercise.title)
                    .title(compact ? 44 : 60)
                    .multilineTextAlignment(.center)
                Text(instruction)
                    .font(.system(size: compact ? 15 : 17))
                    .lineSpacing(3)
                    .foregroundStyle(scene.text.opacity(0.86))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: compact ? 380 : 400)
                    .fixedSize(horizontal: false, vertical: true)
                Text(timeLeft)
                    .font(.system(size: 14))
                    .monospacedDigit()
                    .foregroundStyle(scene.text.opacity(0.78))
                    .padding(.top, 2)
            }
            .foregroundStyle(scene.text)
            .padding(.top, compact ? 12 : 22)
            .opacity(arrived ? 1 : 0)
            .blur(radius: arrived ? 0 : 6)
            .offset(y: arrived ? 0 : 10)
            .animation(.easeOut(duration: 1.1).delay(0.55), value: arrived)
        }
    }

    /// The person's own break message on the first step, if they've set one.
    private var instruction: String {
        let message = model.prefs.activeBreakMessage
        return message.isEmpty || index > 0 ? step.exercise.instruction : message
    }

    /// The whole break's time left, in plain words; it changes once a second, without fuss.
    private var timeLeft: String {
        let seconds = Int(model.engine.remaining.rounded(.up))
        if seconds < 60 { return seconds == 1 ? "1 second left" : "\(seconds) seconds left" }
        return "\(Format.clock(TimeInterval(seconds))) left"
    }
}

/// Steps dissolve into each other: the old one fades away, the new one comes into focus.
private struct ComeIntoFocus: Transition {
    func body(content: Content, phase: TransitionPhase) -> some View {
        content
            .opacity(phase.isIdentity ? 1 : 0)
            .blur(radius: phase.isIdentity ? 0 : 6)
            .offset(y: phase == .willAppear ? 10 : 0)
    }
}

// MARK: - Controls

/// A flat button with its key beside it.
private struct BreakButton: View {
    let title: String
    let key: String?
    let scene: BreakScene
    let action: () -> Void

    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 11) {
                Text(title).font(.system(size: 13.5))
                if let key {
                    Text(key)
                        .font(.system(size: 11.5))
                        .fixedSize()
                        .padding(.horizontal, 6)
                        .padding(.vertical, 1.5)
                        .background(scene.buttonText.opacity(0.18), in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                }
            }
            .foregroundStyle(scene.buttonText)
            .padding(.horizontal, 16)
            .frame(height: 42)
            .background(scene.button.opacity(hovering ? 0.86 : 1), in: RoundedRectangle(cornerRadius: Theme.buttonRadius, style: .continuous))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.15), value: hovering)
    }
}

/// "Why this helps", with the reasons and the studies in a popover.
private struct WhyButton: View {
    let exercise: Exercise
    let scene: BreakScene
    @State private var showing = false

    var body: some View {
        BreakButton(title: "Why this helps", key: nil, scene: scene) { showing.toggle() }
            .popover(isPresented: $showing, arrowEdge: .top) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(exercise.why)
                        .font(.system(size: 13))
                        .fixedSize(horizontal: false, vertical: true)
                    ForEach(exercise.citations, id: \.self) { citation in
                        Link(citation.label, destination: citation.url)
                            .font(.system(size: 12))
                    }
                }
                .padding(16)
                .frame(width: 340)
            }
    }
}

// MARK: - Backdrop

/// A backdrop's colours, and what's readable on it.
struct BreakScene {
    let text: Color
    let button: Color
    let buttonText: Color
    let guide: GuideInks
    /// Nil for the desktop and photo backdrops, which aren't drawn.
    let meadow: Meadow.Inks?

    private static func night(_ meadow: Meadow.Inks?) -> BreakScene {
        BreakScene(text: Paint.cream, button: Paint.cream, buttonText: Paint.ink, guide: .onDark, meadow: meadow)
    }

    static func scene(_ backdrop: BreakBackdrop, dark: Bool) -> BreakScene {
        switch backdrop {
        case .paper:
            dark ? night(.night) : BreakScene(text: Paint.ink, button: Paint.ink, buttonText: Paint.cream, guide: .onPaint, meadow: .day)
        case .midnight:
            night(Meadow.Inks(sky: Color(hex: 0x141A38), grass: Color(hex: 0x33407C), ground: Color(hex: 0x45549A),
                              cat: ["k": Color(hex: 0x5D6DB4), "c": Paint.sky]))
        case .forest:
            night(Meadow.Inks(sky: Color(hex: 0x0D3A22), grass: Color(hex: 0x1C7343), ground: Paint.leaf,
                              cat: ["k": Color(hex: 0x092113), "c": Color(hex: 0xA9E3BF)]))
        case .dusk:
            night(Meadow.Inks(sky: Color(hex: 0x44264D), grass: Color(hex: 0xC2606A), ground: Color(hex: 0xEE8D6B),
                              cat: ["k": Color(hex: 0x241129), "c": Color(hex: 0xFFC9A3)]))
        case .ocean:
            night(Meadow.Inks(sky: Color(hex: 0x0E4257), grass: Color(hex: 0x1F8CA0), ground: Color(hex: 0x4DC4CF),
                              cat: ["k": Color(hex: 0x062430), "c": Color(hex: 0xBDEDF0)]))
        case .frosted, .photo:
            night(nil)
        }
    }
}

struct BreakBackdropView: View {
    let backdrop: BreakBackdrop
    let imagePath: String
    var dark = false
    /// A dot's width; by default a share of the height, so the cat is the same size on any screen.
    var pitch: CGFloat?
    var showsCat = false
    var moves = true

    var body: some View {
        Group {
            switch backdrop {
            case .frosted:
                ZStack {
                    VisualEffectBackground(material: .fullScreenUI, blending: .behindWindow)
                    Paint.ink.opacity(0.72)
                }
            case .photo:
                ZStack {
                    Paint.ink
                    if let image = NSImage(contentsOfFile: imagePath) {
                        Image(nsImage: image)
                            .resizable()
                            .aspectRatio(contentMode: .fill)
                            .blur(radius: 24)
                            .opacity(0.55)
                    }
                }
            default:
                if let inks = BreakScene.scene(backdrop, dark: dark).meadow {
                    GeometryReader { geometry in
                        let pitch = pitch ?? max(4.5, min(geometry.size.height * 0.0068, geometry.size.width * 0.004))
                        let rows: CGFloat = showsCat ? 50 : 27
                        ZStack(alignment: .bottom) {
                            inks.sky
                            Meadow(inks: inks, pitch: pitch, cat: showsCat ? 0.035 : nil, moves: moves)
                                .frame(height: min(geometry.size.height, rows * pitch))
                        }
                    }
                }
            }
        }
        .clipped()
    }
}
