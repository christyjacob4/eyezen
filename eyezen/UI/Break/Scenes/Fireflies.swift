import Foundation

nonisolated extension BreakScene {
    static let fireflies = BreakScene(ground: 0x17211C, text: 0xFFF9EC, words: .upper, loop: "fireflies", tone: .night) { field, moment in
        Fireflies.draw(&field, moment)
    }
}

private nonisolated enum Fireflies {
    static let trees = Ink.mix(Ink.ink, Ink.deep, 0.32)
    static let halo = Ink.mix(Ink.ink, Ink.sun, 0.55)
    static let flies = 12

    /// A layer of grass: where the ground starts, how tall, the spacing, colours, dot size.
    struct Grass {
        var base: Double
        var tall: Double
        var gap: Double
        var color: UInt32
        var tip: UInt32
        var size: Double
    }

    /// Three layers of grass, the farthest first.
    static let grass: [Grass] = [
        Grass(base: 0.8, tall: 0.1, gap: 2.2, color: Ink.mix(Ink.ink, Ink.deep, 0.45), tip: Ink.mix(Ink.ink, Ink.deep, 0.65), size: 0.5),
        Grass(base: 0.87, tall: 0.11, gap: 2.4, color: Ink.mix(Ink.ink, Ink.deep, 0.68), tip: Ink.mix(Ink.ink, Ink.deep, 0.9), size: 0.66),
        Grass(base: 0.94, tall: 0.1, gap: 2.7, color: Ink.mix(Ink.ink, Ink.deep, 0.8), tip: Ink.mix(Ink.ink, Ink.deep, 0.95), size: 0.72),
    ]

    /// What a frame shares between its parts.
    struct Frame {
        var columns: Double
        var rows: Double
        var t: Double
        var dim: Double
    }

    /// Dimmer towards the left and right edges.
    static func edge(_ x: Double, _ columns: Double) -> Double {
        0.55 + 0.45 * min(1, (1 - abs(x / columns - 0.5) * 2) * 2.2)
    }

    /// A breeze that passes now and then: a slow wave going across, mostly calm between.
    static func breeze(_ x: Double, _ f: Frame) -> Double {
        clamp((noise(f.t * 0.07 - (x / f.columns) * 1.6, 7) - 0.5) * 3)
    }

    static func sway(_ x: Double, _ k: Double, _ f: Frame) -> Double {
        sin(x * 0.05 - f.t * 0.5 + k) * 0.25 + breeze(x, f) * 0.9
    }

    static func draw(_ field: inout DotField, _ moment: BreakScene.Moment) {
        let columns = Double(field.columns)
        let rows = Double(field.rows)
        let dim = moment.arrive * (1 - moment.leave)
        if dim <= 0.01 { return }
        let frame = Frame(columns: columns, rows: rows, t: moment.t, dim: dim)
        drawTrees(&field, frame)
        drawBlades(&field, 0, frame)
        drawBlades(&field, 1, frame)
        drawFlies(&field, frame)
        drawBlades(&field, 2, frame)
    }

    /// Trees far behind: small dark pointed tops that thin out downwards until they meet the grass.
    private static func drawTrees(_ field: inout DotField, _ f: Frame) {
        let line = f.rows * 0.62
        let meet = f.rows * 0.82
        for x in 0..<field.columns {
            let xx = Double(x)
            let tree = (xx / 6).rounded(.down)
            let across = 1 - abs(((xx / 6).truncatingRemainder(dividingBy: 1)) * 2 - 1)
            let top = line - (3 + 7 * chance(tree, 5)) * (0.35 + 0.65 * across) - 3 * ridge(xx * 0.03, 4)
            let shade = 0.52 * f.dim * edge(xx, f.columns)
            var y = max(0, Int(top.rounded(.down)))
            while Double(y) < meet {
                let thin = 1 - 0.92 * smooth((Double(y) - line) / (meet - line))
                field.dot(xx, Double(y), thin * shade, trees)
                y += 1
            }
        }
    }

    private static func drawBlades(_ field: inout DotField, _ k: Int, _ f: Frame) {
        let l = grass[k]
        let kk = Double(k)
        func ground(_ x: Double) -> Double { f.rows * l.base - (ridge(x * 0.016 + kk * 9, kk * 13) - 0.4) * f.rows * 0.05 }
        let below = k == 2 ? f.rows : f.rows * grass[k + 1].base + 3
        for x in 0..<field.columns {
            let xx = Double(x)
            let shade = edge(xx, f.columns)
            let surface = ground(xx)
            var y = Int(surface.rounded(.down))
            while Double(y) < below {
                let yy = Double(y)
                field.dot(xx, yy, l.size * f.dim * shade * (yy > surface + 6 ? 0.8 : 1), l.color)
                y += 1
            }
        }
        var j = -2.0
        while j * l.gap < f.columns + 2 {
            defer { j += 1 }
            let root = (j + chance(j, kk * 7) * 0.9) * l.gap
            let tallness = pow(chance(j, kk * 7 + 1), 1.5)
            let tall = f.rows * l.tall * (0.3 + 0.7 * tallness) * (0.7 + 0.5 * noise(root * 0.05, kk * 3 + 2))
            let lean = (chance(j, kk * 7 + 2) - 0.5) * 0.6 + sway(root, kk, f)
            let base = ground(root)
            var up = 0.0
            while up < tall {
                let u = up / tall
                let x = root + lean * pow(u, 1.8) * tall * 0.5
                let size = l.size * (1 - 0.6 * u) * f.dim * edge(x, f.columns)
                field.dot(x, base - up, size, u > 0.7 ? l.tip : l.color)
                up += 0.95
            }
        }
    }

    /// Fireflies: each glows for four to six seconds, then rests, on its own beat.
    private static func drawFlies(_ field: inout DotField, _ f: Frame) {
        for i in 0..<flies {
            let n = Double(i)
            let glowFor = 4 + 2 * chance(n, 1)
            let period = glowFor + 1 + 4 * chance(n, 2)
            let u = (f.t + period * chance(n, 3)).truncatingRemainder(dividingBy: period) / glowFor
            if u >= 1 { continue }
            let pulse = sin(Double.pi * u)
            let glow = pulse * pulse * f.dim
            let homeX = f.columns * (0.1 + 0.8 * chance(n, 4))
            let homeY = f.rows * (0.43 + 0.35 * chance(n, 5))
            let x = homeX + sin(f.t * (0.12 + 0.1 * chance(n, 6)) + n * 2) * f.columns * 0.04 + sin(f.t * 0.31 + n) * 1.2
            let y = homeY + cos(f.t * (0.1 + 0.08 * chance(n, 7)) + n * 3) * f.rows * 0.03
            // A soft glow: every cell near it gets a dot that shrinks smoothly with distance.
            for gy in Int((y - 3.5).rounded(.down))...Int((y + 3.5).rounded(.up)) {
                for gx in Int((x - 3.5).rounded(.down))...Int((x + 3.5).rounded(.up)) {
                    let near = 1 - hypot(Double(gx) - x, Double(gy) - y) / 3.6
                    if near > 0 {
                        let size = min(1, 1.15 * pow(near, 1.7)) * glow
                        field.dot(Double(gx), Double(gy), size, Ink.mix(halo, Ink.sun, (near - 0.25) / 0.5))
                    }
                }
            }
        }
    }
}
