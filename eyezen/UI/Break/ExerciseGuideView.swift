import SwiftUI

/// Animated guide for an exercise. Animation is derived from `elapsed` so it
/// stays in sync with the countdown and is cheap to render.
struct ExerciseGuideView: View {
    let style: GuideStyle
    let elapsed: TimeInterval
    let duration: TimeInterval
    var tint: Color = Theme.glow

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if reduceMotion {
                staticGuide
            } else {
                switch style {
                case .distance: DistanceGuide(t: elapsed, tint: tint)
                case .blink: BlinkGuide(t: elapsed, duration: duration, tint: tint)
                case .movement: MovementGuide(t: elapsed, tint: tint)
                case .nearFar: NearFarGuide(t: elapsed, tint: tint)
                case .breathe: BreatheGuide(t: elapsed, tint: tint)
                case .stretch: SymbolGuide(symbol: "figure.cooldown", tint: tint)
                case .hydrate: SymbolGuide(symbol: "waterbottle", tint: tint)
                case .walk: SymbolGuide(symbol: "figure.walk", tint: tint)
                }
            }
        }
        .accessibilityHidden(true)
    }

    private var staticGuide: some View {
        let symbol = switch style {
        case .distance: "mountain.2"
        case .blink: "eye"
        case .movement: "arrow.up.and.down.and.arrow.left.and.right"
        case .nearFar: "scope"
        case .breathe: "wind"
        case .stretch: "figure.cooldown"
        case .hydrate: "waterbottle"
        case .walk: "figure.walk"
        }
        return Image(systemName: symbol)
            .font(.system(size: 64, weight: .light))
            .foregroundStyle(tint)
    }
}

// MARK: - Far focus

/// Rings drift toward a vanishing point, drawing the eye into the distance.
private struct DistanceGuide: View {
    let t: TimeInterval
    let tint: Color

    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            let maxRadius = min(size.width, size.height) / 2
            let period = 5.0
            for i in 0..<5 {
                let phase = 1 - ((t / period + Double(i) / 5).truncatingRemainder(dividingBy: 1))
                let radius = maxRadius * (0.08 + 0.92 * phase)
                let opacity = pow(phase, 1.4) * 0.55
                let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
                context.stroke(Path(ellipseIn: rect), with: .color(tint.opacity(opacity)), lineWidth: 1.5)
            }
            let dot = CGRect(x: center.x - 4, y: center.y - 4, width: 8, height: 8)
            context.fill(Path(ellipseIn: dot), with: .color(tint))
        }
    }
}

// MARK: - Blink

private struct BlinkGuide: View {
    let t: TimeInterval
    let duration: TimeInterval
    let tint: Color

    static let cycle = 2.4

    /// 0 = closed, 1 = open, and a squeeze factor for the hold.
    private var state: (openness: Double, squeeze: Double, label: String) {
        let p = t.truncatingRemainder(dividingBy: Self.cycle)
        switch p {
        case ..<0.9: return (1, 0, "Open")
        case ..<1.2: return (1 - (p - 0.9) / 0.3, 0, "Close")
        case ..<1.8: return (0, sin((p - 1.2) / 0.6 * .pi), "Squeeze")
        default: return ((p - 1.8) / 0.6, 0, "Open wide")
        }
    }

    var body: some View {
        let s = state
        let reps = max(1, Int(duration / Self.cycle))
        let rep = min(reps, Int(t / Self.cycle) + 1)
        VStack(spacing: 18) {
            Canvas { context, size in
                let w = size.width * 0.82, h = size.height * 0.5
                let left = CGPoint(x: (size.width - w) / 2, y: size.height / 2)
                let right = CGPoint(x: left.x + w, y: left.y)
                let lift = h * (0.08 + 0.92 * easeInOut(s.openness)) * (1 - 0.15 * s.squeeze)

                var eye = Path()
                eye.move(to: left)
                eye.addQuadCurve(to: right, control: CGPoint(x: size.width / 2, y: left.y - lift))
                eye.addQuadCurve(to: left, control: CGPoint(x: size.width / 2, y: left.y + lift))
                context.stroke(eye, with: .color(.white.opacity(0.85)), lineWidth: 2)

                context.drawLayer { layer in
                    layer.clip(to: eye)
                    let r = h * 0.42
                    let iris = CGRect(x: size.width / 2 - r, y: left.y - r, width: r * 2, height: r * 2)
                    layer.fill(Path(ellipseIn: iris), with: .color(tint.opacity(0.9)))
                    let pupil = iris.insetBy(dx: r * 0.55, dy: r * 0.55)
                    layer.fill(Path(ellipseIn: pupil), with: .color(.black.opacity(0.75)))
                }
                if s.squeeze > 0.05 {
                    for dx in [-0.18, 0.0, 0.18] {
                        var line = Path()
                        let x = size.width / 2 + w * dx
                        line.move(to: CGPoint(x: x, y: left.y - 18 - 10 * s.squeeze))
                        line.addLine(to: CGPoint(x: x, y: left.y - 10))
                        context.stroke(line, with: .color(.white.opacity(0.4 * s.squeeze)), lineWidth: 1.5)
                    }
                }
            }
            .frame(height: 120)
            Text("\(s.label)  ·  \(rep) of \(reps)")
                .font(.system(size: 13, weight: .medium))
                .monospacedDigit()
                .foregroundStyle(.white.opacity(0.7))
                .contentTransition(.opacity)
        }
    }
}

// MARK: - Eye movements

private struct MovementGuide: View {
    let t: TimeInterval
    let tint: Color

    private static let targets: [CGPoint] = [
        .zero, CGPoint(x: -1, y: 0), .zero, CGPoint(x: 1, y: 0), .zero, CGPoint(x: 0, y: -1), .zero,
        CGPoint(x: 0, y: 1), .zero, CGPoint(x: -0.7, y: -0.7), CGPoint(x: 0.7, y: 0.7), .zero,
        CGPoint(x: 0.7, y: -0.7), CGPoint(x: -0.7, y: 0.7),
    ]
    private static let step = 1.6
    private static let move = 0.7

    private var position: CGPoint {
        let n = Self.targets.count
        let index = Int(t / Self.step) % n
        let from = Self.targets[index]
        let to = Self.targets[(index + 1) % n]
        let local = t.truncatingRemainder(dividingBy: Self.step)
        let p = easeInOut(min(1, local / Self.move))
        return CGPoint(x: from.x + (to.x - from.x) * p, y: from.y + (to.y - from.y) * p)
    }

    var body: some View {
        Canvas { context, size in
            let center = CGPoint(x: size.width / 2, y: size.height / 2)
            // Leave room for the dot's glow so it never clips against the round frame.
            let reach = min(size.width, size.height) / 2 - 26
            var cross = Path()
            cross.move(to: CGPoint(x: center.x - reach, y: center.y))
            cross.addLine(to: CGPoint(x: center.x + reach, y: center.y))
            cross.move(to: CGPoint(x: center.x, y: center.y - reach))
            cross.addLine(to: CGPoint(x: center.x, y: center.y + reach))
            context.stroke(cross, with: .color(.white.opacity(0.12)), style: StrokeStyle(lineWidth: 1, dash: [3, 5]))

            let p = position
            let point = CGPoint(x: center.x + p.x * reach, y: center.y + p.y * reach)
            for (radius, opacity) in [(22.0, 0.12), (13.0, 0.25)] {
                let rect = CGRect(x: point.x - radius, y: point.y - radius, width: radius * 2, height: radius * 2)
                context.fill(Path(ellipseIn: rect), with: .color(tint.opacity(opacity)))
            }
            let dot = CGRect(x: point.x - 7, y: point.y - 7, width: 14, height: 14)
            context.fill(Path(ellipseIn: dot), with: .color(tint))
        }
    }
}

// MARK: - Near and far

private struct NearFarGuide: View {
    let t: TimeInterval
    let tint: Color

    private static let cycle = 8.0

    private var state: (scale: Double, label: String) {
        let p = t.truncatingRemainder(dividingBy: Self.cycle)
        switch p {
        case ..<3.2: return (1, "Near: your thumb")
        case ..<4.0: return (1 - 0.75 * easeInOut((p - 3.2) / 0.8), "Shift")
        case ..<7.2: return (0.25, "Far: the horizon")
        default: return (0.25 + 0.75 * easeInOut((p - 7.2) / 0.8), "Shift")
        }
    }

    var body: some View {
        let s = state
        VStack(spacing: 18) {
            ZStack {
                Circle().stroke(.white.opacity(0.1), lineWidth: 1)
                Circle()
                    .fill(RadialGradient(colors: [tint.opacity(0.9), tint.opacity(0.15)], center: .center,
                                         startRadius: 0, endRadius: 70))
                    .scaleEffect(s.scale)
                Circle().fill(.white).frame(width: 6, height: 6)
            }
            .frame(width: 140, height: 140)
            Text(s.label)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white.opacity(0.7))
        }
    }
}

// MARK: - Breathing

private struct BreatheGuide: View {
    let t: TimeInterval
    let tint: Color

    private static let inhale = 4.0
    private static let exhale = 6.0

    private var state: (scale: Double, label: String) {
        let p = t.truncatingRemainder(dividingBy: Self.inhale + Self.exhale)
        if p < Self.inhale { return (0.55 + 0.45 * easeInOut(p / Self.inhale), "Breathe in") }
        return (1 - 0.45 * easeInOut((p - Self.inhale) / Self.exhale), "Breathe out")
    }

    var body: some View {
        let s = state
        VStack(spacing: 18) {
            ZStack {
                Circle().fill(tint.opacity(0.08)).scaleEffect(s.scale * 1.25)
                Circle()
                    .fill(RadialGradient(colors: [tint.opacity(0.75), tint.opacity(0.1)], center: .center,
                                         startRadius: 0, endRadius: 70))
                    .scaleEffect(s.scale)
            }
            .frame(width: 140, height: 140)
            Text(s.label)
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(.white.opacity(0.7))
        }
    }
}

// MARK: - Body

private struct SymbolGuide: View {
    let symbol: String
    let tint: Color

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 76, weight: .light))
            .foregroundStyle(tint)
            .symbolEffect(.breathe.pulse, options: .repeating)
    }
}

private func easeInOut(_ x: Double) -> Double {
    let x = min(1, max(0, x))
    return x < 0.5 ? 2 * x * x : 1 - pow(-2 * x + 2, 2) / 2
}
