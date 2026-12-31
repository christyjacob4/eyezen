import Foundation

nonisolated extension BreakScene {
    /// The sea at sunset that eyezen.dev opens on, for the welcome to open on too. The sun rises as it arrives. The same
    /// picture as `sea` in `website/lib/dots/views.ts` once it has settled. It isn't a break's scene, so it has no sound.
    static let opening = BreakScene(ground: Ink.ink, text: Ink.cream, words: .upper, loop: "", tone: .warm) { field, moment in
        OpeningSea.draw(&field, moment)
    }
}

private nonisolated enum OpeningSea {
    private static let crest: UInt32 = 0x9FC0FB, far: UInt32 = 0x41639C, near: UInt32 = 0x5480C8

    static func draw(_ field: inout DotField, _ moment: BreakScene.Moment) {
        let columns = Double(field.columns), rows = Double(field.rows), time = field.time
        let horizon = (rows * 0.63).rounded(.down), deep = rows - horizon
        let sunX = columns * 0.745, sunR = min(rows * 0.15, columns * 0.17)
        let risen = moment.arrive
        let sunY = horizon + sunR * 1.05 - risen * sunR * 1.5

        for y in 0..<Int(max(0, horizon - 4)) {
            for x in 0..<field.columns where chance(Double(x) * 1.7, Double(y) * 3.1) > 0.9935 {
                // None behind the words.
                guard Double(y) > rows * 0.1, Double(x) > columns * 0.5 || Double(y) < rows * 0.2 else { continue }
                field.dot(Double(x), Double(y), risen * (0.32 + 0.15 * sin(time * 1.5 + Double(x))), Ink.cream)
            }
        }

        // The sun, and its glow in the sky.
        for y in max(0, Int(sunY - sunR * 2.6))..<Int(horizon) {
            for x in max(0, Int(sunX - sunR * 3))..<min(field.columns, Int((sunX + sunR * 3).rounded(.up))) {
                let away = hypot(Double(x) - sunX, Double(y) - sunY) / sunR
                if away < 1 {
                    field.dot(Double(x), Double(y), 0.94, Ink.sun)
                } else if away < 2.7 {
                    field.dot(Double(x), Double(y), risen * 0.34 * pow(1 - (away - 1) / 1.7, 1.6), Ink.sun)
                }
            }
        }

        for row in 0..<Int(deep) {
            let j = Double(row), depth = j / deep
            for column in 0..<field.columns {
                let x = Double(column), w = wave(x, j, depth, time)
                let size = risen * (0.2 + 0.56 * depth) * (0.66 + 0.42 * w)
                let path = abs(x - sunX - sin(j * 1.3 + time * 0.8) * (1 + depth * 3)) / (sunR * (0.5 + depth * 0.75))
                let lit = path < 1 && w > -0.25 + path * 0.7
                field.dot(x, horizon + j + w * (0.1 + 0.4 * depth), lit ? min(0.94, size * 1.3 + 0.12) : size * hush(x / columns, (horizon + j) / rows),
                          lit ? Ink.sun : w > 0.62 ? crest : depth < 0.3 ? far : near)
            }
        }
    }

    private static func wave(_ x: Double, _ y: Double, _ depth: Double, _ t: Double) -> Double {
        0.5 * sin((x * 0.1) / (0.35 + depth) + t * 0.9 + y * 0.9) + 0.35 * sin((x * 0.037) / (0.35 + depth) - t * 0.55 + y * 1.7)
            + 0.15 * sin(x * 0.31 + t * 1.3 + y * 0.4)
    }

    /// Quieter dots behind the words, from 0.3 to 1.
    private static func hush(_ across: Double, _ down: Double) -> Double {
        0.3 + 0.7 * max(clamp((across - 0.36) / 0.14), clamp((down - 0.78) / 0.1))
    }
}
