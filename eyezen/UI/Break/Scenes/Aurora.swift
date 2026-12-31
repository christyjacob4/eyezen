import Foundation

nonisolated extension BreakScene {
    static let aurora = BreakScene(ground: 0x17211C, text: 0xFFF9EC, words: .lower, loop: "aurora", tone: .air) { field, moment in
        Aurora.draw(&field, moment)
    }
}

private nonisolated enum Aurora {
    static let star = Ink.mix(Ink.ink, Ink.cream, 0.75, steps: 5)
    static let water = Ink.mix(Ink.ink, Ink.deep, 0.75, steps: 5)

    /// Where a curtain hangs across the width, how wide, how high its hem is and how tall it is, all as shares of the screen, and how pink.
    struct Curtain {
        var at: Double
        var half: Double
        var hem: Double
        var tall: Double
        var pink: Double
        var seed: Double
    }

    static let curtains: [Curtain] = [
        Curtain(at: 0.25, half: 0.22, hem: 0.47, tall: 0.52, pink: 0.75, seed: 3),
        Curtain(at: 0.55, half: 0.28, hem: 0.41, tall: 0.5, pink: 0.35, seed: 11),
        Curtain(at: 0.83, half: 0.18, hem: 0.48, tall: 0.46, pink: 0.9, seed: 19),
    ]

    static let pinkest: UInt32 = 0xF0709F
    static let violet: UInt32 = 0xA878EE
    static let blue: UInt32 = 0x5A90F5
    /// How far a curtain's fringe hangs below its hem, as a share of its height.
    static let fringe = 0.16
    /// How finely a curtain's height, and how pink it is, are cut up.
    static let heights = 24.0
    static let hues = 4.0
    /// The colours up a curtain, by how pink that stretch of it is: a pink fringe under the hem, green, blue, and then
    /// violet and pink at the top.
    static let shades: [[UInt32]] = (0...Int(hues)).map { h in
        (0...Int(heights)).map { j in
            let v = (Double(j) / heights) * (1 + fringe) - fringe, pink = Double(h) / hues
            if v < 0 { return Ink.mix(violet, pinkest, 0.4 + pink, steps: 64) }
            if v < 0.2 { return Ink.leaf }
            if v < 0.36 { return Ink.mix(Ink.leaf, blue, (v - 0.2) / 0.16, steps: 64) }
            // The pinker it is, the sooner the blue gives way.
            let up = ((v - 0.36) / 0.3) * (0.2 + 1.5 * pink)
            return up < 0.5 ? Ink.mix(blue, violet, up * 2, steps: 64) : Ink.mix(violet, pinkest, up * 2 - 1, steps: 64)
        }
    }

    static func draw(_ field: inout DotField, _ moment: BreakScene.Moment) {
        let columns = field.columns
        let width = Double(columns)
        let rows = Double(field.rows)
        let dim = moment.arrive * (1 - moment.leave)
        if dim <= 0.01 { return }
        let time = field.time
        let t = moment.t
        let horizon = rows * 0.6
        let count = curtains.count
        let shades = shades
        /// `v` is the height up the curtain: below 0 is the fringe, and 1 is the top.
        func shade(_ v: Double, _ pink: Double) -> UInt32 {
            shades[Int((pink * hues).rounded())][Int((clamp((v + fringe) / (1 + fringe)) * heights).rounded())]
        }

        // One slice of each curtain per column, worked out once a frame. They are kept as 32-bit
        // numbers, as on the website, so the two draw the same.
        var env = [Float](repeating: 0, count: columns * count)
        var hem = [Float](repeating: 0, count: columns * count)
        var tall = [Float](repeating: 0, count: columns * count)
        var ray = [Float](repeating: 0, count: columns * count)
        var pink = [Float](repeating: 0, count: columns * count)
        var hill = [Float](repeating: 0, count: columns)

        // The hills: low, a little higher towards the edges.
        for x in 0..<columns {
            let xx = Double(x)
            let edge = abs(xx / width - 0.5) * 2
            let bump = 0.13 * max(0, ridge(xx * 0.045, 5) - 0.3)
            hill[x] = Float(horizon - rows * (0.004 + bump + 0.07 * edge * edge))
        }

        // The curtains: where each one is, how high its hem hangs, how tall it stands, and how bright and how pink each ray is.
        for (k, c) in curtains.enumerated() {
            let kk = Double(k)
            let centre = width * (c.at + 0.05 * sin(t * 0.02 * (1 + kk * 0.3) + kk * 2))
            let half = width * c.half
            let breath = 0.82 + 0.18 * sin(t * 0.07 + kk * 2.1)
            for x in 0..<columns {
                let xx = Double(x)
                let i = k * columns + x
                let away = abs(xx - centre) / half
                let e = away < 1 ? 1 - away * away : 0
                env[i] = Float(e * e * breath)
                if e <= 0 { continue }
                let wave1 = rows * 0.08 * sin(xx * 0.045 + t * 0.05 + kk * 1.7)
                let wave2 = rows * 0.03 * sin(xx * 0.11 - t * 0.04 + kk)
                hem[i] = Float(rows * c.hem + wave1 + wave2 + (xx - centre) * 0.1)
                tall[i] = Float(rows * c.tall * (0.8 + 0.4 * noise(xx * 0.04 + t * 0.025, c.seed + 7)))
                ray[i] = Float(pow(clamp((noise(xx * 0.6 - t * 0.12 + c.seed * 13, c.seed) - 0.2) / 0.7), 1.3))
                pink[i] = Float(clamp(c.pink + (noise(xx * 0.05 + t * 0.04, c.seed + 31) - 0.5) * 0.9))
            }
        }

        // The sky, with the lake's copy below the horizon.
        let lakeDeep = rows - horizon
        for x in 0..<columns {
            let xx = Double(x)
            let top = Double(hill[x])
            for y in 0..<field.rows {
                let yy = Double(y)
                let lake = yy >= horizon
                // The row of sky this cell shows: itself, or its mirror image across the horizon.
                let sy = lake ? horizon - (yy - horizon) * 1.4 : yy
                if sy < 0 { continue }
                if !lake && yy >= top { continue }
                if lake && sy >= top { continue }

                var size = 0.0
                var u = 0.0
                var hue = 0.0
                for k in 0..<count {
                    let i = k * columns + x
                    let e = Double(env[i])
                    if e <= 0.01 { continue }
                    let v = (Double(hem[i]) - sy) / Double(tall[i])
                    if v < -fringe || v >= 1 { continue }
                    // Bright at the hem, thinning upwards, and the rays take over higher up.
                    let shape = v < 0 ? 0.85 * (1 + v / fringe) : pow(1 - v, 0.9)
                    let rays = 1 - (1 - Double(ray[i])) * (0.15 + 0.85 * clamp(v * 1.2))
                    let s = 0.95 * shape * e * rays
                    if s > size {
                        size = s
                        u = v
                        hue = Double(pink[i])
                    }
                }

                if lake {
                    // Still water: a quiet layer of small dots, with the curtains' faint copy on top.
                    let d = (yy - horizon) / lakeDeep
                    let ripple = 0.8 + 0.2 * sin(yy * 1.7 + xx * 0.12 - time * 0.4)
                    let copy = size * 0.45 * (1 - 0.6 * d) * ripple
                    if copy > 0.2 {
                        field.dot(xx, yy, copy * dim, shade(u, hue))
                    } else {
                        field.dot(xx, yy, 0.2 * dim, water)
                    }
                    continue
                }
                // A low glow behind the hills, so they read as a dark line against it.
                let haze = yy > horizon - rows * 0.26 ? 0.62 * (1 - (horizon - yy) / (rows * 0.26)) : 0
                // Stars are steady, and only give way as light drifts over them.
                let spark = chance(xx, yy + 0.5)
                var glint = 0.0
                if spark > 0.988 && yy < top - 2 {
                    glint = (0.16 + 0.2 * ((spark - 0.988) / 0.012)) * (1 - clamp(max(size, haze) * 5))
                }
                if glint > size && glint > haze {
                    field.dot(xx, yy, glint * dim, star)
                } else if size > haze && size > 0.03 {
                    field.dot(xx, yy, size * clamp(top - yy) * dim, shade(u, hue))
                } else if haze > 0.03 {
                    field.dot(xx, yy, haze * clamp(top - yy) * dim, water)
                }
            }
        }
    }
}
