import Foundation

nonisolated extension BreakScene {
    static let deep = BreakScene(ground: 0x12294F, text: 0xFFF9EC, words: .upper, loop: "deep", tone: .night) { field, moment in
        Deep.draw(&field, moment)
    }
}

private nonisolated enum Deep {
    /// Brightest to dimmest for the near jellyfish, then the same for the two far ones, then the rays.
    static let palette: [UInt32] = [Ink.cream, Ink.pale, Ink.sky, Ink.blue, 0x5A86C8, 0x456FB0, 0x34568F, 0x2A4A80, 0x24508F]
    static let far = 4
    static let rayTone: UInt8 = 8

    /// What each cell of the frame will show: one dot, the biggest of whatever lands there.
    /// Sizes are kept as 32-bit numbers, as on the website, so the two draw the same.
    struct Layer {
        var wide: Int
        var high: Int
        var size: [Float]
        var tone: [UInt8]

        init(wide: Int, high: Int) {
            self.wide = wide
            self.high = high
            size = [Float](repeating: 0, count: wide * high)
            tone = [UInt8](repeating: 0, count: wide * high)
        }

        mutating func put(_ x: Int, _ y: Int, _ s: Double, _ shade: Int) {
            if x < 0 || y < 0 || x >= wide || y >= high || s <= 0.02 { return }
            let i = y * wide + x
            if s > Double(size[i]) {
                size[i] = Float(s)
                tone[i] = UInt8(shade)
            }
        }

        /// A soft round mark at a fractional place, so a thing that moves slowly never jumps from cell to cell.
        mutating func blob(_ x: Double, _ y: Double, _ reach: Double, _ s: Double, _ shade: Int) {
            let fx = Int(x.rounded(.down))
            let fy = Int(y.rounded(.down))
            let r = Int(reach.rounded(.up))
            for j in (fy - r)...(fy + r + 1) {
                for i in (fx - r)...(fx + r + 1) {
                    put(i, j, s * clamp(reach - hypot(Double(i) - x, Double(j) - y) + 0.5), shade)
                }
            }
        }
    }

    /// 0 at rest, 1 when the bell is squeezed shut: a quicker squeeze, then a long, easy opening.
    static func squeeze(_ p: Double) -> Double {
        let q = p - p.rounded(.down)
        return q < 0.4 ? 0.5 - 0.5 * cos((Double.pi * q) / 0.4) : 0.5 + 0.5 * cos((Double.pi * (q - 0.4)) / 0.6)
    }

    struct Jelly {
        /// Where the middle of the rim sits, as shares of the screen, and how big the bell is next to the big one.
        var x: Double
        var y: Double
        var scale: Double
        /// Seconds a pulse takes, and where in it the jellyfish starts.
        var period: Double
        var phase: Double
        var tentacles: Int
        /// The first colour in the palette for this one, and how bright its dots are.
        var base: Int
        var bright: Double
        var seed: Double
    }

    static let jellies: [Jelly] = [
        Jelly(x: 0.84, y: 0.44, scale: 0.26, period: 7.3, phase: 0.6, tentacles: 6, base: far, bright: 0.8, seed: 5),
        Jelly(x: 0.17, y: 0.52, scale: 0.34, period: 6.4, phase: 0.3, tentacles: 7, base: far, bright: 0.85, seed: 9),
        Jelly(x: 0.5, y: 0.65, scale: 1, period: 5, phase: 0, tentacles: 11, base: 0, bright: 1, seed: 2),
    ]

    static func draw(_ field: inout DotField, _ moment: BreakScene.Moment) {
        let columns = field.columns
        let rows = field.rows
        let width = Double(columns)
        let height = Double(rows)
        let dim = moment.arrive * (1 - moment.leave)
        if dim <= 0.01 { return }
        let t = moment.t
        var layer = Layer(wide: columns, high: rows)

        // Broad, faint rays leaning down from the top left.
        for k in 0..<4 {
            let kk = Double(k)
            let half = width * (0.05 + 0.012 * kk)
            let sway = width * 0.02 * sin(t * 0.03 + kk * 2)
            var y = 0
            while Double(y) < height * 0.85 {
                let yy = Double(y)
                let fade = pow(1 - yy / (height * 0.85), 1.5)
                let centre = width * (0.2 + 0.19 * kk) + yy * 0.28 + sway
                let first = max(0, Int((centre - half).rounded(.down)))
                let last = min(columns - 1, Int((centre + half).rounded(.up)))
                if first <= last {
                    for x in first...last {
                        let near = 1 - abs(Double(x) - centre) / half
                        if near > 0 { layer.put(x, y, 0.2 * near * near * fade, Int(rayTone)) }
                    }
                }
                y += 1
            }
        }

        // A few specks of drifting dust.
        for i in 0..<24 {
            let n = Double(i)
            let y = (chance(n, 2) * height + t * (0.5 + 0.5 * chance(n, 3))).truncatingRemainder(dividingBy: height)
            let x = chance(n, 1) * width + 3 * sin(t * 0.1 + n)
            layer.blob(x, y, 0.45, 0.45 * (sin((Double.pi * y) / height)).squareRoot(), 2)
        }

        for j in jellies { jelly(&layer, width, height, t, j) }

        for y in 0..<rows {
            for x in 0..<columns {
                let i = y * columns + x
                let s = Double(layer.size[i])
                if s > 0.03 { field.dot(Double(x), Double(y), min(1, s) * dim, palette[Int(layer.tone[i])]) }
            }
        }
    }

    private static func jelly(_ layer: inout Layer, _ columns: Double, _ rows: Double, _ t: Double, _ j: Jelly) {
        let R0 = min(columns * 0.17, rows * 0.26) * j.scale
        let H0 = R0 * 0.78
        let p = t / j.period + j.phase
        let c = squeeze(p)
        func lift(_ lag: Double) -> Double { R0 * 0.2 * squeeze(p - 0.08 - lag) }
        let R = R0 * (1 - 0.18 * c)
        let Hb = H0 * (1 + 0.15 * c)
        let concave = 0.32 + 0.14 * c
        let cx = columns * j.x + R0 * 0.06 * sin(t * 0.06 + j.seed)
        let home = rows * j.y
        let rim = home - lift(0)
        func tint(_ n: Int) -> Int { j.base + n }
        let dim = j.bright

        // Where the bell's top and underside lie above a given column.
        func q(_ dx: Double) -> Double { max(0, 1 - dx * dx).squareRoot() }
        func top(_ dx: Double, _ rimY: Double) -> Double { rimY - Hb * q(dx) }
        // The lip scallops a little, and the underside arches up into the bell.
        func under(_ dx: Double, _ rimY: Double) -> Double {
            max(rimY - concave * Hb * q(dx) + 0.6 * cos(dx * Double.pi * 9), top(dx, rimY) + 1.1)
        }

        // The tentacles, behind the bell: thin, pale near the top and fading to blue, trailing the pulse in slow waves.
        let length = rows * 0.36 * j.scale.squareRoot() * (j.scale < 1 ? 0.9 : 1)
        for i in 0..<j.tentacles {
            let ii = Double(i)
            let u = -0.9 + (1.8 * ii) / Double(j.tentacles - 1) + (chance(ii, j.seed) - 0.5) * 0.12
            let x0 = cx + u * R
            let y0 = under(u, home) + 0.3
            let long = length * (0.7 + 0.5 * chance(ii, j.seed + 1))
            let ph = chance(ii, j.seed + 2) * 6.28
            let steps = Int((long * 1.6).rounded(.up))
            for k in 0...steps {
                let s = Double(k) / Double(steps)
                let sway = R * 0.38 * pow(s, 1.1) * sin(s * 5.5 - t * 0.7 + ph) + R * 0.1 * s * sin(s * 11 - t * 1.1 + ph * 1.7)
                let x = x0 + u * R * 0.12 * s + sway
                let y = y0 + s * long - lift(0.3 * s)
                let fade = 1 - 0.55 * pow(s, 1.3)
                layer.blob(x, y, 0.5, 0.62 * fade * dim, tint(s < 0.22 ? 1 : s < 0.6 ? 2 : 3))
            }
        }

        // Four frilled arms hanging from the middle of the underside.
        for i in 0..<4 {
            let ii = Double(i)
            let u = -0.2 + ii * 0.133
            let x0 = cx + u * R
            let y0 = under(u, home) - Hb * 0.04
            let long = length * (0.52 + 0.14 * chance(ii, j.seed + 3))
            let ph = chance(ii, j.seed + 4) * 6.28
            let steps = Int((long * 1.6).rounded(.up))
            for k in 0...steps {
                let s = Double(k) / Double(steps)
                let x = x0 + R * 0.22 * s * sin(s * 6 - t * 0.6 + ph)
                let y = y0 + s * long - lift(0.25 * s)
                let frill = 1.1 + 0.35 * sin(s * 13 - t * 0.5 + ph)
                let reach = frill * (1 - 0.5 * s) * max(0.7, j.scale.squareRoot())
                layer.blob(x, y, reach, 0.8 * (1 - 0.4 * s) * dim, tint(s < 0.5 ? 0 : 1))
            }
        }

        // The bell: a dome with a thin lip, a bright upper edge, soft ribs and a pale highlight.
        // Distances to its two surfaces are measured across the ellipse, so a cell near the steep side changes slowly as the bell moves.
        let Ri = R * 0.93
        let Hi = Hb * concave
        for y in Int((rim - Hb - 2).rounded(.down))...Int((rim + 3).rounded(.up)) {
            for x in Int((cx - R - 2).rounded(.down))...Int((cx + R + 2).rounded(.up)) {
                let px = Double(x) - cx
                let py = Double(y) - rim
                var outer = R - abs(px)
                var inner = Ri - abs(px)
                if py <= 0 {
                    let e = hypot(px / R, py / Hb)
                    outer = ((1 - e) * e) / max(1e-6, hypot(px / (R * R), py / (Hb * Hb)))
                    let ei = hypot(px / Ri, py / Hi)
                    inner = ei < 1e-6 ? Hi : ((1 - ei) * ei) / max(1e-6, hypot(px / (Ri * Ri), py / (Hi * Hi)))
                }
                let cover = clamp(outer + 0.5) * clamp(0.5 - inner) * (py > 0 ? clamp(1.8 - py) : 1)
                if cover <= 0.02 { continue }
                let dx = clamp(px / R, -1, 1)
                // How bright this part of the bell is, 0 to 1: size and colour both follow it, so nothing jumps.
                let w = outer / max(0.5, outer - inner)
                let glow = hypot((px + 0.38 * R) / (0.3 * R), (py + Hb * 0.7) / (0.2 * Hb))
                let edge = clamp((1.8 - outer) / 0.6)
                let lip = 0.7 * clamp((1.6 + inner) / 0.6)
                let body = 0.62 - 0.3 * clamp((w - 0.35) / 0.4) + 0.06 * cos(dx * Double.pi * 8)
                let lum = max(edge, lip, 0.8 * clamp(1.4 - glow), body)
                let shade = lum > 0.85 ? 0 : lum > 0.68 ? 1 : lum > 0.45 ? 2 : 3
                layer.put(x, y, (0.4 + 0.55 * lum) * cover * dim, tint(shade))
            }
        }

        // A horseshoe inside the bell, the part that gives a jellyfish its look.
        let gy = rim - Hb * 0.58
        var a = 0.3
        while a < 6.0 {
            defer { a += 0.2 }
            if abs(a - Double.pi / 2) < 0.7 { continue }
            layer.blob(cx + 0.26 * R * cos(a), gy + 0.13 * Hb * sin(a), 0.6, 0.8 * dim, tint(1))
        }
    }
}
