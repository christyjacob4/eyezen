import SwiftUI

/// The colours a guide is drawn in, for the ground it's on.
struct GuideInks {
    let main: Color
    let accent: Color
    let soft: Color

    /// On sky, leaf, sun or pale.
    static let onPaint = GuideInks(main: Paint.ink, accent: Paint.sun, soft: Paint.cream)
    /// On the night meadow and the other dark backdrops.
    static let onDark = GuideInks(main: Paint.cream, accent: Paint.sun, soft: Color(hex: 0x7F9BC9))
}

/// An exercise acted out on a dot display, 44 dots by 34. Everything is worked out from `elapsed`,
/// so it keeps in step with the countdown and is cheap to draw.
struct ExerciseGuideView: View {
    let style: GuideStyle
    /// Seconds into the exercise, or nil for a telling still moment.
    let elapsed: TimeInterval?
    var inks: GuideInks = .onPaint

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static let columns = 44, rows = 34

    var body: some View {
        Canvas { context, size in
            // With Reduce Motion, each guide holds a still moment; the ring still counts down.
            let t = (reduceMotion ? nil : elapsed) ?? DotGuides.stillMoment(style)
            let pitch = min(size.width / CGFloat(Self.columns), size.height / CGFloat(Self.rows))
            let left = (size.width - pitch * CGFloat(Self.columns)) / 2, top = (size.height - pitch * CGFloat(Self.rows)) / 2
            var paths: [DotGuides.Ink: Path] = [:]
            for y in 0..<Self.rows {
                for x in 0..<Self.columns {
                    guard let spot = DotGuides.spot(style, Double(x), Double(y), t), spot.size > 0.06 else { continue }
                    paths[spot.ink, default: Path()].addDot(CGPoint(x: left + (CGFloat(x) + 0.5) * pitch, y: top + (CGFloat(y) + 0.5) * pitch),
                                                            pitch * 0.88 * min(1, spot.size))
                }
            }
            for (ink, path) in paths {
                context.fill(path, with: .color(ink == .main ? inks.main : ink == .accent ? inks.accent : inks.soft))
            }
        }
        .accessibilityHidden(true)
    }
}

/// The guides, each a function from a dot's place and the time to its ink and size. Pure, so
/// they're unit-tested.
nonisolated enum DotGuides {
    enum Ink: Hashable, Sendable { case main, accent, soft }
    typealias Spot = (ink: Ink, size: Double)

    private static let middle = (x: 21.5, y: 16.5)

    static func spot(_ style: GuideStyle, _ x: Double, _ y: Double, _ t: Double) -> Spot? {
        switch style {
        case .distance: distance(x, y, t)
        case .blink: blink(x, y, t)
        case .movement: movement(x, y, t)
        case .nearFar: nearFar(x, y, t)
        case .breathe: breathe(x, y, t)
        case .stretch: stretch(x, y, t)
        case .hydrate: hydrate(x, y, t)
        case .walk: walk(x, y, t)
        }
    }

    static func stillMoment(_ style: GuideStyle) -> TimeInterval {
        switch style {
        case .distance: 6
        case .blink: 0
        case .movement: 2
        case .nearFar: 1
        case .breathe: 3.4
        case .stretch: 2.6
        case .hydrate: 1
        case .walk: 4.2
        }
    }

    /// What to do this second, for the guides that lead you through something.
    static func cue(_ style: GuideStyle, _ t: Double) -> String? {
        switch style {
        case .distance: return nil
        case .blink:
            let p = phase(t, blinkCycle)
            return p < 0.24 ? "Open" : p < 0.4 ? "Close" : p < 0.6 ? "Squeeze" : "Open wide"
        case .movement: return "Head still"
        case .nearFar: return phase(t, 8) < 0.43 || phase(t, 8) > 0.95 ? "Near: your thumb" : "Far: the horizon"
        case .breathe: return phase(t, 10) < 0.4 ? "Breathe in" : "Breathe out"
        case .stretch:
            let p = phase(t, 10)
            return p < 0.3 ? "Reach up tall" : p < 0.6 ? "Lean left" : p < 0.9 ? "Now right" : "And back"
        case .hydrate: return "A few slow sips"
        case .walk: return "Step away for a while"
        }
    }

    // MARK: Look into the distance

    /// Hills, a pine and a sun that sinks a little as you look.
    private static func distance(_ gx: Double, _ gy: Double, _ t: Double) -> Spot? {
        let x = gx - 3, y = gy - 4
        let sunk = min(1, t / 24) * 6
        guard x >= 0, x < 38, y < 26 else { return nil }
        let far = 15 + sin(x * 0.24 + 0.6) * 2.4 - cos(x * 0.11) * 1.5
        let near = 20.5 - sin(x * 0.13 + 1.1) * 2.6
        let trunk = abs(x - 8)
        let tier = y >= 6 && y <= 18 ? (y - 6).truncatingRemainder(dividingBy: 4) + 0.6 + ((y - 6) / 4).rounded(.down) * 0.7 : -1
        if trunk <= tier || (trunk < 1 && y > 17 && y < 22) || y >= near { return (.main, 1) }
        if y >= far { return (Int(x + y).isMultiple(of: 2) ? .soft : .main, 1) }
        if hypot(x - 26.5, y - 6.5 - sunk) < 5.6 { return (.accent, 1) }
        let drift = (t / 2.2).rounded(.down)
        for (cx, cy, wide) in [(15.0, 2.0, 3.0), (33.0, 7.0, 2.0)] {
            let dx = (x - cx - drift + 19).truncatingRemainder(dividingBy: 38)
            let along = abs((dx < 0 ? dx + 38 : dx) - 19)
            if (y == cy && along < wide - 1) || (y == cy + 1 && along < wide) { return (.soft, 1) }
        }
        return nil
    }

    // MARK: Blink reset

    static let blinkCycle = 3.2

    /// An eye that closes, squeezes and opens wide.
    private static func blink(_ x: Double, _ y: Double, _ t: Double) -> Spot? {
        let p = phase(t, blinkCycle)
        let lid = keyframes(p, [(0, 0), (0.24, 0), (0.38, 1), (0.6, 1), (0.74, -0.1), (1, 0)])
        let squeeze = keyframes(p, [(0, 0), (0.4, 0), (0.48, 1), (0.56, 1), (0.62, 0), (1, 0)])
        let dx = (x - middle.x) / (20.6 - 3 * squeeze)
        guard abs(dx) <= 1 else { return nil }
        let reach = 12.4 * pow(1 - dx * dx, 0.72)
        let low = middle.y + reach * (1 - 0.45 * max(0, lid))
        let high = middle.y - reach + max(-0.1, lid) * (low - middle.y + reach - 1.2)
        if lid > 0.93 {
            // Shut: a curved line, and lashes under it.
            if abs(y - low) < 0.95 + 0.4 * squeeze { return (.main, 1) }
            guard y > low, y < low + 3.6 else { return nil }
            let splay: Double = 1 + (y - low) * 0.03
            let lashes: [Double] = [-0.62, -0.31, 0, 0.31, 0.62]
            return lashes.contains { (lash: Double) -> Bool in abs(dx - lash * splay) < 0.028 } ? (.main, 1) : nil
        }
        guard y >= high - 0.5, y <= low + 0.5 else { return nil }
        if y < high + 1.15 || y > low - 1.15 || abs(dx) > 0.965 { return (.main, 1) }
        let away = hypot(x - middle.x, y - middle.y)
        if away < 2.9 { return (.accent, 1) }
        return away < 8.3 ? (.main, 1) : (.soft, 1)
    }

    // MARK: Follow the dot

    /// A dot looping a lying figure eight, with a fading tail and the path in small dots.
    private static func movement(_ x: Double, _ y: Double, _ t: Double) -> Spot? {
        func place(_ time: Double) -> (x: Double, y: Double) {
            let angle = 2 * Double.pi * time / 9
            return (middle.x + 18 * sin(angle), middle.y + 21 * sin(angle) * cos(angle))
        }
        let here = place(t)
        let away = hypot(x - here.x, y - here.y)
        if away < 3.4 { return (.accent, min(1, 1.5 - away / 3.4)) }
        for (lag, r) in [(0.22, 2.2), (0.42, 1.7), (0.62, 1.2)] {
            let past = place(t - lag)
            let d = hypot(x - past.x, y - past.y)
            if d < r { return (.main, 0.8 - 0.8 * lag) }
        }
        return onPath.contains(Int(x) + Int(y) * 100) ? (.main, 0.34) : nil
    }

    private static let onPath: Set<Int> = {
        var cells: Set<Int> = []
        for step in 0..<400 {
            let angle = 2 * Double.pi * Double(step) / 400
            let x = middle.x + 18 * sin(angle), y = middle.y + 21 * sin(angle) * cos(angle)
            cells.insert(Int(x.rounded()) + Int(y.rounded()) * 100)
        }
        return cells
    }()

    // MARK: Near and far

    /// A big soft disc, close up, that shrinks to one bright dot on the horizon and comes back.
    private static func nearFar(_ x: Double, _ y: Double, _ t: Double) -> Spot? {
        let p = phase(t, 8)
        let r = keyframes(p, [(0, 14), (0.38, 14), (0.5, 1.7), (0.9, 1.7), (1, 14)])
        let centre = (x: middle.x, y: keyframes(p, [(0, 16.5), (0.38, 16.5), (0.5, 18), (0.9, 18), (1, 16.5)]))
        let away = hypot(x - centre.x, y - centre.y)
        if away <= r {
            // Out of focus up close: the dots shrink towards the edge.
            let near = (r - 1.7) / 12.3
            return (r < 4 ? .accent : .main, 1 - near * 0.75 * pow(away / r, 1.6))
        }
        let horizon = keyframes(p, [(0, 0), (0.44, 0), (0.54, 1), (0.88, 1), (0.96, 0), (1, 0)])
        return y == 21 && horizon > 0.05 ? (.main, 0.42 * horizon) : nil
    }

    // MARK: Palming

    /// A disc of halftone that swells as you breathe in and settles as you breathe out.
    private static func breathe(_ x: Double, _ y: Double, _ t: Double) -> Spot? {
        let r = keyframes(phase(t, 10), [(0, 7), (0.4, 16.4), (1, 7)])
        let away = hypot(x - middle.x, y - middle.y)
        guard away < r else { return nil }
        if away < 1.8 { return (.accent, 1) }
        return (.soft, min(1, 0.2 + 1.25 * (1 - away / r)))
    }

    // MARK: Stand and stretch

    /// Someone reaching up, then leaning one way and the other.
    private static func stretch(_ x: Double, _ y: Double, _ t: Double) -> Spot? {
        let p = phase(t, 10)
        let reach = keyframes(p, [(0, 0), (0.18, 1), (0.92, 1), (1, 0)])
        let lean = keyframes(p, [(0, 0), (0.3, 0), (0.42, -1), (0.54, -1), (0.72, 1), (0.84, 1), (0.95, 0), (1, 0)]) * 15 * .pi / 180
        func line(_ ax: Double, _ ay: Double, _ bx: Double, _ by: Double, _ r: Double, _ px: Double, _ py: Double) -> Bool {
            let vx = bx - ax, vy = by - ay
            let along = min(1, max(0, ((px - ax) * vx + (py - ay) * vy) / (vx * vx + vy * vy)))
            return hypot(px - ax - along * vx, py - ay - along * vy) < r
        }
        // Legs stay put.
        for side in [-1.0, 1] where line(middle.x + side * 1.4, 21.5, middle.x + side * 4, 32.4, 1.25, x, y) || (y > 31.6 && y < 33 && abs(x - middle.x - side * 5) < 1.7) {
            return (.main, 1)
        }
        // Everything above the hips leans together.
        let hx = x - middle.x, hy = y - 21.5
        let ux = middle.x + hx * cos(-lean) - hy * sin(-lean), uy = 21.5 + hx * sin(-lean) + hy * cos(-lean)
        if hypot(ux - middle.x, uy - 8.2) < 2.9 { return (.main, 1) }
        if line(middle.x, 13.6, middle.x, 21.5, 2.3, ux, uy) { return (.main, 1) }
        for side in [-1.0, 1] {
            let angle = (75 - 137 * reach) * .pi / 180
            let ex = middle.x + side * (3 + 5.4 * cos(angle)), ey = 13 + 5.4 * sin(angle)
            let hand = (75 - 157 * reach) * .pi / 180
            let gx = ex + side * 5.2 * cos(hand), gy = ey + 5.2 * sin(hand)
            if hypot(ux - gx, uy - gy) < 1.25 { return (.accent, 1) }
            if line(middle.x + side * 2, 13, ex, ey, 1.1, ux, uy) || line(ex, ey, gx, gy, 1.05, ux, uy) { return (.main, 1) }
        }
        return nil
    }

    // MARK: Grab some water

    /// A glass that empties a sip at a time, then fills again.
    private static func hydrate(_ x: Double, _ y: Double, _ t: Double) -> Spot? {
        guard y >= 3, y <= 31 else { return nil }
        let half = 10.5 - (y - 3) / 28 * 3.4
        let across = abs(x - middle.x)
        guard across <= half else { return nil }
        if across > half - 1.35 || y > 29.6 { return (.main, 1) }
        let level = keyframes(phase(t, 12), [(0, 7), (0.1, 7), (0.18, 11), (0.3, 11), (0.38, 15.5), (0.5, 15.5), (0.58, 20), (0.78, 20), (0.94, 7), (1, 7)])
        let surface = level + sin(x * 0.7 + t * 2.4) * 0.55
        return y >= surface && across < half - 2.2 ? (.soft, y < surface + 1 ? 0.8 : 1) : nil
    }

    // MARK: Take a short walk

    /// Footprints, one after another, heading off up the hill.
    private static func walk(_ x: Double, _ y: Double, _ t: Double) -> Spot? {
        for step in 0..<7 {
            // The first is already down when the exercise starts.
            let begin = Double(step) * 0.6 - 0.4
            let shown = keyframes(phase(t - begin, 7), [(0, 0), (0.05, 1), (0.6, 1), (0.8, 0), (1, 0)])
            guard t >= begin, shown > 0.05 else { continue }
            let left = step.isMultiple(of: 2)
            let cx = 8 + Double(step) * 4.6 + (left ? -1.6 : 1.6), cy = 29 - Double(step) * 3.9 + (left ? -1.4 : 1.8)
            // Turned to point the way you're walking.
            let angle = 48 * Double.pi / 180
            let dx = x - cx, dy = y - cy
            let ux = dx * cos(-angle) - dy * sin(-angle), uy = dx * sin(-angle) + dy * cos(-angle)
            let sole = hypot(ux / 1.65, (uy + 1) / 2.4) < 1, heel = hypot(ux / 1.15, (uy - 3.1) / 1.2) < 1
            if sole || heel { return (.main, shown) }
        }
        return nil
    }

    /// Where `t` is in a repeating cycle, from 0 to 1.
    static func phase(_ t: Double, _ cycle: Double) -> Double {
        let p = t.truncatingRemainder(dividingBy: cycle) / cycle
        return p < 0 ? p + 1 : p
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

// MARK: - The ring

/// The guide inside a ring of dots, one for each second (or a share of a longer step). They go
/// out one by one, clockwise from the top.
struct GuideInRing: View {
    let style: GuideStyle
    /// Nil before it starts: a full ring and a still picture.
    let elapsed: TimeInterval?
    let duration: TimeInterval
    var inks: GuideInks = .onPaint
    var showsCue = true

    var body: some View {
        GeometryReader { geometry in
            let side = min(geometry.size.width, geometry.size.height)
            let dot = side * 0.027
            let count = Int(min(60, max(8, duration)).rounded())
            let left = max(0, 1 - (elapsed ?? 0) / max(duration, 0.1))
            ZStack {
                Canvas { context, size in
                    let centre = CGPoint(x: size.width / 2, y: size.height / 2), radius = side / 2 - dot
                    var on = Path(), off = Path()
                    let gone = (1 - left) * Double(count)
                    for index in 0..<count {
                        let angle = 2 * Double.pi * (Double(index) + 0.5) / Double(count) - .pi / 2
                        let point = CGPoint(x: centre.x + radius * cos(angle), y: centre.y + radius * sin(angle))
                        let spent = min(1, max(0, gone - Double(index)))
                        if spent < 1 { on.addDot(point, dot * 1.5 * (1 - 0.6 * spent)) } else { off.addDot(point, dot * 0.6) }
                    }
                    context.fill(off, with: .color(inks.main.opacity(0.45)))
                    context.fill(on, with: .color(inks.main))
                }
                ExerciseGuideView(style: style, elapsed: elapsed, inks: inks)
                    .frame(width: side * 0.68, height: side * 0.53)
                    .offset(y: showsCue ? -side * 0.035 : 0)
                if showsCue, let cue = DotGuides.cue(style, elapsed ?? 0) {
                    Text(cue)
                        .font(.heading(max(13, side * 0.046)))
                        .foregroundStyle(inks.main)
                        .offset(y: side * 0.325)
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
    }
}
