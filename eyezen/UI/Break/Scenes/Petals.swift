import Foundation

nonisolated extension BreakScene {
    static let petals = BreakScene(ground: 0x67586D, text: 0xFFF9EC, words: .middle, loop: "petals", tone: .air, cues: Petals.chimes) { field, moment in
        Petals.draw(&field, moment)
    }
}

private nonisolated enum Petals {
    static let pink: UInt32 = 0xF3B8C4
    static let rose: UInt32 = 0xE88FA3

    /// A limb of the branch: points along it as shares of the screen, with its width in cells at the start and the end.
    struct Limb {
        var from: (x: Double, y: Double)
        var to: (x: Double, y: Double)
        var width: (start: Double, end: Double)
    }

    /// A blossoming branch reaching in from the top left.
    static let limbs: [Limb] = [
        Limb(from: (-0.02, 0.09), to: (0.1, 0.14), width: (2.6, 2)),
        Limb(from: (0.1, 0.14), to: (0.22, 0.2), width: (2, 1.5)),
        Limb(from: (0.22, 0.2), to: (0.33, 0.2), width: (1.5, 1)),
        Limb(from: (0.33, 0.2), to: (0.39, 0.27), width: (1, 0.6)),
        Limb(from: (0.1, 0.14), to: (0.15, 0.05), width: (1.3, 0.8)),
        Limb(from: (0.15, 0.05), to: (0.22, 0.01), width: (0.8, 0.5)),
        Limb(from: (0.22, 0.2), to: (0.26, 0.3), width: (1.2, 0.7)),
        Limb(from: (0.26, 0.3), to: (0.25, 0.35), width: (0.7, 0.5)),
        Limb(from: (0.33, 0.2), to: (0.37, 0.12), width: (1, 0.6)),
        Limb(from: (0.37, 0.12), to: (0.45, 0.1), width: (0.6, 0.5)),
    ]

    /// A blossom: where, how big (in cells, at the scale of a 115 row screen) and which pink.
    struct Blossom {
        var x: Double
        var y: Double
        var size: Double
        var rose: Bool
    }

    static let blossoms: [Blossom] = [
        Blossom(x: 0.09, y: 0.12, size: 3.4, rose: false),
        Blossom(x: 0.15, y: 0.05, size: 3, rose: true),
        Blossom(x: 0.21, y: 0.02, size: 2.6, rose: false),
        Blossom(x: 0.19, y: 0.17, size: 3.6, rose: true),
        Blossom(x: 0.28, y: 0.18, size: 3.2, rose: false),
        Blossom(x: 0.26, y: 0.28, size: 3, rose: false),
        Blossom(x: 0.25, y: 0.35, size: 2.6, rose: true),
        Blossom(x: 0.38, y: 0.26, size: 3.2, rose: false),
        Blossom(x: 0.37, y: 0.12, size: 3, rose: true),
        Blossom(x: 0.44, y: 0.1, size: 2.6, rose: false),
        Blossom(x: 0.04, y: 0.1, size: 2.6, rose: true),
    ]

    /// Where petals can settle to, as shares of the width. The middle is left alone, for the words.
    static let lanes: [Double] = [0.06, 0.15, 0.23, 0.78, 0.87, 0.95]
    static let petalCount = 7
    static let fall = 44.0
    static let cycleSeconds = fall * 1.2

    /// The notes of a wind chime far off, every eight seconds or so, sometimes with a second close behind.
    static func chimes(from: Double, to: Double) -> [BreakScene.Cue] {
        var list: [BreakScene.Cue] = []
        for n in max(0, Int(((from - 6) / 8).rounded(.down)))...max(0, Int((to / 8).rounded(.up))) {
            let i = Double(n)
            for k in 0..<(chance(i, 51) > 0.55 ? 2 : 1) {
                let second = Double(k)
                let at = 3 + i * 8 + (chance(i, 52) - 0.5) * 4 + second * (0.5 + 0.6 * chance(i, 53))
                guard at >= from, at < to else { continue }
                let note = 1 + Int(chance(i * 2 + second, 54) * 5)
                list.append(BreakScene.Cue(at: at, sound: "chime-\(note)", volume: (0.4 + 0.3 * chance(i, 55)) * (k > 0 ? 0.6 : 1), pan: 0.6 * chance(i, 56), rate: 1))
            }
        }
        return list.sorted { $0.at < $1.at }
    }

    static func draw(_ field: inout DotField, _ moment: BreakScene.Moment) {
        let columns = field.columns
        let rows = field.rows
        let width = Double(columns)
        let height = Double(rows)
        let dim = moment.arrive * (1 - moment.leave)
        if dim <= 0.01 { return }
        let scale = min(width / 180, height / 115)
        let t = moment.t

        let wood = drawBranch(&field, scale: scale, dim: dim)
        drawBlossoms(&field, scale: scale, dim: dim, t: t, wood: wood)

        // Petals that let go: each one waits, drops from a blossom, slides to a quiet lane and turns as it falls.
        for n in 0..<petalCount {
            let nn = Double(n)
            let clock = t / cycleSeconds + nn / Double(petalCount)
            let round = clock.rounded(.down)
            let life = (clock - round) * 1.2
            if life >= 1 { continue }
            let seed = nn * 17 + round * 5.3
            let from = blossoms[Int((chance(seed, 1) * Double(blossoms.count)).rounded(.down))]
            let lane = lanes[(n + (Int(round) % 2) * 3) % lanes.count] + (chance(seed, 2) - 0.5) * 0.05
            let slide = smooth(life * 1.5)
            let px = (from.x + (lane - from.x) * slide) * width + sin(life * 9 + seed) * 4 * scale * smooth(life * 6)
            let start = from.y * height + 5 * scale
            let py = start + (height * 1.04 - start) * life
            // Quiet where the words sit, and growing out of the blossom at the start.
            let middle = smooth((0.34 - abs(px / width - 0.5)) / 0.12)
            let grow = smooth(life * 12) * (1 - smooth((life - 0.94) / 0.06))
            let show = grow * (1 - 0.85 * middle) * dim
            if show <= 0.02 { continue }

            // Turning: the angle in the picture, and how much of its width we see.
            let spin = life * 4.2 + chance(seed, 3) * 6.28
            let seen = 0.5 + 0.5 * abs(cos(life * 5.5 + chance(seed, 4) * 6.28))
            let long = 2.4 * max(scale, 0.9)
            let wide = long * 0.55 * seen
            let c = cos(spin)
            let s = sin(spin)
            let colour = seen < 0.72 ? rose : pink
            let firstRow = max(0, Int((py - long - 1).rounded(.down)))
            let lastRow = min(rows - 1, Int((py + long + 1).rounded(.up)))
            let firstColumn = max(0, Int((px - long - 1).rounded(.down)))
            let lastColumn = min(columns - 1, Int((px + long + 1).rounded(.up)))
            if firstRow > lastRow || firstColumn > lastColumn { continue }
            for y in firstRow...lastRow {
                for x in firstColumn...lastColumn {
                    let dx = Double(x) - px
                    let dy = Double(y) - py
                    let u = (dx * c + dy * s) / long
                    let v = (dy * c - dx * s) / wide
                    let out = (hypot(u, v) - 1) * min(long, wide)
                    let inside = clamp(0.5 - out)
                    if inside * show > 0.06 { field.dot(Double(x), Double(y), 0.95 * inside * show, colour) }
                }
            }
        }
    }

    /// The branch, in ink. Each cell is covered by how far it sits inside the limb. Returns how much, by cell.
    private static func drawBranch(_ field: inout DotField, scale: Double, dim: Double) -> [Int: Double] {
        var wood: [Int: Double] = [:]
        let columns = field.columns
        let rows = field.rows
        let width = Double(columns)
        let height = Double(rows)
        for limb in limbs {
            let ax = limb.from.x * width
            let ay = limb.from.y * height
            let bx = limb.to.x * width
            let by = limb.to.y * height
            let dx = bx - ax
            let dy = by - ay
            let reach = max(limb.width.start, limb.width.end) * scale + 1
            let firstRow = max(0, Int((min(ay, by) - reach).rounded(.down)))
            let lastRow = min(rows - 1, Int((max(ay, by) + reach).rounded(.up)))
            let firstColumn = max(0, Int((min(ax, bx) - reach).rounded(.down)))
            let lastColumn = min(columns - 1, Int((max(ax, bx) + reach).rounded(.up)))
            if firstRow > lastRow || firstColumn > lastColumn { continue }
            for y in firstRow...lastRow {
                for x in firstColumn...lastColumn {
                    let px = Double(x)
                    let py = Double(y)
                    let along = clamp(((px - ax) * dx + (py - ay) * dy) / (dx * dx + dy * dy))
                    let away = hypot(px - (ax + dx * along), py - (ay + dy * along))
                    let half = (limb.width.start + (limb.width.end - limb.width.start) * along) * scale * 0.5
                    let inside = clamp(half - away + 0.5)
                    guard inside > 0.02 else { continue }
                    field.dot(px, py, 0.9 * inside * dim, Ink.ink)
                    wood[y * columns + x] = max(0.9 * inside, wood[y * columns + x] ?? 0)
                }
            }
        }
        return wood
    }

    /// The blossoms: five rounded petals round a darker heart, swaying a little.
    private static func drawBlossoms(_ field: inout DotField, scale: Double, dim: Double, t: Double, wood: [Int: Double]) {
        let columns = field.columns
        let rows = field.rows
        for (i, b) in blossoms.enumerated() {
            let ii = Double(i)
            let cx = b.x * Double(columns) + 0.5 * scale * sin(t * 0.13 + ii * 1.7)
            let cy = b.y * Double(rows) + 0.4 * scale * sin(t * 0.11 + ii * 2.3)
            let r = b.size * 1.3 * scale
            let turn = ii * 0.9
            let firstRow = max(0, Int((cy - r - 2).rounded(.down)))
            let lastRow = min(rows - 1, Int((cy + r + 2).rounded(.up)))
            let firstColumn = max(0, Int((cx - r - 2).rounded(.down)))
            let lastColumn = min(columns - 1, Int((cx + r + 2).rounded(.up)))
            if firstRow > lastRow || firstColumn > lastColumn { continue }
            for y in firstRow...lastRow {
                for x in firstColumn...lastColumn {
                    let dx = Double(x) - cx
                    let dy = Double(y) - cy
                    let away = hypot(dx, dy)
                    let lobes = 0.78 + 0.22 * cos(5 * (atan2(dy, dx) + turn))
                    let inside = clamp(r * lobes - away + 0.5)
                    if inside <= 0.02 { continue }
                    let heart = away < r * 0.3
                    let size = (heart ? 0.7 : 0.95) * inside
                    // The edge of a flower goes behind the wood, not on it as a smaller dot.
                    if size < wood[y * columns + x] ?? 0 { continue }
                    field.dot(Double(x), Double(y), size * dim, heart ? Ink.ink : b.rose ? rose : pink)
                }
            }
        }
    }
}
