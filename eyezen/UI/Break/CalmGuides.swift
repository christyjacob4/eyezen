import Foundation

/// The colours a guide is drawn in, for the ground it's on.
nonisolated struct CalmInks: Sendable {
    let ink: UInt32
    let soft: UInt32
    let faint: UInt32
    let accent: UInt32

    static let onDark = CalmInks(ink: Ink.cream, soft: 0x8A978F, faint: 0x3A4A42, accent: Ink.sun)
    static let onLight = CalmInks(ink: Ink.ink, soft: 0x5F7396, faint: 0x9DB6DE, accent: Ink.deep)
}

/// The exercises, acted out in dots: slow, with long rounded turns and one accent. Each shape is
/// drawn by dot size alone: a cell's size follows its distance from the shape's edge, so a shape
/// that moves a little only makes nearby dots a little bigger or smaller. As in website/lib/calm/guides.ts.
nonisolated enum CalmGuides {
    /// Draws a guide around a centre, in cells. `unit` is how many cells its size of 1 is.
    static func draw(_ style: GuideStyle, at t: Double, centre: (x: Double, y: Double), unit: Double, inks: CalmInks, dim: Double,
                     in field: inout DotField) {
        let wide = style == .distance
        let shape = shape(style, at: t, unit: unit)
        let reach = wide ? Double(field.columns) : (unit * 1.4).rounded(.up)
        let top = max(0, Int((centre.y - unit * 1.12).rounded(.down))), bottom = min(field.rows, Int((centre.y + unit * 1.12).rounded(.up)))
        let left = max(0, Int((centre.x - reach).rounded(.down))), right = min(field.columns, Int((centre.x + reach).rounded(.up)))
        guard top < bottom, left < right else { return }
        for y in top..<bottom {
            let py = (Double(y) + 0.5 - centre.y) / unit
            for x in left..<right {
                let px = (Double(x) + 0.5 - centre.x) / unit
                // Quieter towards the sides, so a picture never ends in a hard edge.
                let side = wide ? 1 : smooth((1.38 - abs(px)) / 0.35)
                shape(px, py) { size, tone in
                    field.dot(Double(x), Double(y), size * side * dim, inks.color(tone))
                }
            }
        }
    }

    /// What to do now.
    static func cue(_ style: GuideStyle, at t: Double) -> String {
        switch style {
        case .distance:
            return words(t, [(0, "Find something far away"), (7, "Let your eyes rest on it"), (14, "Soft eyes, slow breath")])
        case .blink:
            return "Close, squeeze, open wide"
        case .movement:
            return words(t, [(0, "Head still, eyes follow the dot"), (2, "Left, then right"), (6.3, "Up, then down"),
                             (12.6, "Across, both ways"), (21, "And rest")])
        case .nearFar:
            let p = cycle(t, 8)
            return p < 0.42 || p >= 0.92 ? "Near: your thumb" : "Far: the horizon"
        case .breathe:
            return cycle(t, 10) < 0.4 ? "Breathe in" : "Breathe out"
        case .stretch:
            let p = cycle(t, 12)
            if p < 0.2 { return "Reach up tall" }
            if p < 0.44 { return "Lean gently left" }
            return p < 0.78 ? "Now to the right" : "Arms down, breathe"
        case .hydrate:
            return cycle(t, 12) < 0.74 ? "A few slow sips" : "Fill it up again"
        case .walk:
            return t.truncatingRemainder(dividingBy: walkLength) < 11 ? "Step away from your desk" : "Daylight and distance help your eyes"
        }
    }

    /// A moment that shows the idea, for Reduce Motion and still pictures.
    static func stillMoment(_ style: GuideStyle) -> Double {
        switch style {
        case .distance: 8
        case .blink: 0.1
        case .movement: 3.4
        case .nearFar: 1
        case .breathe: 3.6
        case .stretch: 4.4
        case .hydrate: 5
        case .walk: 11
        }
    }

    // MARK: - Shapes

    fileprivate enum Tone { case ink, soft, faint, accent }

    /// Puts a dot in the cell: a share of its size, in a tone.
    private typealias Put = (_ size: Double, _ tone: Tone) -> Void
    /// What a guide puts in the cell at a place, in units from its middle: x to the right and y down.
    private typealias Shape = (_ px: Double, _ py: Double, _ put: Put) -> Void

    private static func shape(_ style: GuideStyle, at t: Double, unit: Double) -> Shape {
        switch style {
        case .distance: distance(t, unit)
        case .blink: blink(t, unit)
        case .movement: movement(t, unit)
        case .nearFar: nearFar(t, unit)
        case .breathe: breathe(t, unit)
        case .stretch: stretch(t, unit)
        case .hydrate: hydrate(t, unit)
        case .walk: walk(t, unit)
        }
    }

    /// A cell's share of size for a signed distance in cells, negative inside.
    private static func cover(_ d: Double) -> Double { clamp(0.5 - d) }

    private static func wave(_ x: Double) -> Double { 0.5 - 0.5 * cos(Double.pi * clamp(x)) }

    /// The value at `p` along keyframes, each pair joined by a long rounded turn.
    private static func keys(_ p: Double, _ frames: [(at: Double, value: Double)]) -> Double {
        guard let first = frames.first, let last = frames.last, p > first.at else { return frames.first?.value ?? 0 }
        for i in 1..<frames.count where p <= frames[i].at {
            let from = frames[i - 1], to = frames[i]
            return from.value + (to.value - from.value) * wave((p - from.at) / (to.at - from.at))
        }
        return last.value
    }

    private static func cycle(_ t: Double, _ length: Double) -> Double { t.truncatingRemainder(dividingBy: length) / length }

    /// How far a point is from a line between two others, in units.
    private static func line(_ ax: Double, _ ay: Double, _ bx: Double, _ by: Double, _ px: Double, _ py: Double) -> Double {
        let vx = bx - ax, vy = by - ay
        let length = vx * vx + vy * vy
        let along = clamp(((px - ax) * vx + (py - ay) * vy) / (length == 0 ? 1 : length))
        return hypot(px - ax - along * vx, py - ay - along * vy)
    }

    /// The words of the last line that has begun.
    private static func words(_ t: Double, _ list: [(from: Double, words: String)]) -> String {
        var now = list[0].words
        for line in list where t >= line.from { now = line.words }
        return now
    }

    // MARK: - Far off

    /// Two ridges and a sun that sinks a little as you look. Only the sun moves.
    private static func distance(_ t: Double, _ u: Double) -> Shape {
        let sunY = -0.5 + 0.34 * smooth(t / 30)
        return { px, py, put in
            let far = 0.02 + 0.09 * sin(px * 2.3 + 0.6) + 0.04 * sin(px * 5.1)
            let near = 0.5 + 0.11 * sin(px * 1.6 + 2.1) + 0.04 * sin(px * 3.7)
            let sun = (hypot(px - 0.45, py - sunY) - 0.2) * u
            let behind = (py - far) * u
            // The sun is cut by the far ridge.
            let sunSize = cover(max(sun, behind))
            if sunSize > 0.04 { return put(sunSize * 0.9, .accent) }
            let nearSize = cover((near - py) * u)
            // Both ridges thin out towards the ground.
            if nearSize > 0.04 { return put(nearSize * 0.86 * (1 - smooth((py - near) / 0.55)), .faint) }
            if behind > -0.5 { put(cover(-behind) * (0.7 - 0.4 * smooth((py - far) / 0.4)), .soft) }
        }
    }

    // MARK: - Blink

    /// An eye: open, close, squeeze, open wide. Two seconds each, fifteen in the thirty.
    private static func blink(_ t: Double, _ u: Double) -> Shape {
        let p = cycle(t, 2)
        let open = keys(p, [(0, 1), (0.14, 1), (0.38, 0), (0.68, 0), (0.9, 1.18), (1, 1)])
        let squeeze = keys(p, [(0, 0), (0.4, 0), (0.52, 1), (0.64, 1), (0.76, 0), (1, 0)])
        let half = 0.88 - 0.1 * squeeze
        let shut = 1 - min(1, open)
        func lens(_ px: Double) -> Double { pow(max(0, 1 - (px / half) * (px / half)), 0.78) }
        // The two lids at a place across the eye: they meet in a gentle curve when shut.
        func middle(_ px: Double) -> Double { 0.06 + (0.1 * shut + 0.03 * squeeze) * lens(px) }
        func upper(_ px: Double) -> Double { middle(px) - 0.56 * open * lens(px) * 0.62 }
        func lower(_ px: Double) -> Double { middle(px) + 0.56 * open * lens(px) * 0.38 }
        // Distance from an edge, in cells, allowing for how steep it is.
        func edge(_ f: (Double) -> Double, _ px: Double, _ py: Double) -> Double {
            let slope = (f(px + 0.01) - f(px - 0.01)) / 0.02
            return (py - f(px)) * u / hypot(1, slope)
        }
        let lid = 0.7 + 0.5 * squeeze + 0.4 * shut
        return { px, py, put in
            if abs(px) > half { return }
            let hi = edge(upper, px, py)
            let lo = edge(lower, px, py)
            let stroke = cover(min(abs(hi), abs(lo)) - lid)
            let inside = cover(max(-hi, lo))
            let centre = hypot(px, py - 0.06)
            let iris = cover((centre - 0.26) * u)
            let pupil = cover((centre - 0.1) * u)
            if stroke > 0.04 { return put(stroke * 0.92, .ink) }
            if inside > 0.04, pupil > 0.04 { return put(min(inside, pupil) * 0.9, .ink) }
            if inside > 0.04, iris > 0.04 { return put(min(inside, iris) * 0.9, .accent) }
            if inside > 0.04 { put(inside * 0.34, .faint) }
        }
    }

    // MARK: - Eye movements

    private static let stations: [(x: Double, y: Double)] = [
        (0, 0), (-0.9, 0), (0.9, 0), (0, -0.62), (0, 0.62), (-0.78, -0.55), (0.78, 0.55), (0.78, -0.55), (-0.78, 0.55),
    ]
    /// Centre, left, right, centre, up, down, centre, then across both ways and home.
    private static let route = [0, 1, 2, 0, 3, 4, 0, 5, 6, 7, 8, 0]
    private static let leg = 2.1
    private static let glide = 1.6

    /// One soft dot glides between six stations.
    private static func movement(_ t: Double, _ u: Double) -> Shape {
        let index = max(0, min(route.count - 2, Int((t / leg).rounded(.down))))
        let k = wave((t - Double(index) * leg) / glide)
        let a = stations[route[index]], b = stations[route[index + 1]]
        let dx = a.x + (b.x - a.x) * k, dy = a.y + (b.y - a.y) * k
        return { px, py, put in
            let here = cover((hypot(px - dx, py - dy) - 0.085) * u)
            if here > 0.04 { return put(here * 0.95, .accent) }
            for station in stations where abs(px - station.x) < 0.05 && abs(py - station.y) < 0.05 { return put(0.34, .faint) }
        }
    }

    // MARK: - Near and far

    /// A big soft disc close up that becomes one small point on the horizon, and back.
    private static func nearFar(_ t: Double, _ u: Double) -> Shape {
        let p = cycle(t, 8)
        let r = keys(p, [(0, 0.6), (0.35, 0.6), (0.5, 0.09), (0.85, 0.09), (1, 0.6)])
        let cy = keys(p, [(0, -0.05), (0.35, -0.05), (0.5, 0.2), (0.85, 0.2), (1, -0.05)])
        let horizon = keys(p, [(0, 0), (0.4, 0), (0.52, 1), (0.84, 1), (0.97, 0), (1, 0)])
        let blur = clamp((r - 0.12) / 0.5)
        return { px, py, put in
            let away = hypot(px, py - cy)
            let disc = cover((away - r) * u)
            if disc > 0.04 { return put(disc * 0.9 * (1 - 0.72 * blur * pow(away / r, 1.5)), .accent) }
            guard horizon > 0.02, abs(py - 0.28) * u < 0.5, abs(px) < 1 else { return }
            put(0.4 * horizon * (1 - smooth((abs(px) - 0.5) / 0.5) * 0.8), .soft)
        }
    }

    // MARK: - Palming

    /// A warm disc of halftone that swells as you breathe in and settles as you breathe out.
    private static func breathe(_ t: Double, _ u: Double) -> Shape {
        let p = cycle(t, 10)
        let r = p < 0.4 ? 0.48 + 0.44 * wave(p / 0.4) : 0.92 - 0.44 * wave((p - 0.4) / 0.6)
        let core = 0.1 + 0.05 * ((r - 0.48) / 0.44)
        return { px, py, put in
            let away = hypot(px, py)
            let body = cover((away - r) * u) * (0.16 + 0.7 * pow(1 - away / r, 1.2))
            let sun = cover((away - core) * u)
            guard sun > 0.04 || body > 0.04 else { return }
            put(body * (1 - sun), .soft)
            if sun > 0.04 { put(sun * 0.92, .accent) }
        }
    }

    // MARK: - Stretch

    /// Someone reaching up tall, leaning a little each way, and settling. Legs stay put.
    private static func stretch(_ t: Double, _ u: Double) -> Shape {
        let p = cycle(t, 12)
        let reach = keys(p, [(0, 0), (0.2, 1), (0.8, 1), (1, 0)])
        let sway = keys(p, [(0, 0), (0.26, 0), (0.37, -1), (0.45, -1), (0.62, 1), (0.7, 1), (0.8, 0), (1, 0)])
        let lean = sway * 14 * Double.pi / 180
        let hipY = 0.08
        let sinLean = sin(-lean), cosLean = cos(-lean)
        // The arms, which reach and so move: shoulder, elbow and wrist on each side.
        let arms = [-1.0, 1.0].map { s in
            (shoulder: s * 0.15,
             elbow: (x: s * (0.3 + 0.08 * reach), y: -0.06 - 0.5 * reach),
             wrist: (x: s * (0.32 - 0.06 * reach), y: 0.2 - 1.1 * reach))
        }
        return { px, py, put in
            var best = 9.0, hand = 9.0
            // Legs, which don't move.
            for s in [-1.0, 1.0] { best = min(best, line(s * 0.08, hipY + 0.06, s * 0.2, 0.92, px, py) - 0.062) }
            // Everything above the hips leans together: turn the cell back instead.
            let hx = px, hy = py - hipY
            let ux = hx * cosLean - hy * sinLean
            let uy = hx * sinLean + hy * cosLean + hipY
            best = min(best, line(0, -0.26, 0, hipY, ux, uy) - 0.14, hypot(ux, uy + 0.58) - 0.13)
            for arm in arms {
                let upper = line(arm.shoulder, -0.31, arm.elbow.x, arm.elbow.y, ux, uy) - 0.055
                let lower = line(arm.elbow.x, arm.elbow.y, arm.wrist.x, arm.wrist.y, ux, uy) - 0.05
                best = min(best, upper, lower)
                hand = min(hand, hypot(ux - arm.wrist.x, uy - arm.wrist.y) - 0.075)
            }
            let palm = cover(hand * u)
            if palm > 0.04 { return put(palm * 0.92, .accent) }
            let body = cover(best * u)
            if body > 0.04 { put(body * 0.92, .ink) }
        }
    }

    // MARK: - Hydrate

    /// A glass that empties a sip at a time, then fills slowly. The surface stays flat.
    private static func hydrate(_ t: Double, _ u: Double) -> Shape {
        let level = keys(cycle(t, 12), [(0, -0.5), (0.1, -0.5), (0.2, -0.3), (0.3, -0.3), (0.4, -0.08), (0.5, -0.08), (0.6, 0.14),
                                        (0.74, 0.14), (0.95, -0.5), (1, -0.5)])
        func half(_ py: Double) -> Double { 0.4 - 0.1 * ((py + 0.85) / 1.7) }
        return { px, py, put in
            if py < -0.9 || py > 0.92 { return }
            let across = half(py)
            let base = abs(py - 0.86) + (abs(px) < across ? 0 : 9)
            let wall = min(abs(abs(px) - across), base) - 0.022
            let rim = py < 0.86 || abs(px) < across + 0.02 ? cover(wall * u) : 0
            if rim > 0.04 { return put(rim * 0.9, .ink) }
            guard abs(px) < across - 0.045, py < 0.82 else { return }
            let wet = cover((level - py) * u)
            if wet > 0.04 { put(wet * 0.84, .accent) }
        }
    }

    // MARK: - Walk

    private static let steps = 7
    private static let pace = 2.1
    private static let walkLength = 20.0

    /// Footprints that come up one at a time along a path to a low sun.
    private static func walk(_ t: Double, _ u: Double) -> Shape {
        struct Print { var x: Double, y: Double, grown: Double }
        let q = t.truncatingRemainder(dividingBy: walkLength)
        let fade = 1 - wave((q - 17) / 2.5)
        let prints = (0..<steps).map { i -> Print in
            let along = Double(i) / Double(steps - 1)
            let side = i % 2 == 0 ? -1.0 : 1.0
            return Print(x: -0.72 + 1.3 * along + side * 0.045, y: 0.72 - 1.3 * along + side * 0.075,
                         grown: wave((q - 1.2 - Double(i) * pace) / 1.6) * fade)
        }
        let sun = (0.05 + 0.06 * clamp(q / (1.2 + Double(steps) * pace))) * fade + 0.02
        let angle = -48 * Double.pi / 180
        let sinA = sin(angle), cosA = cos(angle)
        return { px, py, put in
            let s = cover((hypot(px - 0.66, py + 0.72) - sun) * u)
            if s > 0.04 { return put(s * 0.9, .accent) }
            for step in prints {
                if step.grown < 0.03 || abs(px - step.x) > 0.2 || abs(py - step.y) > 0.2 { continue }
                let dx = px - step.x, dy = py - step.y
                let ux = dx * cosA - dy * sinA
                let uy = dx * sinA + dy * cosA
                let sole = (hypot(ux / 0.07, (uy + 0.02) / 0.105) - 1) * 0.07
                let heel = (hypot(ux / 0.045, (uy - 0.12) / 0.05) - 1) * 0.045
                let size = cover(min(sole, heel) * u) * 0.9 * step.grown
                if size > 0.04 { return put(size, .ink) }
            }
        }
    }
}

nonisolated private extension CalmInks {
    func color(_ tone: CalmGuides.Tone) -> UInt32 {
        switch tone {
        case .ink: ink
        case .soft: soft
        case .faint: faint
        case .accent: accent
        }
    }
}
