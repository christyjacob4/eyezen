import Foundation

nonisolated extension BreakScene {
    static let hills = BreakScene(ground: 0x52658E, text: 0xFFF9EC, words: .upper, loop: "hills", tone: .air) { field, moment in
        Hills.draw(&field, moment)
    }
}

private nonisolated enum Hills {
    /// A ridge: where its crest sits, how rough it is, how big its dots end up, its colour.
    struct Ridge {
        var at: Double
        var rise: Double
        var rough: Double
        var dots: Double
        var color: UInt32
    }

    static let far: UInt32 = 0xB4C9F1
    /// Six ridges, the farthest first.
    static let ridges: [Ridge] = [
        Ridge(at: 0.54, rise: 0.11, rough: 1.5, dots: 0.82, color: far),
        Ridge(at: 0.62, rise: 0.12, rough: 1.5, dots: 0.5, color: Ink.mix(far, Ink.leaf, 0.2)),
        Ridge(at: 0.7, rise: 0.13, rough: 1.8, dots: 0.4, color: Ink.mix(far, Ink.leaf, 0.4)),
        Ridge(at: 0.79, rise: 0.14, rough: 2.1, dots: 0.32, color: Ink.mix(far, Ink.leaf, 0.6)),
        Ridge(at: 0.89, rise: 0.15, rough: 2.4, dots: 0.26, color: Ink.mix(far, Ink.leaf, 0.8)),
        Ridge(at: 1, rise: 0.16, rough: 2.8, dots: 0.2, color: Ink.leaf),
    ]
    static let settle = 7.0

    /// Where each crest sits in each column. It never changes, so a frame works it out once.
    static func crests(columns: Int, rows: Double) -> [[Double]] {
        var tops = ridges.enumerated().map { k, r -> [Double] in
            let kk = Double(k)
            return (0..<columns).map { x in
                let along = Double(x) / Double(columns) * r.rough * 3 + kk * 9
                return rows * (r.at - r.rise * (ridge(along, kk * 5 + 2) - 0.5) * 2)
            }
        }
        // A ridge never climbs above the one behind it.
        for k in 1..<tops.count {
            for x in 0..<columns { tops[k][x] = max(tops[k][x], tops[k - 1][x] + 1.5) }
        }
        return tops
    }

    static func draw(_ field: inout DotField, _ moment: BreakScene.Moment) {
        let columns = field.columns
        let rows = Double(field.rows)
        let dim = moment.arrive * (1 - moment.leave)
        if dim <= 0.01 { return }
        let time = field.time
        let tops = crests(columns: columns, rows: rows)
        let settled = smooth(moment.t / settle)

        // The sun, behind the farthest ridge: it only shows above the crest, and it climbs as the time goes.
        let radius = rows * 0.055
        let sunX = Int((Double(columns) * 0.68).rounded(.down))
        let sunY = tops[0][sunX] + radius * 0.5 - moment.done * radius * 2.1
        let firstRow = max(0, Int((sunY - radius - 1).rounded(.down)))
        let lastRow = Int((rows * 0.9).rounded(.up))
        let firstColumn = max(0, Int((Double(sunX) - radius - 1).rounded(.down)))
        let lastColumn = min(columns - 1, Int((Double(sunX) + radius + 1).rounded(.down)))
        if firstRow < lastRow && firstColumn <= lastColumn {
            for y in firstRow..<lastRow {
                for x in firstColumn...lastColumn {
                    let round = clamp(radius - hypot(Double(x - sunX), Double(y) - sunY) + 0.5)
                    let size = 0.84 * round * clamp(tops[0][x] - Double(y) + 0.5)
                    if size > 0.04 { field.dot(Double(x), Double(y), size * dim, Ink.sun) }
                }
            }
        }

        // Each ridge fills down to the crest in front of it, fading as it goes.
        for (k, r) in ridges.enumerated() {
            let size = r.dots + (0.74 - r.dots) * (1 - settled)
            let drift = time * 0.12 * (k % 2 != 0 ? 1 : -1)
            let last = k + 1 == ridges.count
            for x in 0..<columns {
                let top = tops[k][x]
                let end = last ? rows : tops[k + 1][x] + 1
                // Mist in the valley, drifting very slowly along the foot of each ridge.
                let mist = 0.15 + 0.85 * noise(Double(x) * 0.028 - drift + Double(k) * 13, Double(k + 40))
                let span = max(1, end - top)
                var y = max(0, Int((top - 1).rounded(.down)))
                while Double(y) < end {
                    let yy = Double(y)
                    let edge = clamp(yy - top + 0.5)
                    let down = (yy - top) / span
                    let clear = 1 - 0.7 * mist * smooth((down - 0.25) / 0.6)
                    let s = size * edge * (1 - 0.8 * down) * clear * dim
                    if s > 0.04 { field.dot(Double(x), yy, s, r.color) }
                    y += 1
                }
            }
        }
    }
}
