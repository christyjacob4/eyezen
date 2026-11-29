import SwiftUI

/// The menu bar item as it is right now: Eyezen's eye and the time left. It blinks now and
/// then while you focus (a nudge to blink yourself), shuts for breaks and droops while
/// paused, with each change animated.
struct LiveStatusLabel: View {
    @Environment(AppModel.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    /// The copy drawn in the open island stays still; only the one in the menu bar blinks.
    var blinks = true

    @State private var blinking = false

    var body: some View {
        let engine = model.engine
        let pose = EyePose.make(phase: engine.phase, paused: engine.isPaused, remaining: engine.remaining,
                                duration: engine.phaseDuration,
                                ringsClosed: model.license.isUnlocked && model.rings.today.allClosed)
        StatusItemLabel(pose: blinking ? pose.blinking : pose, time: time)
            .task(id: blinks && !reduceMotion && engine.isFocusing && !engine.isPaused) {
                guard blinks, !reduceMotion, engine.isFocusing, !engine.isPaused else { return }
                while !Task.isCancelled {
                    try? await Task.sleep(for: .seconds(Double.random(in: 40...75)))
                    guard !Task.isCancelled else { return }
                    withAnimation(.easeIn(duration: 0.08)) { blinking = true }
                    try? await Task.sleep(for: .milliseconds(110))
                    withAnimation(.easeOut(duration: 0.16)) { blinking = false }
                }
            }
    }

    /// The time left, unless it's switched off or the timer hasn't started.
    private var time: String? {
        let engine = model.engine
        guard model.prefs.menuBarShowsTime, engine.phase != .idle else { return nil }
        return Format.clock(engine.remaining)
    }
}

/// Eyezen's eye and, optionally, the time beside it, in the menu bar's own colour.
struct StatusItemLabel: View {
    var pose: EyePose
    var time: String?

    var body: some View {
        HStack(spacing: 4) {
            EyeGlyph(pose: pose)
            if let time {
                // Digits all the same width, so the item only changes width when the time
                // gains or loses a digit (at 10:00, say), not every second.
                Text(time)
                    .font(.system(size: 13, weight: .medium))
                    .monospacedDigit()
                    .opacity(pose.dimmed ? 0.55 : 1)
                    .transition(.opacity.combined(with: .scale(scale: 0.8, anchor: .leading)))
            }
        }
        // No padding: macOS already puts 8 points either side of every menu bar item.
        // Never wrapped or squeezed: the item is made to fit it.
        .fixedSize()
        .foregroundStyle(.primary)
        .animation(.spring(duration: 0.35, bounce: 0.15), value: time == nil)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        guard let time else { return "Eyezen" }
        if pose.dimmed { return "Eyezen, paused, \(time) left" }
        return pose.openness == 0 ? "Eyezen, on a break, \(time) left" : "Eyezen, \(time) until your break"
    }
}

// MARK: - The eye

/// An almond eye with a ring for an iris, drawn to sit beside menu bar text. The ring is the
/// time left; the lids open and shut smoothly between poses.
struct EyeGlyph: View {
    var pose: EyePose

    static let size = CGSize(width: 18, height: 14)

    var body: some View {
        ZStack {
            iris
                .mask(EyeOpening(openness: pose.openness))
            EyeLids(openness: pose.openness)
                .stroke(.primary, style: StrokeStyle(lineWidth: 1.35, lineCap: .round, lineJoin: .round))
            EyeLashes(openness: pose.openness)
                .stroke(.primary, style: StrokeStyle(lineWidth: 1.2, lineCap: .round))
        }
        .frame(width: Self.size.width, height: Self.size.height)
        .opacity(pose.dimmed ? 0.6 : 1)
        // Opening, shutting and the ring refilling are animated; the ring's one-second steps aren't.
        .animation(.spring(duration: 0.5, bounce: 0.2), value: pose.openness)
        .animation(.spring(duration: 0.6, bounce: 0.1), value: pose.remaining > 0.995)
        .animation(.easeInOut(duration: 0.4), value: pose.tint)
    }

    private var iris: some View {
        let accent = tint
        return ZStack {
            Circle()
                .stroke(.primary.opacity(0.3), lineWidth: 1.4)
            Circle()
                .trim(from: 0, to: max(0.001, pose.remaining))
                .stroke(accent, style: StrokeStyle(lineWidth: 1.4, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Circle()
                .fill(accent)
                .frame(width: 2.6, height: 2.6)
        }
        .frame(width: 7, height: 7)
        .frame(width: Self.size.width, height: Self.size.height)
    }

    private var tint: AnyShapeStyle {
        switch pose.tint {
        case .plain: AnyShapeStyle(.primary)
        case .warning: AnyShapeStyle(Color(hex: 0xF59E0B))
        case .rings: AnyShapeStyle(RingPalette.focus)
        }
    }
}

/// The almond's corners and curves for a given openness, shared by the outline and the mask.
nonisolated private enum EyeGeometry {
    /// Half the open eye's height.
    static let halfHeight: CGFloat = 5

    /// The eye's corners, just far enough in for the outline's stroke, so nothing around the
    /// eye takes up room in the menu bar.
    static func corners(in rect: CGRect) -> (left: CGPoint, right: CGPoint) {
        (CGPoint(x: rect.minX + 0.7, y: rect.midY), CGPoint(x: rect.maxX - 0.7, y: rect.midY))
    }

    /// Control points for the upper and lower lids. Open, they sit a full eye-height either side
    /// of the middle (a quadratic curve reaches halfway to its control point). Shut, both meet in
    /// a gentle downward curve.
    static func controls(in rect: CGRect, openness: CGFloat) -> (upper: CGPoint, lower: CGPoint) {
        let h = halfHeight * 2
        let shut = rect.midY + h * 0.5
        let upper = shut - openness * (h * 1.5)
        let lower = shut + openness * (h * 0.5)
        return (CGPoint(x: rect.midX, y: upper), CGPoint(x: rect.midX, y: lower))
    }

    static func lens(in rect: CGRect, openness: CGFloat) -> Path {
        let (left, right) = corners(in: rect)
        let (upper, lower) = controls(in: rect, openness: openness)
        var path = Path()
        path.move(to: left)
        path.addQuadCurve(to: right, control: upper)
        path.addQuadCurve(to: left, control: lower)
        path.closeSubpath()
        return path
    }
}

nonisolated private struct EyeLids: Shape {
    var openness: CGFloat
    var animatableData: CGFloat {
        get { openness }
        set { openness = newValue }
    }

    func path(in rect: CGRect) -> Path {
        EyeGeometry.lens(in: rect, openness: max(0, openness))
    }
}

/// The inside of the eye, which the iris shows through.
nonisolated private struct EyeOpening: Shape {
    var openness: CGFloat
    var animatableData: CGFloat {
        get { openness }
        set { openness = newValue }
    }

    func path(in rect: CGRect) -> Path {
        // Slightly inside the lids, so the iris never pokes past them.
        EyeGeometry.lens(in: rect.insetBy(dx: 0.6, dy: 0), openness: max(0, openness) * 0.92)
    }
}

/// Three short lashes under the shut eye, growing in as it closes.
nonisolated private struct EyeLashes: Shape {
    var openness: CGFloat
    var animatableData: CGFloat {
        get { openness }
        set { openness = newValue }
    }

    func path(in rect: CGRect) -> Path {
        let grown = max(0, 1 - openness * 4)
        guard grown > 0.01 else { return Path() }
        let (left, right) = EyeGeometry.corners(in: rect)
        let (_, lower) = EyeGeometry.controls(in: rect, openness: max(0, openness))
        var path = Path()
        for (t, lean) in [(0.27, -0.45), (0.5, 0.0), (0.73, 0.45)] as [(CGFloat, CGFloat)] {
            let u = 1 - t
            let point = CGPoint(x: u * u * left.x + 2 * u * t * lower.x + t * t * right.x,
                                y: u * u * left.y + 2 * u * t * lower.y + t * t * right.y)
            let length = 2.3 * grown
            path.move(to: CGPoint(x: point.x + lean * 0.6, y: point.y + 0.6))
            path.addLine(to: CGPoint(x: point.x + lean * length, y: point.y + length))
        }
        return path
    }
}
