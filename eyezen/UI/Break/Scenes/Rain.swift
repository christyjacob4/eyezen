import Foundation

nonisolated extension BreakScene {
    static let rain = BreakScene(ground: 0x22406E, text: 0xFFF9EC, words: .upper, loop: "rain", tone: .warm) { field, moment in
        Rain.draw(&field, moment)
    }
}

private nonisolated enum Rain {
    static let ground: UInt32 = 0x22406E
    static let water = Ink.mix(ground, Ink.sky, 0.2)
    static let ringLight: [UInt32] = [water, Ink.mix(water, Ink.cream, 0.3), Ink.mix(water, Ink.cream, 0.6)]
    static let slant = 0.45
    /// A ring opens over this many seconds.
    static let ringTime = 1.6
    static let shore = 0.64

    /// A depth of rain: how many strokes per 180 columns, how long, how fast (rows a second), how big and bright,
    /// how far down the lake they land (a share of it), and how wide their rings open.
    struct Depth {
        var count: Double
        var length: Double
        var speed: Double
        var size: Double
        var color: UInt32
        var landNear: Double
        var landFar: Double
        var ring: Double
    }

    static let depths: [Depth] = [
        Depth(count: 90, length: 4, speed: 7, size: 0.34, color: Ink.mix(ground, Ink.sky, 0.4), landNear: 0.02, landFar: 0.16, ring: 7),
        Depth(count: 44, length: 7, speed: 11, size: 0.46, color: Ink.mix(ground, Ink.sky, 0.65), landNear: 0.16, landFar: 0.5, ring: 11),
        Depth(count: 18, length: 11, speed: 15, size: 0.6, color: Ink.mix(Ink.sky, Ink.cream, 0.4), landNear: 0.52, landFar: 0.95, ring: 17),
    ]

    /// A far ridge: where the crest sits, its colour, how big its dots are.
    struct Hill {
        var at: Double
        var color: UInt32
        var size: Double
    }

    /// Three far ridges, the farthest first.
    static let hills: [Hill] = [
        Hill(at: 0.45, color: Ink.mix(ground, Ink.sky, 0.3), size: 0.42),
        Hill(at: 0.53, color: Ink.mix(ground, Ink.sky, 0.42), size: 0.5),
        Hill(at: 0.6, color: Ink.mix(ground, Ink.sky, 0.55), size: 0.58),
    ]

    struct Row {
        var y: Double
        var scale: Double
    }

    struct Stroke {
        var layer: Depth
        var x0: Double
        var landY: Double
        var age: Double
    }

    struct Ring {
        var x: Double
        var y: Double
        var k: Int
        var radius: Double
        var band: Double
        var flat: Double
        var fade: Double
    }

    /// The crests and the rows of the lake. Lake rows sit closer together towards the far shore.
    static func scenery(columns: Int, rows: Double) -> (tops: [[Double]], lake: [Row]) {
        var tops = hills.enumerated().map { k, h -> [Double] in
            let kk = Double(k)
            return (0..<columns).map { x in
                let along = Double(x) / Double(columns) * (2 + kk * 0.7) + kk * 7
                return rows * (h.at - 0.17 * (ridge(along, kk * 5 + 11) - 0.5) * 2)
            }
        }
        // A ridge never climbs above the one behind it.
        for k in 1..<tops.count {
            for x in 0..<columns { tops[k][x] = max(tops[k][x], tops[k - 1][x] + 1.5) }
        }
        var lake: [Row] = []
        let edge = rows * shore
        var y = edge
        while y < rows + 1 {
            let scale = 0.5 + 0.5 * ((y - edge) / (rows - edge))
            lake.append(Row(y: y, scale: scale))
            y += scale
        }
        return (tops, lake)
    }

    static func draw(_ field: inout DotField, _ moment: BreakScene.Moment) {
        let columns = field.columns
        let width = Double(columns)
        let rows = Double(field.rows)
        let dim = moment.arrive * (1 - moment.leave)
        if dim <= 0.01 { return }
        let mid = width / 2
        // Emptier towards the sides.
        func side(_ x: Double) -> Double { 1 - 0.55 * smooth((abs(x - mid) / mid - 0.55) / 0.45) }
        let horizon = rows * shore
        let lakeDepth = rows - horizon
        let (tops, lake) = scenery(columns: columns, rows: rows)

        // Work out each stroke and ring first.
        let scale = width / 180
        var strokes: [Stroke] = []
        var rings: [Ring] = []
        for (d, layer) in depths.enumerated() {
            let count = Int((layer.count * scale + 0.5).rounded(.down))
            let fall = (rows + layer.length) / layer.speed
            for i in 0..<max(0, count) {
                let seed = Double(d * 1000 + i)
                let period = fall + ringTime + chance(seed, 1) * 3
                let at = moment.t + chance(seed, 2) * period
                let cycle = (at / period).rounded(.down)
                let age = at - cycle * period
                let x0 = chance(seed, cycle + 5) * (width + 8) - 4
                let depth = layer.landNear + (layer.landFar - layer.landNear) * chance(seed, cycle + 9)
                let landY = horizon + lakeDepth * depth
                if age < fall {
                    strokes.append(Stroke(layer: layer, x0: x0, landY: landY, age: age))
                } else if age < fall + ringTime {
                    let p = (age - fall) / ringTime
                    // Rings are smaller and flatter far away; they open quickly and slow down.
                    let k = lake.firstIndex { $0.y >= landY } ?? lake.count - 1
                    let near = 0.5 + 0.5 * depth
                    rings.append(Ring(
                        x: x0, y: landY, k: k,
                        radius: 0.3 + layer.ring * (0.55 + 0.45 * depth) * (1 - (1 - p) * (1 - p)),
                        band: (0.8 + 1.3 * p) * near,
                        flat: 3.2 + 1.6 * (1 - depth),
                        fade: smooth(p * 8) * (1 - p) * (1 - p)
                    ))
                }
            }
        }

        // Far hills: three ridges, each fading into mist where it meets the lake.
        for (k, r) in hills.enumerated() {
            let drift = moment.t * 0.1 * (k % 2 != 0 ? 1 : -1)
            for x in 0..<columns {
                let top = tops[k][x]
                let mist = 0.5 + 0.5 * noise(Double(x) * 0.03 - drift + Double(k) * 13, Double(k + 60))
                let sideShade = side(Double(x))
                let span = max(1, horizon - top)
                var y = max(0, Int((top - 1).rounded(.down)))
                while Double(y) < horizon + 1 {
                    let yy = Double(y)
                    let down = clamp((yy - top) / span)
                    let clear = (1 - 0.6 * mist * smooth((down - 0.3) / 0.7)) * (1 - 0.8 * smooth((yy - horizon + 7) / 7))
                    let s = r.size * clamp(yy - top + 0.5) * (1 - down) * (1 - 0.5 * down) * clear * sideShade * dim
                    if s > 0.04 { field.dot(Double(x), yy, s, r.color) }
                    y += 1
                }
            }
        }

        // The lake: fine rows of small still dots, with the hills faintly mirrored in it.
        for (k, row) in lake.enumerated() {
            let y = row.y
            let step = row.scale
            let d = (y - horizon) / lakeDepth
            let base = (0.2 + 0.2 * d) * step * 1.15
            let shift = k % 2 != 0 ? 0.5 : 0
            let height = (y - horizon) * 0.85
            let fadeDown = 1 - smooth(d / 0.55)
            var x = (shift - 1) * step
            while x < width + step {
                let cx = Int(clamp((x + 0.5).rounded(.down), 0, width - 1))
                var size = base * (0.9 + 0.1 * noise(x * 0.09 + y * 0.5, 3))
                var color = water
                // The front-most ridge that reaches this high is the one mirrored.
                for h in stride(from: hills.count - 1, through: 0, by: -1) {
                    let reach = horizon - tops[h][cx]
                    if height < reach {
                        let cover = clamp(reach - height) * (1 - 0.9 * (height / reach)) * fadeDown
                        if cover > 0.05 {
                            size += 0.2 * hills[h].size * cover * step
                            color = Ink.mix(water, hills[h].color, 0.55)
                        }
                        break
                    }
                }
                size *= side(x) * dim
                if size > 0.04 { field.dot(x, y, size, color) }
                x += step
            }
        }

        // Rings: a thin soft band round a flat ellipse. Dots are sized by how much of the band covers them.
        for r in rings {
            let reach = r.radius + r.band * 2
            for k in max(0, r.k - 12)..<min(lake.count, r.k + 13) {
                let y = lake[k].y
                let step = lake[k].scale
                let dy = (y - r.y) * r.flat
                if abs(dy) > reach { continue }
                let shift = k % 2 != 0 ? 0.5 : 0
                let first = Int(((r.x - reach) / step - shift).rounded(.up))
                let last = Int(((r.x + reach) / step - shift).rounded(.down))
                // Where the rows are close together the band can't be thinner than the gap between them.
                let band = max(r.band, r.flat * step * 0.45)
                let base = (0.2 + 0.2 * ((y - horizon) / lakeDepth)) * step * 1.15
                if first > last { continue }
                for n in first...last {
                    let x = (Double(n) + shift) * step
                    if x < -1 || x > width { continue }
                    let away = abs(hypot(x - r.x, dy) - r.radius) / band
                    if away >= 1 { continue }
                    let cover = smooth(1 - away) * r.fade
                    let size = (base + 0.75 * step * cover) * side(x) * dim
                    if cover > 0.04 && size > 0.04 { field.dot(x, y, size, ringLight[cover > 0.5 ? 2 : 1]) }
                }
            }
        }

        // The rain. A stroke's ends sit between rows, so each cell is covered by how much of the stroke is in it.
        for s in strokes {
            let layer = s.layer
            let head = min(s.age * layer.speed - layer.length, s.landY)
            let tail = s.age * layer.speed - layer.length * 2
            var y = max(0, Int(tail.rounded(.down)))
            let lastRow = min(Int(head.rounded(.down)), field.rows - 1)
            while y <= lastRow {
                defer { y += 1 }
                let yy = Double(y)
                let cover = clamp(min(yy + 1, head) - max(yy, tail))
                if cover <= 0 { continue }
                let x = s.x0 - (s.landY - (yy + 0.5)) * slant
                // Fainter at the top, thinner towards the tail, and quieter behind the words.
                let top = smooth((yy + 1) / (rows * 0.25))
                let quiet = yy < rows * 0.4 ? 1 - 0.55 * smooth(1 - abs(x - mid) / (width * 0.3)) : 1
                let taper = 0.4 + 0.6 * ((yy + 0.5 - tail) / (head - tail + 0.001))
                let size = layer.size * cover * taper * top * quiet * dim
                let cx = (x - 0.5).rounded(.down)
                let share = x - 0.5 - cx
                if cx >= 0 && cx < width { field.dot(cx, yy, size * (1 - share) * side(cx), layer.color) }
                if cx + 1 >= 0 && cx + 1 < width { field.dot(cx + 1, yy, size * share * side(cx + 1), layer.color) }
            }
        }
    }
}
