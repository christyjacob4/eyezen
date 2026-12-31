import Foundation

nonisolated extension BreakScene {
    static let sunset = BreakScene(ground: 0x17211C, text: 0xFFF9EC, words: .upper, loop: "sunset", tone: .warm) { field, moment in
        Sunset.draw(&field, moment)
    }
}

private nonisolated enum Sunset {
    static let water: UInt32 = 0x38557D
    static let haze = Ink.mix(Ink.ink, Ink.sun, 0.5)

    static func draw(_ field: inout DotField, _ moment: BreakScene.Moment) {
        let columns = Double(field.columns)
        let rows = Double(field.rows)
        let dim = moment.arrive * (1 - moment.leave)
        if dim <= 0.01 { return }

        let horizon = (rows * 0.68).rounded(.down)
        let radius = min(rows * 0.125, columns * 0.09)
        let sunX = columns * 0.5
        // Level with the horizon when the sun is gone: a little above it at the start, an even sink.
        let sunY = horizon - radius + moment.done * radius * 2
        // The light on the water goes first, the sun's last sliver after.
        let light = 1 - smooth((moment.done - 0.6) / 0.4)
        let deep = rows - horizon

        // The sun, and a few small dots around it for a soft edge.
        let reach = radius * 2.7
        let firstRow = max(0, Int((sunY - reach).rounded(.down)))
        let firstColumn = max(0, Int((sunX - reach).rounded(.down)))
        let lastColumn = Int(min(columns - 1, sunX + reach).rounded(.down))
        if firstRow < Int(horizon) && firstColumn <= lastColumn {
            for y in firstRow..<Int(horizon) {
                for x in firstColumn...lastColumn {
                    let away = hypot(Double(x) - sunX, Double(y) - sunY)
                    let inside = clamp(radius - away + 0.5)
                    if inside > 0 {
                        field.dot(Double(x), Double(y), 0.82 * inside * dim, Ink.sun)
                        continue
                    }
                    let glow = 1 - (away / radius - 1) / 1.7
                    if glow > 0 { field.dot(Double(x), Double(y), 0.42 * glow * glow * light * dim, haze) }
                }
            }
        }

        // The sea: rows of small dots, a little bigger as they come nearer.
        let narrow = 1 - 0.75 * smooth(moment.done)
        let time = field.time
        for j in 0..<max(0, Int(deep)) {
            let jj = Double(j)
            let d = jj / deep
            let y = horizon + jj
            let half = radius * (0.7 + 2.6 * d) * narrow
            let fade = 1 - 0.3 * d
            let row = jj * 0.8 + time * 0.3
            for xi in 0..<field.columns {
                let x = Double(xi)
                // A very slow swell, a size change and nothing more.
                let swell = 0.5 + 0.5 * sin(x * 0.07 + row)
                let base = (0.2 + 0.36 * d) * (0.85 + 0.15 * swell)
                let toward = abs(x - sunX) / half
                let on = toward < 1 ? smooth(1 - toward) * light * fade : 0
                if on > 0.02 {
                    let size = max(base, (0.35 + 0.45 * swell) * on * (0.7 + 0.5 * d))
                    field.dot(x, y, size * dim, Ink.mix(water, Ink.sun, on * 0.85))
                } else {
                    field.dot(x, y, base * dim, water)
                }
            }
        }
    }
}
