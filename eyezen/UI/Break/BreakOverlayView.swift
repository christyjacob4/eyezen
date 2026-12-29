import SwiftUI

/// The break screen, in ink on warm paper. The exercise sits inside an ensō that paints itself
/// over the step, with its name and a line of instruction beneath; the clock and today's count
/// sit quietly at the top, and snooze and skip in the bottom corners.
struct BreakOverlayView: View {
    let isPrimary: Bool

    @Environment(AppModel.self) private var model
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
        .onAppear { arrived = true }
    }

    // MARK: Primary display

    private var primary: some View {
        GeometryReader { geometry in
            let height = geometry.size.height
            let current = currentStep
            ZStack {
                // Palming: the room goes dark while your eyes are closed.
                if current?.step.exercise.guide == .breathe {
                    Color.black.opacity(0.4).transition(.opacity)
                }
                VStack(spacing: 0) {
                    topBar(current)
                        .opacity(arrived || reduceMotion ? 1 : 0)
                        .animation(.easeOut(duration: 1.2).delay(0.9), value: arrived)
                    Spacer(minLength: 12)
                    if let current, let plan = model.breakPlan {
                        StepView(plan: plan, index: current.index, step: current.step, arrived: arrived || reduceMotion,
                                 guideHeight: min(440, max(260, height * 0.42)), compact: height < 760)
                            .id(current.step.id)
                            .transition(InkFade())
                    }
                    Spacer(minLength: 12)
                    bottomBar(current?.step)
                        .opacity(arrived || reduceMotion ? 1 : 0)
                        .animation(.easeOut(duration: 1.2).delay(0.9), value: arrived)
                }
                .padding(.horizontal, 40)
                .padding(.top, 28)
                .padding(.bottom, 24)
            }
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

    private func topBar(_ current: (index: Int, step: BreakStep)?) -> some View {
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
        .font(.system(size: 13))
        .foregroundStyle(Ink.color.opacity(0.62))
    }

    private func bottomBar(_ step: BreakStep?) -> some View {
        // Layered, so the middle stays under the exercise whatever the corners hold.
        ZStack {
            HStack {
                if engine.snoozesLeft > 0 {
                    QuietButton(title: "Snooze \(prefs.snoozeMinutes) min", key: "S", help: "Postpone this break (\(engine.snoozesLeft) left)") {
                        engine.snooze()
                    }
                }
                Spacer()
                if prefs.strictModeActive {
                    Text("Strict mode is on")
                        .font(.system(size: 13))
                        .foregroundStyle(Ink.color.opacity(0.62))
                        .padding(.horizontal, QuietButton.inset)
                        .frame(minHeight: 44)
                } else {
                    QuietButton(title: "Skip", key: "esc", help: "Skip this break") {
                        engine.skipBreak()
                    }
                }
            }
            if let step, !step.exercise.why.isEmpty {
                WhyButton(exercise: step.exercise)
            }
        }
        // The words line up with the clock and count above; the buttons' extra click area hangs outside.
        .padding(.horizontal, -QuietButton.inset)
    }

    // MARK: Other displays

    /// Other displays stay out of the way: darker, with a small finished ensō and a quiet line,
    /// and nothing that moves or counts down.
    private var secondary: some View {
        ZStack {
            Color.black.opacity(0.4)
            VStack(spacing: 16) {
                FinishedEnso(weight: 10)
                    .frame(width: 64, height: 64)
                    .opacity(0.6)
                Text("Resting your eyes")
                    .font(.system(size: 17, design: .serif).italic())
                    .foregroundStyle(Ink.color.opacity(0.5))
            }
            .accessibilityElement(children: .combine)
        }
    }
}

// MARK: - A step

/// The guide in its ensō, then the exercise's name, what to do and how long is left.
private struct StepView: View {
    let plan: BreakPlan
    let index: Int
    let step: BreakStep
    let arrived: Bool
    let guideHeight: CGFloat
    let compact: Bool

    @Environment(AppModel.self) private var model

    var body: some View {
        let engine = model.engine
        let stepStart = (engine.phaseStart ?? .now).addingTimeInterval(step.start)
        VStack(spacing: 0) {
            TimelineView(.animation(minimumInterval: 1 / 30)) { context in
                ExerciseGuideView(style: step.exercise.guide,
                                  elapsed: max(0, context.date.timeIntervalSince(stepStart)),
                                  duration: step.duration)
            }
            .frame(width: guideHeight * 1.4, height: guideHeight)
            .opacity(arrived ? 1 : 0)
            .blur(radius: arrived ? 0 : 8)
            .offset(y: arrived ? 0 : 12)
            .animation(.easeOut(duration: 1.4).delay(0.15), value: arrived)

            VStack(spacing: compact ? 8 : 12) {
                Text(step.exercise.title)
                    .font(.system(size: compact ? 34 : 42, weight: .regular, design: .serif))
                    .multilineTextAlignment(.center)
                Text(instruction)
                    .font(.system(size: compact ? 15 : 16))
                    .lineSpacing(3)
                    .foregroundStyle(Ink.color.opacity(0.68))
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 540)
                    .fixedSize(horizontal: false, vertical: true)
                Text(timeLeft)
                    .font(.system(size: 13))
                    .monospacedDigit()
                    .foregroundStyle(Ink.color.opacity(0.6))
                    .padding(.top, 4)
            }
            .foregroundStyle(Ink.color)
            .padding(.top, compact ? 12 : 18)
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
private struct InkFade: Transition {
    func body(content: Content, phase: TransitionPhase) -> some View {
        content
            .opacity(phase.isIdentity ? 1 : 0)
            .blur(radius: phase.isIdentity ? 0 : 6)
            .offset(y: phase == .willAppear ? 10 : 0)
    }
}

// MARK: - Controls

/// Plain text with its key beside it, quiet until it's needed.
private struct QuietButton: View {
    let title: String
    let key: String
    let help: String
    let action: () -> Void

    /// Room to click either side of the words.
    static let inset: CGFloat = 14

    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Text(title)
                Text(key)
                    .font(.system(size: 11))
                    .fixedSize()
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(Ink.color.opacity(0.22)))
            }
            .font(.system(size: 13))
            .foregroundStyle(Ink.color.opacity(hovering ? 0.9 : 0.62))
            .padding(.horizontal, Self.inset)
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.15), value: hovering)
        .help(help)
    }
}

/// "Why this helps", with the reasons and the studies in a popover.
private struct WhyButton: View {
    let exercise: Exercise
    @State private var showing = false
    @State private var hovering = false

    var body: some View {
        Button {
            showing.toggle()
        } label: {
            Text("Why this helps")
                .font(.system(size: 13))
                .foregroundStyle(Ink.color.opacity(hovering || showing ? 0.9 : 0.62))
                .padding(.horizontal, QuietButton.inset)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.15), value: hovering)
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

struct BreakBackdropView: View {
    let backdrop: BreakBackdrop
    let imagePath: String

    var body: some View {
        ZStack {
            switch backdrop {
            case .paper:
                RadialGradient(colors: Self.colors(for: .paper), center: UnitPoint(x: 0.5, y: 0.4),
                               startRadius: 0, endRadius: 1000)
                PaperGrain()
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
        case .paper: [Color(hex: 0x2A2622), Color(hex: 0x1C1A17), Color(hex: 0x121110)]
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

/// A fine, still grain over the paper, so it reads as paper rather than a flat colour.
private struct PaperGrain: View {
    private static let tile: NSImage = {
        let side = 160
        var pixels = [UInt8](repeating: 0, count: side * side)
        var seed: UInt64 = 0x9E3779B97F4A7C15
        for i in pixels.indices {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            pixels[i] = UInt8(truncatingIfNeeded: seed >> 56)
        }
        let image = NSImage(size: NSSize(width: side, height: side))
        if let provider = CGDataProvider(data: Data(pixels) as CFData),
           let cg = CGImage(width: side, height: side, bitsPerComponent: 8, bitsPerPixel: 8, bytesPerRow: side,
                            space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGBitmapInfo(rawValue: 0),
                            provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent) {
            image.addRepresentation(NSBitmapImageRep(cgImage: cg))
        }
        return image
    }()

    var body: some View {
        Image(nsImage: Self.tile)
            .resizable(resizingMode: .tile)
            .opacity(0.05)
            .blendMode(.overlay)
            .allowsHitTesting(false)
    }
}
