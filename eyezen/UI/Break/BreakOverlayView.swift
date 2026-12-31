import SwiftUI

/// The break screen: one of the themes, all over the display. The words that say what to do leave
/// once they've been read, so there's nothing left to look at but the view, and how long is left
/// at the bottom. There are no buttons: Esc ends a break, and S snoozes it.
struct BreakOverlayView: View {
    let isPrimary: Bool
    /// Still renders draw the screen as it is once everything has arrived.
    var still = false

    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var awake = true
    @State private var sleep: Task<Void, Never>?

    private var engine: FocusEngine { model.engine }
    private var prefs: Preferences { model.prefs }
    private var began: Date { engine.phaseStart ?? .now }

    var body: some View {
        let scene = BreakScene.scene(model.breakTheme)
        ZStack {
            backdrop
            let picture = picture(scene)
            if still {
                DotStill(picture: picture, at: elapsed)
            } else {
                DotScreen(picture: picture, began: began)
            }
            if isPrimary {
                // Palming: night falls while your eyes are closed.
                Color.black.opacity(currentStep?.step.exercise.guide == .breathe ? 0.5 : 0)
                    .animation(.easeInOut(duration: 1.6), value: currentStep?.index)
                words(scene).foregroundStyle(Color(hex: UInt(scene?.text ?? Ink.cream)))
                Group {
                    topLine
                    countdown
                }
                .foregroundStyle(Color(hex: UInt(scene?.text ?? Ink.cream)))
            }
        }
        .ignoresSafeArea()
        .onContinuousHover { phase in
            if isPrimary, case .active = phase { wake() }
        }
        .onAppear { if isPrimary { wake(for: 4) } }
        .onDisappear { sleep?.cancel() }
    }

    private var elapsed: Double { max(0, engine.phaseDuration - engine.remaining) }

    private var currentStep: (index: Int, step: BreakStep)? {
        guard let plan = model.breakPlan else { return nil }
        return plan.step(at: elapsed) ?? plan.steps.first.map { (0, $0) }
    }

    private func picture(_ scene: BreakScene?) -> BreakPicture {
        let steps = model.breakPlan?.steps ?? []
        return BreakPicture(scene: scene,
                            guides: steps.filter { $0.exercise.guide != .distance }
                                .map { BreakPicture.Guide(style: $0.exercise.guide, start: $0.start, duration: $0.duration) },
                            length: engine.phaseDuration, showsGuides: isPrimary)
    }

    // MARK: Behind it

    /// What the two themes that aren't drawn lie over.
    @ViewBuilder
    private var backdrop: some View {
        switch model.breakTheme {
        case .frosted:
            VisualEffectBackground(material: .fullScreenUI, blending: .behindWindow)
            Paint.ink.opacity(0.72)
        case .photo:
            Paint.ink
            if let image = NSImage(contentsOfFile: prefs.breakImagePath) {
                Image(nsImage: image)
                    .resizable()
                    .aspectRatio(contentMode: .fill)
                    .blur(radius: 24)
                    .opacity(0.55)
                    .frame(minWidth: 0, minHeight: 0)
                    .clipped()
            }
        default:
            EmptyView()
        }
    }

    // MARK: Words

    @ViewBuilder
    private func words(_ scene: BreakScene?) -> some View {
        if let current = currentStep {
            let guided = current.step.exercise.guide != .distance
            GeometryReader { geometry in
                let height = geometry.size.height, compact = height < 760
                VStack(spacing: compact ? 8 : 14) {
                    Text(current.step.exercise.title)
                        .title(guided ? (compact ? 34 : 44) : (compact ? 44 : 64))
                    if guided {
                        CueLine(style: current.step.exercise.guide, began: began.addingTimeInterval(current.step.start), instruction: instruction(current))
                            .font(.system(size: compact ? 15 : 18))
                    } else {
                        Text(instruction(current))
                            .font(.system(size: compact ? 15 : 18))
                            .lineSpacing(3)
                            .opacity(0.86)
                    }
                }
                .multilineTextAlignment(.center)
                .frame(maxWidth: 620)
                .frame(maxWidth: .infinity)
                .position(x: geometry.size.width / 2, y: height * place(scene, guided: guided))
                // The words for looking away go once they've been read. A guide's stay with it.
                .modifier(Passing(began: began.addingTimeInterval(current.step.start), leaves: !guided && !reduceMotion && !still, still: still || reduceMotion))
            }
            .id(current.step.id)
            .transition(.opacity.animation(.easeInOut(duration: 1.1)))
        }
    }

    private func place(_ scene: BreakScene?, guided: Bool) -> Double {
        if guided { return 0.7 }
        return switch scene?.words ?? .middle {
        case .upper: 0.27
        case .middle: 0.47
        case .lower: 0.7
        }
    }

    /// The person's own break message on the first step, if they've set one.
    private func instruction(_ current: (index: Int, step: BreakStep)) -> String {
        let message = prefs.activeBreakMessage
        return message.isEmpty || current.index > 0 ? current.step.exercise.instruction : message
    }

    // MARK: The time

    private func wake(for seconds: Double = 2.6) {
        awake = true
        sleep?.cancel()
        sleep = Task {
            try? await Task.sleep(for: .seconds(seconds))
            guard !Task.isCancelled else { return }
            awake = false
            NSCursor.setHiddenUntilMouseMoves(true)
        }
    }

    /// The clock, and which break this is. Only while the pointer moves.
    private var topLine: some View {
        HStack {
            TimelineView(.everyMinute) { context in Text(Format.time(context.date)) }
            Spacer()
            Text(progress)
        }
        .font(.system(size: 14))
        .monospacedDigit()
        .padding(.horizontal, 40)
        .padding(.top, 28)
        .frame(maxHeight: .infinity, alignment: .top)
        .opacity(awake || still ? 0.85 : 0)
        .animation(.easeInOut(duration: awake ? 0.4 : 1.4), value: awake)
    }

    /// Always there, under the row of dots that `BreakPicture` draws.
    private var countdown: some View {
        Text(timeLeft)
            .font(.system(size: 15))
            .monospacedDigit()
            .padding(.bottom, 34)
            .frame(maxHeight: .infinity, alignment: .bottom)
            .modifier(Passing(began: began, leaves: false, still: still))
    }

    private var progress: String {
        if let plan = model.breakPlan, plan.steps.count > 1, let current = currentStep {
            return "\(plan.kind.title), step \(current.index + 1) of \(plan.steps.count)"
        }
        let today = model.stats.today
        let number = (today?.breaksCompleted ?? 0) + (today?.naturalBreaks ?? 0) + 1
        // Past the day's goal, "13 of 12" would only confuse.
        return number > prefs.dailyBreakGoal ? "Break \(number) today" : "Break \(number) of \(prefs.dailyBreakGoal) today"
    }

    private var timeLeft: String {
        let seconds = Int(engine.remaining.rounded(.up))
        if seconds < 60 { return seconds == 1 ? "1 second left" : "\(seconds) seconds left" }
        return "\(Format.clock(TimeInterval(seconds))) left"
    }
}

// MARK: - Words that come and go

/// In over a second and a half, and out again once there's been time to read them.
private struct Passing: ViewModifier {
    let began: Date
    let leaves: Bool
    let still: Bool
    @State private var shown = false

    func body(content: Content) -> some View {
        content
            .opacity(shown || still ? 1 : 0)
            .task {
                withAnimation(.easeInOut(duration: 1.5).delay(0.6)) { shown = true }
                guard leaves else { return }
                try? await Task.sleep(for: .seconds(max(0, 8 - Date.now.timeIntervalSince(began))))
                guard !Task.isCancelled else { return }
                withAnimation(.easeInOut(duration: 2.5)) { shown = false }
            }
    }
}

/// A guide's instruction, then what to do as it goes. One line fades out before the next fades in.
private struct CueLine: View {
    let style: GuideStyle
    let began: Date
    let instruction: String

    var body: some View {
        TimelineView(.periodic(from: began, by: 0.5)) { context in
            let t = context.date.timeIntervalSince(began)
            // Time to read what it's about before the first cue.
            let line = t < 6 ? instruction : CalmGuides.cue(style, at: t)
            ZStack {
                Text(line)
                    .lineSpacing(3)
                    .opacity(0.86)
                    .id(line)
                    .transition(.asymmetric(insertion: .opacity.animation(.easeInOut(duration: 0.9).delay(0.6)),
                                            removal: .opacity.animation(.easeInOut(duration: 0.6))))
            }
            .frame(height: 52, alignment: .top)
            .animation(.default, value: line)
        }
    }
}
