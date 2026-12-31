import Foundation

nonisolated extension BreakScene {
    private static let swellSeconds = 4.0
    private static let breathSeconds = 10.0
    private static let breathDim: UInt32 = 0x6F7A70

    /// 0 to 1 and back: four seconds up, six down, with rounded turns and no overshoot.
    private static func swell(_ t: Double) -> Double {
        let q = t.truncatingRemainder(dividingBy: breathSeconds)
        if q < swellSeconds { return 0.5 - 0.5 * cos(Double.pi * q / swellSeconds) }
        return 0.5 + 0.5 * cos(Double.pi * (q - swellSeconds) / (breathSeconds - swellSeconds))
    }

    static let breath = BreakScene(ground: 0x17211C, text: 0xFFF9EC, words: .middle, loop: "breath", tone: .warm) { field, moment in
        let dim = moment.arrive * (1 - moment.leave)
        guard dim > 0 else { return }
        let columns = Double(field.columns), rows = Double(field.rows)
        let e = swell(moment.t)
        let ry = min(rows * 0.47, columns * 0.4) * (0.9 + 0.13 * e)
        let rx = min(ry * 1.45, columns * 0.48)
        let cx = columns / 2, cy = rows / 2
        let gap = 2.0
        var k = 0.0, y = 0.0
        while y < rows + 1 {
            var x = k.truncatingRemainder(dividingBy: 2) * (gap / 2)
            while x < columns + 1 {
                defer { x += gap }
                let p = hypot((x - cx) / rx, (y - cy) / ry)
                if p >= 1 { continue }
                // A quiet middle, a bright ring about two thirds out, fading to nothing at the rim.
                let body = p < 0.62 ? 0.12 + 0.88 * smooth(p / 0.62) : pow(1 - smooth((p - 0.62) / 0.38), 1.15)
                // Nothing behind the words.
                let away = hypot((x - cx) / (columns * 0.42), (y - cy) / (rows * 0.19))
                let hush = 1 - smooth((1 - away) / 0.6)
                let light = body * hush * (0.7 + 0.3 * e)
                field.dot(x, y, 1.02 * light * dim, Ink.mix(breathDim, Ink.sky, light, steps: 12))
            }
            k += 1
            y = k * gap * 0.866
        }
    }
}
