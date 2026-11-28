import SwiftUI

struct BreakOverlayView: View {
    let isPrimary: Bool

    @Environment(AppModel.self) private var model
    @State private var showWhy = false

    private var engine: FocusEngine { model.engine }
    private var prefs: Preferences { model.prefs }

    var body: some View {
        ZStack {
            BreakBackdropView(backdrop: prefs.activeBackdrop, imagePath: prefs.breakImagePath)
            if isPrimary {
                primary
            } else {
                secondary
            }
        }
        .ignoresSafeArea()
        .preferredColorScheme(.dark)
    }

    // MARK: Primary display

    /// The routine, centred between the clock at the top and the buttons at the bottom. On
    /// shorter screens the guide gets smaller and "Why this helps" makes way, so it all fits.
    private var primary: some View {
        GeometryReader { geometry in
            let height = geometry.size.height
            VStack(spacing: 0) {
                topBar
                Spacer(minLength: 16)
                if let plan = model.breakPlan {
                    StepContent(plan: plan, showWhy: $showWhy,
                                guideSize: min(240, max(140, height * 0.24)),
                                showsWhy: height >= 760)
                }
                Spacer(minLength: 16)
                controls
            }
            .padding(.horizontal, 56)
            .padding(.top, 40)
            .padding(.bottom, 48)
            .frame(width: geometry.size.width, height: height)
        }
    }

    private var topBar: some View {
        HStack {
            TimelineView(.everyMinute) { context in
                Text(Format.time(context.date))
                    .font(.system(size: 13, weight: .medium))
                    .monospacedDigit()
            }
            Spacer()
            let today = model.stats.today
            let rested = (today?.breaksCompleted ?? 0) + (today?.naturalBreaks ?? 0)
            Text("\(rested + 1) of \(prefs.dailyBreakGoal) breaks today")
                .font(.system(size: 13, weight: .medium))
                .monospacedDigit()
        }
        .foregroundStyle(.white.opacity(0.45))
    }

    private var controls: some View {
        VStack(spacing: 16) {
            GlassEffectContainer(spacing: 12) {
                HStack(spacing: 12) {
                    if engine.snoozesLeft > 0 {
                        Button {
                            engine.snooze()
                        } label: {
                            Label("Snooze \(prefs.snoozeMinutes) min", systemImage: "clock.arrow.circlepath")
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                        }
                        .buttonStyle(.glass)
                        .help("Postpone this break (S)")
                    }
                    if !prefs.strictModeActive {
                        Button {
                            engine.skipBreak()
                        } label: {
                            Label("Skip", systemImage: "forward.end")
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                        }
                        .buttonStyle(.glass)
                        .help("Skip this break (Esc)")
                    }
                }
                .controlSize(.large)
            }
            Text(hint)
                .font(.system(size: 11))
                .foregroundStyle(.white.opacity(0.35))
        }
    }

    private var hint: String {
        var parts: [String] = []
        if engine.snoozesLeft > 0 { parts.append("S to snooze (\(engine.snoozesLeft) left)") }
        if !prefs.strictModeActive { parts.append("Esc to skip") }
        return parts.isEmpty ? "Strict mode is on. Enjoy the rest." : parts.joined(separator: "  ·  ")
    }

    // MARK: Secondary displays

    /// Other displays stay out of the way: dimmer than the main one, with a quiet line and
    /// nothing that moves or counts down, so the eyes can rest instead of reading.
    private var secondary: some View {
        ZStack {
            Color.black.opacity(0.4)
            VStack(spacing: 10) {
                Image(systemName: "leaf.fill")
                    .font(.system(size: 18, weight: .medium))
                    .foregroundStyle(Theme.glow.opacity(0.55))
                Text("Resting your eyes")
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.white.opacity(0.4))
            }
            .accessibilityElement(children: .combine)
        }
    }
}

// MARK: - Step content

private struct StepContent: View {
    let plan: BreakPlan
    @Binding var showWhy: Bool
    var guideSize: CGFloat = 240
    var showsWhy = true

    @Environment(AppModel.self) private var model

    var body: some View {
        let engine = model.engine
        let elapsed = max(0, engine.phaseDuration - engine.remaining)
        let current = plan.step(at: elapsed)
        let index = current?.index ?? 0
        let step = current?.step ?? plan.steps.first

        VStack(spacing: 26) {
            Text(kicker(index: index))
                .font(.system(size: 11, weight: .semibold))
                .tracking(1.6)
                .foregroundStyle(Theme.glow.opacity(0.85))

            if let step {
                guide(for: step)
                    .frame(width: guideSize, height: guideSize)
                    .glassEffect(.regular.tint(.black.opacity(0.15)), in: .circle)
                    .id(step.id)
                    .transition(.blurReplace)

                VStack(spacing: 10) {
                    Text(step.exercise.title)
                        .font(.system(size: 38, weight: .medium))
                        .multilineTextAlignment(.center)
                    Text(model.prefs.activeBreakMessage.isEmpty || index > 0
                         ? step.exercise.instruction : model.prefs.activeBreakMessage)
                        .font(.system(size: 17))
                        .foregroundStyle(.white.opacity(0.65))
                        .multilineTextAlignment(.center)
                        .frame(maxWidth: 540)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .id("text-\(step.id)")
                .transition(.opacity)
            }

            VStack(spacing: 12) {
                Text(Format.clock(engine.remaining))
                    .font(Theme.countdown(56))
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.smooth, value: Int(engine.remaining))
                StepProgress(plan: plan, elapsed: elapsed)
                    .frame(width: 280)
            }

            if let step, showsWhy {
                whyThisHelps(step.exercise)
            }
        }
        .foregroundStyle(.white)
        .animation(.smooth(duration: 0.6), value: index)
    }

    private func kicker(index: Int) -> String {
        let kind = plan.kind.title.uppercased()
        return plan.steps.count > 1 ? "\(kind)  ·  STEP \(index + 1) OF \(plan.steps.count)" : kind
    }

    private func guide(for step: BreakStep) -> some View {
        let engine = model.engine
        let stepStart = (engine.phaseStart ?? .now).addingTimeInterval(step.start)
        return TimelineView(.animation(minimumInterval: 1 / 30)) { context in
            ExerciseGuideView(
                style: step.exercise.guide,
                elapsed: max(0, context.date.timeIntervalSince(stepStart)),
                duration: step.duration
            )
            .padding(28)
        }
    }

    @ViewBuilder
    private func whyThisHelps(_ exercise: Exercise) -> some View {
        VStack(spacing: 8) {
            Button {
                withAnimation(.smooth) { showWhy.toggle() }
            } label: {
                Label("Why this helps", systemImage: showWhy ? "chevron.down" : "chevron.right")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.5))
            }
            .buttonStyle(.plain)

            if showWhy {
                VStack(spacing: 6) {
                    Text(exercise.why)
                        .font(.system(size: 12))
                        .foregroundStyle(.white.opacity(0.55))
                        .multilineTextAlignment(.center)
                    ForEach(exercise.citations, id: \.self) { citation in
                        Link(citation.label, destination: citation.url)
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.glow.opacity(0.7))
                    }
                }
                .frame(maxWidth: 520)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .frame(height: 96, alignment: .top)
    }
}

/// Segmented progress: one segment per exercise.
private struct StepProgress: View {
    let plan: BreakPlan
    let elapsed: TimeInterval

    var body: some View {
        GeometryReader { proxy in
            let spacing: CGFloat = 6
            let available = proxy.size.width - spacing * CGFloat(max(0, plan.steps.count - 1))
            HStack(spacing: spacing) {
                ForEach(plan.steps) { step in
                    let fraction = min(1, max(0, (elapsed - step.start) / step.duration))
                    ZStack(alignment: .leading) {
                        Capsule().fill(.white.opacity(0.14))
                        Capsule().fill(Theme.glow.opacity(0.85))
                            .frame(width: available * step.duration / plan.duration * fraction)
                    }
                    .frame(width: available * step.duration / plan.duration)
                }
            }
        }
        .frame(height: 4)
        .animation(.linear(duration: 1), value: elapsed)
    }
}

// MARK: - Backdrop

struct BreakBackdropView: View {
    let backdrop: BreakBackdrop
    let imagePath: String

    var body: some View {
        ZStack {
            switch backdrop {
            case .frosted:
                VisualEffectBackground(material: .fullScreenUI, blending: .behindWindow)
                Color.black.opacity(0.55)
            case .photo:
                Color.black
                if let image = NSImage(contentsOfFile: imagePath) {
                    Image(nsImage: image)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .blur(radius: 24)
                        .opacity(0.65)
                }
            default:
                Self.gradient(for: backdrop)
            }
            RadialGradient(colors: [.clear, .black.opacity(0.5)], center: .center, startRadius: 200, endRadius: 1100)
        }
        .clipped()
    }

    static func colors(for backdrop: BreakBackdrop) -> [Color] {
        switch backdrop {
        case .midnight: [Color(hex: 0x0B1020), Color(hex: 0x1E1B4B)]
        case .forest: [Color(hex: 0x052E16), Color(hex: 0x14532D)]
        case .dusk: [Color(hex: 0x1C1917), Color(hex: 0x7C2D12)]
        case .ocean: [Color(hex: 0x082F49), Color(hex: 0x155E75)]
        case .frosted, .photo: [Color(hex: 0x111827), Color(hex: 0x1F2937)]
        }
    }

    static func gradient(for backdrop: BreakBackdrop) -> some View {
        LinearGradient(colors: colors(for: backdrop), startPoint: .topLeading, endPoint: .bottomTrailing)
    }
}
