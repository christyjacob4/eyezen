import Foundation

nonisolated extension BreakScene {
    private static let nightGrid: UInt32 = 0x46564D
    /// How wide the edge of the dark is, where the dots shrink.
    private static let nightEdge = 0.55

    /// Even slower in and out than `smooth`.
    private static func settle(_ x: Double) -> Double {
        let t = clamp(x)
        return t * t * t * (t * (t * 6 - 15) + 10)
    }

    /// Small steady stars, as shares of the width and height. They keep clear of the words and of the row of seconds.
    private static let stars: [(x: Double, y: Double, size: Double)] = [
        (0.09, 0.2, 0.34), (0.19, 0.09, 0.26), (0.31, 0.24, 0.3), (0.43, 0.1, 0.26), (0.6, 0.16, 0.3),
        (0.9, 0.12, 0.26), (0.93, 0.5, 0.34), (0.08, 0.55, 0.28), (0.2, 0.72, 0.26), (0.82, 0.7, 0.3),
    ]

    static let night = BreakScene(ground: 0x17211C, text: 0xFFF9EC, words: .middle, loop: "night", tone: .night) { field, moment in
        let dim = moment.arrive * (1 - moment.leave)
        guard dim >= 0.02 else { return }
        let columns = field.columns, rows = field.rows
        let width = Double(columns), height = Double(rows)
        let t = moment.t
        // The grid goes dark by the thirteenth second, evenly, and half of it comes back over the last five.
        let left = moment.done > 0 ? moment.t / moment.done - moment.t : .infinity
        let dusk = smooth((t - 2) / 11)
        let dawn = settle((5 - left) / 5)
        let reach = 1.6 * (1 - dusk).squareRoot()

        // Things that own a cell, so the grid leaves it alone.
        var taken = Set<Int>()
        func place(_ x: Int, _ y: Int, _ size: Double, _ color: UInt32) {
            guard size * dim >= 0.05, x >= 0, y >= 0, x < columns, y < rows else { return }
            taken.insert(y * columns + x)
            field.dot(Double(x), Double(y), size * dim, color)
        }

        // The moon, a thin crescent: a disc less a slightly smaller one, edges drawn by size alone.
        let moon = settle((t - 7) / 5) * (1 - dawn)
        if moon > 0.02 {
            let radius = min(height * 0.075, width * 0.06)
            let mx = width * 0.76, my = height * 0.25
            let bx = mx + radius * 0.58, by = my - radius * 0.25, br = radius * 0.92
            for y in Int((my - radius - 1).rounded(.down))...Int((my + radius + 1).rounded(.down)) {
                for x in Int((mx - radius - 1).rounded(.down))...Int((mx + radius + 1).rounded(.down)) {
                    let outer = hypot(Double(x) + 0.5 - mx, Double(y) + 0.5 - my) - radius
                    let inner = br - hypot(Double(x) + 0.5 - bx, Double(y) + 0.5 - by)
                    place(x, y, clamp(0.5 - max(outer, inner)) * 0.72 * moon, Ink.cream)
                }
            }
        }

        // Stars come in as the dark reaches them, and go as the light comes back.
        for (i, star) in stars.enumerated() {
            let x = Int((star.x * width + 0.5).rounded(.down)), y = Int((star.y * height + 0.5).rounded(.down))
            let nx = (Double(x) + 0.5) / width * 2 - 1
            let ny = (Double(y) + 0.5) / height * 2 - 1
            let dark = 1 - clamp((reach - hypot(nx, ny) / 2.0.squareRoot()) / nightEdge)
            let arrived = settle((t - 6 - Double(i) * 0.4) / 2.5)
            place(x, y, star.size * clamp((dark - 0.6) / 0.4) * arrived * (1 - dawn), Ink.cream)
        }

        // The grid: dark from the edges in, then back from the bottom up. Quieter behind the words.
        for y in 0..<rows {
            let ny = (Double(y) + 0.5) / height * 2 - 1
            let bottom = 1 - (Double(y) + 0.5) / height
            let lift = clamp(abs(ny + 0.03) - 0.16, 0, 0.2) / 0.2
            for x in 0..<columns {
                let nx = (Double(x) + 0.5) / width * 2 - 1
                let edge = hypot(nx, ny) / 2.0.squareRoot()
                let lit = max(smooth((reach - edge) / nightEdge), 0.55 * smooth((dawn * 1.9 - bottom) / 0.9))
                if lit < 0.01 { continue }
                let hush = 0.25 + 0.75 * smooth(max(lift, clamp((abs(nx) - 0.3) / 0.2)))
                let size = 0.5 * lit * hush * dim
                if size < 0.05 || taken.contains(y * columns + x) { continue }
                field.dot(Double(x), Double(y), size, nightGrid)
            }
        }
    }
}
