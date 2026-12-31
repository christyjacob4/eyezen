import Foundation

nonisolated extension BreakScene {
    static let embers = BreakScene(ground: 0x17211C, text: 0xFFF9EC, words: .upper, loop: "embers", tone: .night) { field, moment in
        Embers.draw(&field, moment)
    }
}

private nonisolated enum Embers {
    static let deep: UInt32 = 0x7A3B32
    static let red: UInt32 = 0xC2606A
    static let warm: UInt32 = 0xEE8D6B
    static let trees = Ink.mix(Ink.ink, Ink.deep, 0.18)
    static let log: UInt32 = 0x4A2F28
    static let logLit: UInt32 = 0x80523F
    static let logLow: UInt32 = 0x38231F
    static let stone: UInt32 = 0x2F3D36
    static let stoneLit: UInt32 = 0x425249
    static let sparks = 5

    struct Flame {
        var at: Double
        var half: Double
        var tall: Double
        var period: Double
    }

    static let flames: [Flame] = [
        Flame(at: -0.5, half: 3.6, tall: 0.12, period: 7.3),
        Flame(at: -0.12, half: 4.4, tall: 0.17, period: 8.6),
        Flame(at: 0.26, half: 4, tall: 0.14, period: 6.4),
        Flame(at: 0.58, half: 3.2, tall: 0.1, period: 7.9),
    ]

    /// A tongue of flame, as it is now.
    struct Tongue {
        var side: Double
        var half: Double
        var tall: Double
        var lean: Double
    }

    /// What a frame shares between its parts.
    struct Frame {
        var columns: Int
        var rows: Double
        var t: Double
        var dim: Double
        /// How much fire is left: it settles all the way through the break.
        var fire: Double
        var cx: Double
        var floor: Double
        /// The mound of coals: its middle and size.
        var my: Double
        var mx: Double
        var mh: Double
    }

    /// Deep ember red, up through warm, to sun yellow: a few flat steps for each stretch.
    static func heat(_ h: Double) -> UInt32 {
        if h < 0.4 { return Ink.mix(deep, red, h / 0.4, steps: 3) }
        if h < 0.75 { return Ink.mix(red, warm, (h - 0.4) / 0.35, steps: 3) }
        return Ink.mix(warm, Ink.sun, (h - 0.75) / 0.25, steps: 3)
    }

    /// How much a cell is inside a flame: 1 well inside, 0 outside, smooth across the outline. `up` is the height above the flame's foot.
    static func inside(_ side: Double, _ up: Double, _ half: Double, _ tall: Double, _ lean: Double) -> Double {
        let u = clamp(up / tall)
        // Narrow at the foot, widest a third of the way up, and pointed at the tip.
        let width = half * (0.5 + 0.5 * smooth(u / 0.32)) * pow(1 - pow(u, 1.8), 0.95)
        let across = abs(side - lean * pow(u, 1.5))
        // Past the tip, the distance is to the tip itself.
        let gap = up > tall ? hypot(across, up - tall) : up < 0 ? hypot(across, up) : across - width
        return clamp(0.5 - gap / 1.6)
    }

    static func draw(_ field: inout DotField, _ moment: BreakScene.Moment) {
        let columns = field.columns
        let rows = Double(field.rows)
        let dim = moment.arrive * (1 - moment.leave)
        if dim <= 0.01 { return }
        let width = Double(columns)
        let f = Frame(
            columns: columns, rows: rows, t: moment.t, dim: dim, fire: 1 - 0.4 * smooth(moment.done),
            cx: width * 0.5, floor: rows * 0.86, my: rows * 0.79, mx: width * 0.095, mh: rows * 0.05
        )
        drawTrees(&field, f)
        // The glow on the ground: a wide low oval of tiny warm dots, and a smaller round one behind the flames.
        drawOval(&field, f, ox: f.cx, oy: f.floor - 1, rx: width * 0.36 * (0.7 + 0.3 * f.fire), ry: rows * 0.09, strength: 1)
        drawOval(&field, f, ox: f.cx, oy: f.my - rows * 0.05, rx: width * 0.12, ry: rows * 0.17, strength: 0.55)
        drawCoals(&field, f)
        let foot = f.my - f.mh * 0.35
        drawFlames(&field, f, foot: foot)
        drawLogs(&field, f)
        drawStones(&field, f)
        drawSparks(&field, f, foot: foot)
    }

    /// Far off, a hint of tree tops.
    private static func drawTrees(_ field: inout DotField, _ f: Frame) {
        let line = f.rows * 0.5
        let width = Double(f.columns)
        for x in 0..<f.columns {
            let xx = Double(x)
            let tree = (xx / 7).rounded(.down)
            let across = 1 - abs(((xx / 7).truncatingRemainder(dividingBy: 1)) * 2 - 1)
            let top = line - (2 + 6 * chance(tree, 9)) * (0.3 + 0.7 * across)
            let shade = 0.5 + 0.5 * min(1, (1 - abs(xx / width - 0.5) * 2) * 2)
            var y = max(0, Int(top.rounded(.down)))
            while Double(y) < line + 2 {
                field.dot(xx, Double(y), 0.36 * f.dim * shade, trees)
                y += 1
            }
        }
    }

    private static func drawOval(_ field: inout DotField, _ f: Frame, ox: Double, oy: Double, rx: Double, ry: Double, strength: Double) {
        let firstRow = max(0, Int((oy - ry).rounded(.down)))
        let lastRow = min(field.rows - 1, Int((oy + ry).rounded(.up)))
        let firstColumn = max(0, Int((ox - rx).rounded(.down)))
        let lastColumn = min(f.columns - 1, Int((ox + rx).rounded(.up)))
        if firstRow > lastRow || firstColumn > lastColumn { return }
        for y in firstRow...lastRow {
            for x in firstColumn...lastColumn {
                let away = hypot((Double(x) - ox) / rx, (Double(y) - oy) / ry)
                if away >= 1 { continue }
                let near = pow(1 - away, 1.4)
                let breath = 0.9 + 0.1 * sin(f.t * 0.3 + Double(x) * 0.04)
                let size = (0.16 + 0.5 * near) * strength * f.fire * breath * f.dim
                let color = near > 0.6 ? Ink.mix(deep, red, (near - 0.6) / 0.4, steps: 2) : Ink.mix(Ink.ink, deep, near / 0.6 * 0.9 + 0.1)
                field.dot(Double(x), Double(y), size, color)
            }
        }
    }

    /// The mound of coals: full dots at the heart, thinner at the edge, each breathing on its own.
    private static func glow(_ x: Double, _ y: Double, _ f: Frame) -> Double {
        let away = hypot((x - f.cx) / f.mx, (y - f.my) / f.mh)
        if away >= 1 { return 0 }
        let slow = noise(x * 0.3 + f.t * 0.1, 3 + y) * 0.5 + noise(y * 0.5 - f.t * 0.08, 11 + x * 0.1) * 0.5
        let breath = 0.5 + 0.5 * sin(f.t * 0.42 + chance(x, y) * 6.28)
        return pow(1 - away, 0.6) * (0.45 + 0.55 * (0.5 * slow + 0.5 * breath)) * (0.7 + 0.3 * f.fire)
    }

    private static func drawCoals(_ field: inout DotField, _ f: Frame) {
        for y in Int((f.my - f.mh).rounded(.down))...Int((f.my + f.mh).rounded(.up)) {
            for x in Int((f.cx - f.mx).rounded(.down))...Int((f.cx + f.mx).rounded(.up)) {
                let h = glow(Double(x), Double(y), f)
                if h > 0.03 { field.dot(Double(x), Double(y), (0.2 + 0.8 * smooth(h * 1.5)) * f.dim, heat(h)) }
            }
        }
    }

    /// Soft low tongues of flame over the coals: tall and rounded with a pointed tip, each swaying and stretching in its own time.
    private static func drawFlames(_ field: inout DotField, _ f: Frame, foot: Double) {
        let scale = Double(f.columns) / 160
        let tongues = flames.enumerated().map { i, fl -> Tongue in
            let turn = (f.t / fl.period) * Double.pi * 2 + Double(i) * 2.1
            return Tongue(
                side: f.cx + fl.at * f.mx * 1.1,
                half: fl.half * scale * (0.9 + 0.1 * sin(turn * 0.7)),
                tall: f.rows * fl.tall * f.fire * (0.88 + 0.12 * sin(turn)),
                lean: 2.8 * sin(turn + 1)
            )
        }
        let top = foot - f.rows * 0.2
        for y in Int(top.rounded(.down))...Int((foot + 1).rounded(.up)) {
            for x in Int((f.cx - f.mx * 1.1).rounded(.down))...Int((f.cx + f.mx * 1.1).rounded(.up)) {
                var outer = 0.0
                var core = 0.0
                for fl in tongues {
                    let across = Double(x) - fl.side
                    let up = foot - Double(y)
                    outer = max(outer, inside(across, up, fl.half, fl.tall, fl.lean))
                    core = max(core, inside(across, up - 0.5, fl.half * 0.42, fl.tall * 0.55, fl.lean * 0.6))
                }
                if outer > 0.02 { field.dot(Double(x), Double(y), 0.9 * outer * f.dim, core > 0.35 ? Ink.sun : outer < 0.4 ? red : warm) }
            }
        }
    }

    /// Two logs crossing under the fire, seen from the front, each with a lit upper edge.
    private static func drawLogs(_ field: inout DotField, _ f: Frame) {
        let logs: [(Double, Double, Double, Double)] = [(-1.2, 0, 0.8, -0.6), (1.2, 0, -0.8, -0.6)]
        for (sx, sy, ex, ey) in logs {
            let x0 = f.cx + sx * f.mx
            let y0 = f.floor + sy
            let x1 = f.cx + ex * f.mx
            let y1 = f.my + f.mh * 0.9 + ey * f.mh * 0.5
            let length = hypot(x1 - x0, y1 - y0)
            let nx = -(y1 - y0) / length
            let ny = (x1 - x0) / length
            // The normal that points up the screen.
            let up: Double = ny < 0 ? 1 : -1
            var s = 0.0
            while s <= length {
                let p = s / length
                let px = x0 + (x1 - x0) * p
                let py = y0 + (y1 - y0) * p
                let heat = clamp(1 - hypot((px - f.cx) / f.mx, (py - f.my) / (f.mh * 2)) * 0.8)
                var w = -1.3
                while w <= 1.31 {
                    let side = w * up
                    let base = side < -0.8 ? logLit : side > 0.8 ? logLow : log
                    field.dot(px + nx * up * w, py + ny * up * w, 0.92 * f.dim, Ink.mix(base, deep, heat * 0.45, steps: 4))
                    w += 0.87
                }
                s += 0.7
            }
        }
    }

    /// A few round stones along the front, dark grey-green.
    private static func drawStones(_ field: inout DotField, _ f: Frame) {
        for k in 0..<7 {
            let kk = Double(k)
            let spread = (kk - 3) / 3
            let sx = f.cx + spread * f.mx * 1.6 + (chance(kk, 2) - 0.5) * 2
            let sy = f.floor + 2 - 2.5 * (1 - spread * spread) * -1 - 2 * spread * spread
            let rx = 1.5 + 1.1 * chance(kk, 3)
            let ry = 1.1 + 0.5 * chance(kk, 4)
            for y in Int((sy - ry - 1).rounded(.down))...Int((sy + ry + 1).rounded(.up)) {
                for x in Int((sx - rx - 1).rounded(.down))...Int((sx + rx + 1).rounded(.up)) {
                    let cover = clamp(0.5 - (hypot((Double(x) - sx) / rx, (Double(y) - sy) / ry) - 1) * rx * 0.6)
                    if cover > 0.02 {
                        field.dot(Double(x), Double(y), 0.95 * cover * f.dim, Double(y) < sy - ry * 0.3 ? stoneLit : stone)
                    }
                }
            }
        }
    }

    /// Sparks: each rises slowly, sways, shrinks and goes out, then another one begins elsewhere.
    private static func drawSparks(_ field: inout DotField, _ f: Frame, foot: Double) {
        let width = Double(f.columns)
        for i in 0..<sparks {
            let n = Double(i)
            let life = 9 + 4 * chance(n, 1)
            let period = life + 1 + 5 * chance(n, 2)
            let now = f.t + period * chance(n, 3)
            let seed = n * 17 + (now / period).rounded(.down)
            let u = now.truncatingRemainder(dividingBy: period) / life
            if u >= 1 { continue }
            let drift = (chance(seed, 4) - 0.5) * f.mx * 1.2
            let x = f.cx + drift + sin(u * 5 + seed) * (1 + 3 * u) + (chance(seed, 5) - 0.5) * width * 0.05 * u
            let y = foot - f.rows * 0.06 - u * f.rows * (0.2 + 0.1 * chance(seed, 6))
            let size = 0.8 * smooth(u / 0.1) * (1 - 0.85 * u) * (0.6 + 0.4 * f.fire) * f.dim
            field.dot(x, y, size, u < 0.35 ? Ink.sun : u < 0.7 ? warm : red)
        }
    }
}
