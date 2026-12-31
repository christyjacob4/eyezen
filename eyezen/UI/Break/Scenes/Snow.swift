import Foundation

nonisolated extension BreakScene {
    static let snow = BreakScene(ground: 0x566F9B, text: 0xFFF9EC, words: .upper, loop: "snow", tone: .air) { field, moment in
        Snow.draw(&field, moment)
    }
}

private nonisolated enum Snow {
    static let ground: UInt32 = 0x566F9B

    /// A depth of flakes: how many per 180 columns, how fast (rows a second), their radius in cells,
    /// how far they sway, their colour, and how far down the slope they get before they melt into it.
    struct Depth {
        var count: Double
        var speed: Double
        var radius: Double
        var sway: Double
        var color: UInt32
        var land: Double
    }

    /// A soft hill: where the crest sits, its colour, how big its dots are.
    struct Hill {
        var at: Double
        var color: UInt32
        var size: Double
    }

    /// A pine: where across, which hill, and how tall (a share of the rows).
    struct Pine {
        var across: Double
        var hill: Int
        var tall: Double
    }

    static let depths: [Depth] = [
        Depth(count: 44, speed: 1.5, radius: 0.65, sway: 1.5, color: Ink.mix(ground, Ink.cream, 0.7), land: 0),
        Depth(count: 26, speed: 2.4, radius: 1.05, sway: 2.5, color: Ink.mix(ground, Ink.cream, 0.9), land: 0.25),
        Depth(count: 12, speed: 3.6, radius: 1.6, sway: 3.5, color: Ink.cream, land: 0.55),
    ]
    /// Two soft hills, the far one first.
    static let hills: [Hill] = [
        Hill(at: 0.72, color: Ink.mix(ground, Ink.pale, 0.35), size: 0.6),
        Hill(at: 0.85, color: Ink.mix(ground, Ink.pale, 0.7), size: 0.78),
    ]
    static let pines: [Pine] = [
        Pine(across: 0.2, hill: 1, tall: 0.15),
        Pine(across: 0.27, hill: 0, tall: 0.1),
        Pine(across: 0.79, hill: 1, tall: 0.12),
    ]

    /// Where each hill's crest sits in each column, with the snow gathered so far.
    static func crests(columns: Int, rows: Double, done: Double) -> [[Double]] {
        var tops = hills.enumerated().map { k, h -> [Double] in
            let kk = Double(k)
            return (0..<columns).map { x in
                let along = Double(x) / Double(columns) * 2.2 + kk * 4
                return rows * (h.at - 0.1 * (ridge(along, kk * 5 + 21) - 0.5) * 2)
            }
        }
        for x in 0..<columns { tops[1][x] = max(tops[1][x], tops[0][x] + 2) }
        // The snow gathers: both crests rise a little as the time goes.
        for k in tops.indices {
            let rise = done * rows * (k != 0 ? 0.02 : 0.012)
            for x in 0..<columns { tops[k][x] -= rise }
        }
        return tops
    }

    static func draw(_ field: inout DotField, _ moment: BreakScene.Moment) {
        let columns = field.columns
        let width = Double(columns)
        let rows = Double(field.rows)
        let dim = moment.arrive * (1 - moment.leave)
        if dim <= 0.01 { return }
        let mid = width / 2
        let tops = crests(columns: columns, rows: rows, done: moment.done)

        // The hills, nearest last. Dots shrink down the slope so the foot is soft.
        for (k, h) in hills.enumerated() {
            for x in 0..<columns {
                let top = tops[k][x]
                let end = k + 1 < hills.count ? tops[k + 1][x] + 1 : rows
                let span = max(1, end - top)
                var y = max(0, Int((top - 1).rounded(.down)))
                while Double(y) < end {
                    let yy = Double(y)
                    let down = clamp((yy - top) / span)
                    let s = h.size * clamp(yy - top + 0.5) * (1 - 0.3 * down) * dim
                    if s > 0.04 { field.dot(Double(x), yy, s, h.color) }
                    y += 1
                }
            }
            // Pines stand on their hill.
            for p in pines where p.hill == k { drawPine(&field, p, top: tops[k], hill: k, dim: dim) }
        }

        let scale = width / 180
        for (d, layer) in depths.enumerated() {
            let count = Int((layer.count * scale + 0.5).rounded(.down))
            let margin = layer.radius + 2
            let range = rows + margin * 2
            let reach = layer.radius + 1
            for i in 0..<max(0, count) {
                let seed = Double(d * 1000 + i)
                let at = moment.t * layer.speed + chance(seed, 1) * range
                let cycle = (at / range).rounded(.down)
                let y = at - cycle * range - margin
                let sway = sin(moment.t * (0.35 + 0.35 * chance(seed, 4)) + chance(seed, 5) * 6.28)
                let x = chance(seed, cycle + 3) * width + layer.sway * sway
                let cx = Int(clamp(x.rounded(.down), 0, width - 1))
                let front = tops[1][cx]
                let end = front + (rows - front) * layer.land
                let melt = clamp((end - y) / 4) * smooth((y + margin) / 6)
                if melt <= 0 { continue }
                // Behind the words the flakes thin out.
                let quiet = y < rows * 0.4 ? 1 - 0.4 * smooth(1 - abs(x - mid) / (width * 0.3)) : 1
                let side = 1 - 0.5 * smooth((abs(x - mid) / mid - 0.55) / 0.45)
                let power = melt * quiet * side * dim * 0.9

                let firstRow = max(0, Int((y - reach).rounded(.down)))
                let lastRow = min(field.rows - 1, Int((y + reach).rounded(.up)))
                let firstColumn = max(0, Int((x - reach).rounded(.down)))
                let lastColumn = min(columns - 1, Int((x + reach).rounded(.up)))
                if firstRow > lastRow || firstColumn > lastColumn { continue }
                for yy in firstRow...lastRow {
                    for xx in firstColumn...lastColumn {
                        let away = hypot(Double(xx) + 0.5 - x, Double(yy) + 0.5 - y)
                        let s = power * clamp(layer.radius - away + 0.5)
                        if s > 0.04 { field.dot(Double(xx), Double(yy), s, layer.color) }
                    }
                }
            }
        }
    }

    private static func drawPine(_ field: inout DotField, _ p: Pine, top: [Double], hill k: Int, dim: Double) {
        let columns = field.columns
        let rows = Double(field.rows)
        let cx = Int((Double(columns) * p.across).rounded(.down))
        let base = top[cx] + 2
        let tall = rows * p.tall
        let color = k != 0 ? Ink.ink : Ink.mix(Ink.ink, ground, 0.35)
        let firstRow = max(0, Int((base - tall - 1).rounded(.down)))
        let lastRow = min(field.rows - 1, Int((base + 1).rounded(.down)))
        if firstRow > lastRow { return }
        for y in firstRow...lastRow {
            let up = (base - Double(y)) / tall
            if up < -0.05 || up > 1.05 { continue }
            // Three tiers, each wider at its foot.
            let tier = (up * 3).truncatingRemainder(dividingBy: 1)
            let half = up > 0.12 ? tall * 0.36 * (1 - up * 0.7) * (0.5 + 0.5 * (1 - tier)) : 0.5
            let tip = clamp(1 - (up - 0.95) * 10)
            let first = max(0, Int((Double(cx) - half - 1).rounded(.down)))
            let last = min(columns - 1, Int((Double(cx) + half + 1).rounded(.up)))
            if first > last { continue }
            for x in first...last {
                let s = 0.9 * clamp(half - abs(Double(x - cx)) + 0.5) * tip * dim
                if s > 0.04 { field.dot(Double(x), Double(y), s, color) }
            }
        }
    }
}
