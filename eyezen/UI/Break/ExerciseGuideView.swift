import SwiftUI

/// The break screen's ink: a warm off-white on dark paper, with one jade accent.
enum Ink {
    static let color = Color(hex: 0xE9E2D6)
    static let jade = Color(hex: 0x9CC5B0)
    static let paper = Color(hex: 0x1C1A17)
}

/// An exercise's guide, drawn in ink inside an ensō that paints itself over the step: the
/// circle is the time. Everything is worked out from `elapsed`, so it keeps in step with the
/// countdown and is cheap to draw.
struct ExerciseGuideView: View {
    let style: GuideStyle
    let elapsed: TimeInterval
    let duration: TimeInterval

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// The space the guides are drawn in; the canvas scales it to fit.
    static let design = CGSize(width: 560, height: 400)

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width / Self.design.width, size.height / Self.design.height)
            context.translateBy(x: (size.width - Self.design.width * scale) / 2,
                                y: (size.height - Self.design.height * scale) / 2)
            context.scaleBy(x: scale, y: scale)

            let progress = duration > 0 ? min(1, max(0, elapsed / duration)) : 1
            Enso.draw(in: context, progress: progress)

            // With Reduce Motion, each guide holds a still moment; the ensō still fills.
            let t = reduceMotion ? Self.stillMoment(style) : elapsed
            switch style {
            case .distance: InkGuides.distance(context, t)
            case .blink: InkGuides.blink(context, t)
            case .movement: InkGuides.movement(context, t)
            case .nearFar: InkGuides.nearFar(context, t)
            case .breathe: InkGuides.breathe(context, t)
            case .stretch: InkGuides.stretch(context, t)
            case .hydrate: InkGuides.hydrate(context, t)
            case .walk: InkGuides.walk(context, t)
            }
        }
        .accessibilityHidden(true)
    }

    private static func stillMoment(_ style: GuideStyle) -> TimeInterval {
        switch style {
        case .distance: 8
        case .blink: 0
        case .movement: 2
        case .nearFar: 1
        case .breathe: 4
        case .stretch: 3
        case .hydrate: 1.8
        case .walk: 4.2
        }
    }
}

// MARK: - The ensō

/// A brush circle, open at the top left, painted clockwise as `progress` goes from 0 to 1. The
/// stroke presses in at the start, swells and eases along the way, and thins towards its tail.
enum Enso {
    static let center = CGPoint(x: 280, y: 200)
    static let radius: CGFloat = 170
    /// Just left of twelve o'clock.
    static let start = -100.0
    static let sweep = 330.0

    static func draw(in context: GraphicsContext, progress: Double, weight: CGFloat = 8) {
        let drawn = sweep * min(1, max(0, progress))
        guard drawn > 0.2 else { return }

        /// Half the stroke's width at an angle along the circle: it presses in at the start,
        /// swells and eases with the brush, and thins towards the tail.
        func halfWidth(_ angle: Double) -> CGFloat {
            let along = (angle - start) / sweep
            let pressure = 0.82 + 0.18 * sin(along * 9 + 1.3) + 0.04 * sin(angle * 0.21)
            let taper = min(1, 0.55 + along * 12) * (1 - 0.6 * pow(along, 3))
            return weight * pressure * taper / 2
        }
        func point(_ angle: Double, _ r: CGFloat) -> CGPoint {
            CGPoint(x: center.x + r * cos(angle * .pi / 180), y: center.y + r * sin(angle * .pi / 180))
        }

        // One filled outline, its edges following the brush's width, so the stroke is smooth.
        let steps = max(4, Int(drawn))
        let angles = (0...steps).map { start + drawn * Double($0) / Double(steps) }
        var stroke = Path()
        stroke.move(to: point(angles[0], radius + halfWidth(angles[0])))
        for angle in angles.dropFirst() { stroke.addLine(to: point(angle, radius + halfWidth(angle))) }
        for angle in angles.reversed() { stroke.addLine(to: point(angle, radius - halfWidth(angle))) }
        stroke.closeSubpath()

        context.drawLayer { layer in
            // Filled opaque and faded as one, so the rounded ends don't show through the body.
            layer.opacity = 0.88
            layer.fill(stroke, with: .color(Ink.color))
            for angle in [angles[0], angles[angles.count - 1]] {
                let end = point(angle, radius), r = halfWidth(angle)
                layer.fill(Path(ellipseIn: CGRect(x: end.x - r, y: end.y - r, width: r * 2, height: r * 2)), with: .color(Ink.color))
            }
        }
        // A dry edge just outside, trailing a little behind.
        let dry = max(0, drawn - 18)
        guard dry > 0.2 else { return }
        var edge = Path()
        edge.addArc(center: center, radius: radius + 5, startAngle: .degrees(start + 4), endAngle: .degrees(start + 4 + dry * 0.94), clockwise: false)
        context.stroke(edge, with: .color(Ink.color.opacity(0.22)), style: StrokeStyle(lineWidth: 2, lineCap: .round))
    }
}

/// The whole circle on its own, filling its frame: a break that's done.
struct FinishedEnso: View {
    var weight: CGFloat = 8

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width, size.height) / (Enso.radius * 2 + 40)
            context.translateBy(x: size.width / 2 - Enso.center.x * scale, y: size.height / 2 - Enso.center.y * scale)
            context.scaleBy(x: scale, y: scale)
            Enso.draw(in: context, progress: 1, weight: weight)
        }
        .accessibilityHidden(true)
    }
}

// MARK: - The guides

/// Each exercise in a few strokes of ink, drawn in the 560 × 400 design space.
private enum InkGuides {
    static let ink = Ink.color
    static let middle = CGPoint(x: 280, y: 196)

    // MARK: Look into the distance

    /// A horizon draws itself, far hills settle in, mist drifts, and a small jade point
    /// appears far off for the eyes to rest on.
    static func distance(_ context: GraphicsContext, _ t: Double) {
        let hills = min(1, max(0, (t - 0.8) / 3)) * 0.13
        if hills > 0 {
            var path = Path()
            path.move(to: CGPoint(x: 172, y: 222))
            for (x, y) in [(212, 194), (236, 207), (268, 172), (300, 200), (324, 186), (364, 214), (388, 222)] {
                path.addLine(to: CGPoint(x: x, y: y))
            }
            path.closeSubpath()
            context.fill(path, with: .color(ink.opacity(hills)))
        }

        let drawn = ease(min(1, t / 2.6))
        var horizon = Path()
        horizon.move(to: CGPoint(x: 150, y: 222))
        horizon.addLine(to: CGPoint(x: 150 + 260 * drawn, y: 222))
        context.stroke(horizon, with: .color(ink.opacity(0.7)), style: StrokeStyle(lineWidth: 2.4, lineCap: .round))

        for (y, width, left, reach, period, phase) in [(240.0, 280.0, 140.0, 22.0, 14.0, 0.0), (259.0, 200.0, 180.0, 16.0, 19.0, Double.pi)] {
            let x = left + reach * sin(2 * .pi * t / period + phase)
            let band = CGRect(x: x, y: y - 6, width: width, height: 12)
            context.fill(Path(roundedRect: band, cornerRadius: 6),
                         with: .linearGradient(Gradient(colors: [ink.opacity(0), ink.opacity(0.13), ink.opacity(0)]),
                                               startPoint: CGPoint(x: band.minX, y: y), endPoint: CGPoint(x: band.maxX, y: y)))
        }

        let point = min(1, max(0, (t - 2.4) / 1.6))
        if point > 0 {
            let r = 3.5 + 1.1 * (t > 4 ? (0.5 - 0.5 * cos(2 * .pi * (t - 4) / 5)) : 0)
            dot(context, CGPoint(x: 268, y: 158), r, Ink.jade.opacity(point))
        }
        cue(context, "Let your eyes rest far away", min(1, t / 1.5), y: 300)
    }

    // MARK: Blink reset

    /// A drop of ink that shrinks as you close your eyes, tightens as you squeeze, then blooms
    /// outward as you open wide.
    static func blink(_ context: GraphicsContext, _ t: Double) {
        let p = phase(t, 3.2)
        let r = keyframes(p, [(0, 30), (0.25, 30), (0.38, 5), (0.49, 3.5), (0.6, 5), (0.78, 44), (1, 30)])
        let drop = CGRect(x: middle.x - r, y: middle.y - 4 - r, width: r * 2, height: r * 2)
        context.fill(Path(ellipseIn: drop),
                     with: .radialGradient(Gradient(stops: [.init(color: ink.opacity(0.95), location: 0),
                                                            .init(color: ink.opacity(0.7), location: 0.7),
                                                            .init(color: ink.opacity(0), location: 1)]),
                                           center: CGPoint(x: drop.midX, y: drop.midY), startRadius: 0, endRadius: r))
        if p > 0.64 {
            let grown = ease(min(1, max(0, (p - 0.66) / 0.34)), out: true)
            let ring = 44 + 64 * grown
            let opacity = p < 0.7 ? (p - 0.64) / 0.06 * 0.5 : 0.5 * (1 - (p - 0.7) / 0.3)
            context.stroke(Path(ellipseIn: CGRect(x: middle.x - ring, y: middle.y - 4 - ring, width: ring * 2, height: ring * 2)),
                           with: .color(ink.opacity(max(0, opacity))), lineWidth: 1.5)
        }
        // One after another, each gone before the next comes in.
        cue(context, "Close", window(p, 0.22, 0.38))
        cue(context, "Squeeze", window(p, 0.38, 0.58))
        cue(context, "Open wide", window(p, 0.58, 0.86))
    }

    // MARK: Follow the dot

    /// A drop of ink loops a lying figure eight, its trail fading behind it.
    static func movement(_ context: GraphicsContext, _ t: Double) {
        func point(_ time: Double) -> CGPoint {
            let angle = 2 * Double.pi * time / 9
            return CGPoint(x: 280 + 124 * sin(angle), y: 196 + 128 * sin(angle) * cos(angle))
        }
        var trace = Path()
        for i in 0...120 {
            let p = point(9 * Double(i) / 120)
            i == 0 ? trace.move(to: p) : trace.addLine(to: p)
        }
        context.stroke(trace, with: .color(ink.opacity(0.07)), lineWidth: 1.5)

        for (lag, r, opacity) in [(0.36, 3.0, 0.14), (0.24, 4.5, 0.24), (0.12, 6.0, 0.42)] {
            dot(context, point(t - lag), r, ink.opacity(opacity))
        }
        let here = point(t)
        dot(context, here, 18, Ink.jade.opacity(0.12))
        dot(context, here, 8, ink)
        cue(context, "Follow it, head still", 1)
    }

    // MARK: Near and far

    /// A soft blot of ink, near and out of focus, tightens into a crisp point far away, then
    /// comes back.
    static func nearFar(_ context: GraphicsContext, _ t: Double) {
        let p = phase(t, 8)
        let horizon = keyframes(p, [(0, 0), (0.42, 0), (0.52, 0.35), (0.9, 0.35), (1, 0)])
        if horizon > 0 {
            var line = Path()
            line.move(to: CGPoint(x: 176, y: 214))
            line.addLine(to: CGPoint(x: 384, y: 214))
            context.stroke(line, with: .color(ink.opacity(horizon)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
        }
        let r = keyframes(p, [(0, 80), (0.4, 80), (0.5, 12), (0.9, 12), (1, 80)])
        let near = keyframes(p, [(0, 0.5), (0.4, 0.5), (0.5, 0), (0.9, 0), (1, 0.5)])
        if near > 0.01 {
            context.drawLayer { layer in
                layer.addFilter(.blur(radius: 10))
                dot(layer, CGPoint(x: 280, y: 198), r, ink.opacity(near))
            }
        }
        let far = keyframes(p, [(0, 0), (0.44, 0), (0.5, 1), (0.9, 1), (0.96, 0), (1, 0)])
        if far > 0.01 { dot(context, CGPoint(x: 280, y: 206), 3.5, Ink.jade.opacity(far)) }
        cue(context, "Near: your thumb", keyframes(p, [(0, 1), (0.38, 1), (0.42, 0), (0.96, 0), (1, 1)]))
        cue(context, "Far: the horizon", keyframes(p, [(0, 0), (0.44, 0), (0.48, 1), (0.9, 1), (0.94, 0), (1, 0)]))
    }

    // MARK: Palming

    /// A wash of ink that swells as you breathe in and settles as you breathe out.
    static func breathe(_ context: GraphicsContext, _ t: Double) {
        let p = phase(t, 10)
        // A little above the middle, so the widest breath stays clear of the words.
        let middle = CGPoint(x: 280, y: 184)
        let r = keyframes(p, [(0, 52), (0.4, 100), (1, 52)])
        let rect = CGRect(x: middle.x - r, y: middle.y - r, width: r * 2, height: r * 2)
        context.fill(Path(ellipseIn: rect),
                     with: .radialGradient(Gradient(stops: [.init(color: ink.opacity(0.32), location: 0),
                                                            .init(color: ink.opacity(0.1), location: 0.6),
                                                            .init(color: ink.opacity(0), location: 1)]),
                                           center: middle, startRadius: 0, endRadius: r))
        let ring = keyframes(p, [(0, 76), (0.4, 114), (1, 76)])
        context.stroke(Path(ellipseIn: CGRect(x: middle.x - ring, y: middle.y - ring, width: ring * 2, height: ring * 2)),
                       with: .color(ink.opacity(0.22)), lineWidth: 1)
        dot(context, middle, 4, Ink.jade.opacity(0.8))
        cue(context, "Breathe in", keyframes(p, [(0, 1), (0.37, 1), (0.4, 0), (0.97, 0), (1, 1)]))
        cue(context, "Breathe out", keyframes(p, [(0, 0), (0.41, 0), (0.44, 1), (0.93, 1), (0.96, 0), (1, 0)]))
    }

    // MARK: Stand and stretch

    /// A stalk of bamboo grows tall, then sways one way and the other.
    static func stretch(_ context: GraphicsContext, _ t: Double) {
        let p = phase(t, 10)
        let tilt = keyframes(p, [(0, 0), (0.28, 0), (0.46, -9), (0.6, 0), (0.8, 9), (1, 0)])
        var stalk = context
        stalk.translateBy(x: 280, y: 300)
        stalk.rotate(by: .degrees(tilt))
        stalk.translateBy(x: -280, y: -300)

        let grown = ease(min(1, t / 2.4), out: true)
        var line = Path()
        line.move(to: CGPoint(x: 280, y: 300))
        line.addLine(to: CGPoint(x: 280, y: 300 - 216 * grown))
        stalk.stroke(line, with: .color(ink), style: StrokeStyle(lineWidth: 6, lineCap: .round))

        let joints = min(1, max(0, (t - 2) / 0.8))
        if joints > 0 {
            for y in [250.0, 190.0, 136.0] {
                var gap = Path()
                gap.move(to: CGPoint(x: 274, y: y))
                gap.addLine(to: CGPoint(x: 286, y: y))
                stalk.stroke(gap, with: .color(Ink.paper.opacity(joints)), lineWidth: 2.5)
            }
        }
        let leaves = min(1, max(0, (t - 2.2) / 1.2)) * 0.85
        if leaves > 0 {
            var leaf = Path()
            leaf.move(to: CGPoint(x: 283, y: 120))
            leaf.addCurve(to: CGPoint(x: 328, y: 84), control1: CGPoint(x: 300, y: 112), control2: CGPoint(x: 316, y: 100))
            leaf.move(to: CGPoint(x: 277, y: 168))
            leaf.addCurve(to: CGPoint(x: 238, y: 136), control1: CGPoint(x: 262, y: 160), control2: CGPoint(x: 248, y: 150))
            stalk.stroke(leaf, with: .color(ink.opacity(leaves)), style: StrokeStyle(lineWidth: 3, lineCap: .round))
        }
        cue(context, "Reach up tall", keyframes(p, [(0, 1), (0.26, 1), (0.29, 0), (0.97, 0), (1, 1)]), y: 328)
        cue(context, "Tilt your head left", window(p, 0.3, 0.58), y: 328)
        cue(context, "Now to the right", window(p, 0.62, 0.9), y: 328)
    }

    // MARK: Grab some water

    /// A drop falls and rings spread across still water.
    static func hydrate(_ context: GraphicsContext, _ t: Double) {
        let p = phase(t, 4)
        var surface = Path()
        surface.move(to: CGPoint(x: 150, y: 236))
        surface.addLine(to: CGPoint(x: 410, y: 236))
        context.stroke(surface, with: .color(ink.opacity(0.22)), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))

        let fall = p < 0.1 ? 0 : 102 * pow(min(1, (p - 0.1) / 0.22), 2)
        let shown = keyframes(p, [(0, 0), (0.1, 0.9), (0.3, 0.9), (0.33, 0), (1, 0)])
        if shown > 0.01 {
            var drop = Path()
            drop.move(to: CGPoint(x: 280, y: 96))
            drop.addCurve(to: CGPoint(x: 293, y: 127), control1: CGPoint(x: 288, y: 110), control2: CGPoint(x: 293, y: 119))
            drop.addArc(center: CGPoint(x: 280, y: 127), radius: 13, startAngle: .degrees(0), endAngle: .degrees(180), clockwise: false)
            drop.addCurve(to: CGPoint(x: 280, y: 96), control1: CGPoint(x: 267, y: 119), control2: CGPoint(x: 272, y: 110))
            context.fill(drop.offsetBy(dx: 0, dy: fall), with: .color(ink.opacity(shown)))
        }
        for (start, rx, ry, color, opacity) in [(0.32, 150.0, 24.0, ink, 0.6), (0.42, 100.0, 16.0, Ink.jade, 0.55)] where p > start {
            let q = ease((p - start) / (1 - start), out: true)
            let width = 2 + (rx - 2) * q, height = 0.5 + (ry - 0.5) * q
            context.stroke(Path(ellipseIn: CGRect(x: 280 - width, y: 236 - height, width: width * 2, height: height * 2)),
                           with: .color(color.opacity(opacity * (1 - q))), lineWidth: 1.4)
        }
        cue(context, "A few slow sips", 1)
    }

    // MARK: Take a short walk

    /// Footprints in ink appear one after another, heading off up the page.
    static func walk(_ context: GraphicsContext, _ t: Double) {
        let prints: [(Double, Double)] = [(200, 292), (210, 262), (243, 252), (252, 222), (286, 210), (295, 180), (329, 168), (338, 138)]
        for (i, (x, y)) in prints.enumerated() {
            let begin = Double(i) * 0.55
            guard t >= begin else { continue }
            let p = phase(t - begin, 6)
            let opacity = keyframes(p, [(0, 0), (0.06, 0.85), (0.5, 0.85), (0.75, 0), (1, 0)])
            guard opacity > 0.01 else { continue }
            let footprint = Path(ellipseIn: CGRect(x: -6, y: -9.5, width: 12, height: 19))
                .applying(CGAffineTransform(rotationAngle: 38 * .pi / 180))
                .offsetBy(dx: x, dy: y)
            context.fill(footprint, with: .color(ink.opacity(opacity)))
        }
        cue(context, "Step away for a while", 1, y: 322)
    }

    // MARK: Helpers

    static func cue(_ context: GraphicsContext, _ text: String, _ opacity: Double, y: CGFloat = 318) {
        guard opacity > 0.01 else { return }
        context.draw(Text(text)
                        .font(.system(size: 19, weight: .regular, design: .serif).italic())
                        .foregroundStyle(ink.opacity(0.78 * min(1, opacity))),
                     at: CGPoint(x: 280, y: y), anchor: .center)
    }

    static func dot(_ context: GraphicsContext, _ center: CGPoint, _ r: CGFloat, _ color: Color) {
        context.fill(Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: r * 2, height: r * 2)), with: .color(color))
    }

    /// Where `t` is in a repeating cycle, from 0 to 1.
    static func phase(_ t: Double, _ cycle: Double) -> Double {
        let p = t.truncatingRemainder(dividingBy: cycle) / cycle
        return p < 0 ? p + 1 : p
    }

    /// Fully shown from `start` to `end`, fading in and out over a short stretch either side.
    static func window(_ p: Double, _ start: Double, _ end: Double, fade: Double = 0.04) -> Double {
        keyframes(p, [(0, 0), (start, 0), (start + fade, 1), (end - fade, 1), (end, 0), (1, 0)])
    }
}

/// The value at `p` along keyframes, eased in and out between each pair.
nonisolated func keyframes(_ p: Double, _ frames: [(Double, Double)]) -> Double {
    guard let first = frames.first, let last = frames.last else { return 0 }
    if p <= first.0 { return first.1 }
    for (a, b) in zip(frames, frames.dropFirst()) where p <= b.0 {
        let span = b.0 - a.0
        let x = span > 0 ? (p - a.0) / span : 1
        return a.1 + (b.1 - a.1) * ease(x)
    }
    return last.1
}

/// Ease in and out (or just out), from 0 to 1.
nonisolated func ease(_ x: Double, out: Bool = false) -> Double {
    let x = min(1, max(0, x))
    if out { return 1 - pow(1 - x, 3) }
    return x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2
}
