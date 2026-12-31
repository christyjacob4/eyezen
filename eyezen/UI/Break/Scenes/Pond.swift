import Foundation

nonisolated extension BreakScene {
    static let pond = BreakScene(ground: 0x4A6CA4, text: 0xFFF9EC, words: .middle, loop: "pond", tone: .warm, cues: Pond.cues) { field, moment in
        Pond.draw(&field, moment)
    }
}

private nonisolated enum Pond {
    /// Seconds between drops, about, and how long a drop's rings can be seen.
    static let every = 2.0
    static let life = 9.0
    /// A drop falls into view this long before it lands.
    static let fall = 0.34
    /// How much longer a row of the pond is than it is wide, so rings come out wide and low.
    static let depth = 2.3

    static let water: UInt32 = 0x6386C0
    static let shade: UInt32 = 0x2B477B
    /// The pond's colours lit and shaded, in six steps from flat water.
    static let lit: [UInt32] = (0...5).map { Ink.mix(water, Ink.pale, Double($0) / 5, steps: 5) }
    static let shaded: [UInt32] = (0...5).map { Ink.mix(water, shade, Double($0) / 5, steps: 5) }

    /// A drop: when it lands, where (as shares of the pond), and how big it is, from 0.5 to 1.
    struct Drop {
        var n: Int
        var at: Double
        var x: Double
        var y: Double
        var size: Double
    }

    /// A drop's rings, ready for the frame.
    struct Ring {
        var k: Int
        var x: Double
        var front: Double
        /// The ripples behind the first ring, and the swell ahead of it.
        var back: Double
        var ahead: Double
        var height: Double
    }

    /// A row of the pond.
    struct Row {
        var y: Double
        var scale: Double
    }

    /// The nth drop.
    static func drop(_ n: Int) -> Drop {
        let d = Double(n)
        let x = n % 2 != 0 ? 0.56 + 0.38 * chance(d, 2) : 0.06 + 0.38 * chance(d, 2)
        var y = 0.2 + 0.72 * chance(d, 3)
        // Not on the words.
        if abs(x - 0.5) < 0.27 && abs(y - 0.5) < 0.17 { y = y < 0.5 ? 0.27 : 0.76 }
        return Drop(n: n, at: 0.8 + d * every + (chance(d, 1) - 0.5) * 1.1, x: x, y: y, size: 0.5 + 0.5 * chance(d, 4))
    }

    /// The drops that land from one time to another.
    static func dropsBetween(_ from: Double, _ to: Double) -> [Drop] {
        var list: [Drop] = []
        let first = max(0, Int(((from - 1.4) / every).rounded(.down)))
        let last = Int((to / every).rounded(.up))
        guard first <= last else { return list }
        for n in first...last {
            let d = drop(n)
            if d.at >= from && d.at < to { list.append(d) }
        }
        return list
    }

    static func cues(_ from: Double, _ to: Double) -> [BreakScene.Cue] {
        dropsBetween(from, to).map { d in
            let n = Double(d.n)
            return BreakScene.Cue(
                at: d.at,
                sound: "drop-\(1 + Int((chance(n, 5) * 6).rounded(.down)))",
                // Far drops are quieter, and big ones lower.
                volume: (0.35 + 0.65 * d.y) * (0.5 + 0.5 * d.size),
                pan: (d.x - 0.5) * 1.5,
                rate: 1.18 - 0.3 * d.size + 0.1 * chance(n, 6)
            )
        }
    }

    /// Rows of the pond from the far shore down. They get further apart, and the dots bigger, as they come near.
    static func rowsOf(_ rows: Double) -> [Row] {
        var list: [Row] = []
        var y = 0.6
        while y < rows + 1 {
            let scale = 0.56 + 0.7 * (y / rows)
            list.append(Row(y: y, scale: scale))
            y += scale
        }
        return list
    }

    static func draw(_ field: inout DotField, _ moment: BreakScene.Moment) {
        let columns = Double(field.columns)
        let rows = Double(field.rows)
        let dim = moment.arrive * (1 - moment.leave)
        if dim <= 0 { return }
        // The rings go on spreading while the scene leaves.
        let now = moment.t + moment.leave * 2
        let list = rowsOf(rows)
        let speed = max(9, columns * 0.062)
        let wave = max(8, columns * 0.062)

        var rings: [Ring] = []
        for d in dropsBetween(now - life, now) {
            let age = now - d.at
            let target = d.y * rows
            let k = list.firstIndex { $0.y >= target } ?? list.count - 1
            let front = speed * age * (1 - 0.028 * age)
            let height = d.size * smooth(age * 3) * exp(-age / 4.2) * (1 - smooth((age - life + 2.5) / 2.5)) * 2.1
            rings.append(Ring(k: k, x: d.x * columns, front: front, back: wave * (0.95 + 0.3 * age), ahead: wave * 0.42, height: height))
        }

        var near: [Ring] = []
        near.reserveCapacity(rings.count)
        for (k, row) in list.enumerated() {
            let y = row.y
            let scale = row.scale
            let shift = k % 2 != 0 ? 0.5 : 0
            let far = smooth(y / (rows * 0.13))
            near.removeAll(keepingCapacity: true)
            for r in rings where abs(Double(k - r.k)) * depth < r.front + r.ahead * 2.5 { near.append(r) }
            // How close the row is to the words, up and down.
            let talkRow = smooth(1 - abs(y / rows - 0.5) / 0.14)
            let breathY = y * 0.08
            let breathRow = sin(y * 0.11 - now * 0.22)
            var x = (shift - 1) * scale
            while x < columns + scale {
                let across = x / columns
                let side = abs(across - 0.5) * 2
                let edge = 1 - 0.4 * smooth((side - 0.6) / 0.4)
                let talk = 1 - 0.35 * smooth(1 - abs(across - 0.5) / 0.3) * talkRow

                // How the water slopes here, with every ring that's passing, and how much of that faces the light.
                var slope = 0.0
                for r in near {
                    let u = (x - r.x) / scale
                    let v = Double(k - r.k) * depth
                    let away = hypot(u, v)
                    let behind = away - r.front
                    let reach = behind > 0 ? r.ahead : r.back
                    if behind > r.ahead * 2.5 || behind < -r.back * 2.5 { continue }
                    let ratio = behind / reach
                    let swell = exp(-(ratio * ratio)) * r.height
                    // Rings are tighter at the back of the train than at the front.
                    let turn = (behind * (1 - (0.22 * behind) / (r.back * 2.5))) / wave
                    let lean = -0.45 * u - 0.9 * v
                    slope += (sin(turn * Double.pi * 2) * swell * lean) / (away == 0 ? 1 : away)
                }
                // The pond is never quite flat: a slow, wide breath under it all.
                slope += 0.1 * sin(x * 0.045 + breathY + now * 0.35) * breathRow

                let light = clamp(abs(slope) * 1.25)
                let step = Int((light * 5 + 0.5).rounded(.down))
                let lift = (slope > 0 ? 0.52 : 0.42) * light * (0.5 + 0.5 * talk)
                let size = (0.4 * edge * talk + lift) * scale * far
                field.dot(x, y, size * dim, slope > 0 ? lit[step] : shaded[step])
                x += scale
            }
        }

        // Each drop, falling: a bead that lengthens as it comes, and a small one thrown back up.
        for d in dropsBetween(now - 0.5, now + fall) {
            let until = d.at - now
            let nearness = 0.5 + 0.8 * d.y
            let x = d.x * columns
            let y = d.y * rows
            if until > 0 {
                let gone = 1 - until / fall
                let above = rows * 0.2 * nearness * (1 - gone * gone)
                let grow = smooth(gone * 2.5)
                for i in 0..<4 {
                    let beads = Double(i)
                    let size = nearness * d.size * (1.15 - beads * 0.26) * grow * dim
                    field.dot(x, y - above - beads * 0.62 * nearness, size, Ink.pale)
                }
            } else {
                let up = -until / 0.5
                let size = nearness * d.size * 0.95 * (1 - smooth((up - 0.55) / 0.45)) * dim
                field.dot(x, y - sin(up * Double.pi) * 4.2 * nearness * d.size, size, Ink.pale)
            }
        }
    }
}
