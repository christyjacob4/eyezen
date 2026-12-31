import Foundation

/// A break screen's scene: a picture made of dots that changes slowly, and the sound that goes with
/// it. Each is a function of the grid and the time, the same one as in `website/lib/calm`.
nonisolated struct BreakScene: Sendable {
    enum Tone: String, Sendable { case warm = "tone-warm", air = "tone-air", night = "tone-night" }
    /// Where the words sit, so the picture can leave them room.
    enum Words: Sendable { case upper, middle, lower }

    /// The flat colour behind the dots, and the words on it.
    let ground: UInt32
    let text: UInt32
    let words: Words
    /// Its sound: a loop in Resources/Sounds.
    let loop: String
    /// The soft, slow tone that suits it, from the same folder.
    let tone: Tone
    /// The moments between two times that have a sound of their own.
    var cues: @Sendable (_ from: Double, _ to: Double) -> [Cue] = { _, _ in [] }
    /// Draws a frame of a break of any length.
    let draw: @Sendable (_ field: inout DotField, _ moment: Moment) -> Void

    /// Where a break is.
    struct Moment: Sendable {
        /// Seconds into the break. It stops when the break does.
        var t: Double
        /// 0 to 1 over the break, evenly. Whatever tells the time follows this.
        var done: Double
        /// 0 to 1 over the first three seconds, eased. The scene arrives with it.
        var arrive: Double
        /// 0 to 1 once the break is done, eased. The scene goes with it.
        var leave: Double

        init(t: Double, length: Double) {
            self.t = min(max(0, t), length)
            done = min(1, max(0, t) / max(length, 0.1))
            arrive = smooth(t / 3)
            leave = smooth((t - length) / 2.5)
        }
    }

    /// A short sound at a moment, such as a drop landing.
    struct Cue: Equatable, Sendable {
        /// Seconds into the break.
        var at: Double
        /// A sound in Resources/Sounds.
        var sound: String
        /// 0 to 1.
        var volume: Double
        /// -1 is left, 1 is right.
        var pan: Double
        /// 1 is as recorded, and higher is faster and higher in pitch.
        var rate: Double
    }

    /// Nil for the themes that aren't drawn.
    static func scene(_ theme: BreakTheme) -> BreakScene? {
        switch theme {
        case .pond: pond
        case .sunset: sunset
        case .rain: rain
        case .hills: hills
        case .fireflies: fireflies
        case .aurora: aurora
        case .snow: snow
        case .breath: breath
        case .embers: embers
        case .deep: deep
        case .petals: petals
        case .night: night
        case .frosted, .photo: nil
        }
    }
}

/// A frame being drawn: a grid of cells, each with room for a dot.
nonisolated struct DotField: Sendable {
    struct Dot: Sendable {
        /// The middle of the dot, in cells.
        var x: Float
        var y: Float
        /// A share of a cell.
        var size: Float
        /// 0xRRGGBB.
        var color: UInt32
    }

    /// Room kept clear for a guide and its words, or for the time left: an oval in shares of the grid, and how clear, from 0 to 1.
    struct Quiet: Sendable {
        var x = 0.5
        var y = 0.5
        var width = 0.3
        var height = 0.36
        var strength: Double
    }

    let columns: Int
    let rows: Int
    /// Seconds, still counting after the break is done.
    var time: Double
    var quiet: [Quiet] = []
    private(set) var dots: [Dot] = []

    init(columns: Int, rows: Int, time: Double) {
        self.columns = columns
        self.rows = rows
        self.time = time
        dots.reserveCapacity(columns * rows)
    }

    /// Draws a dot in a cell, `size` a share of the cell. Places can fall between cells.
    mutating func dot(_ x: Double, _ y: Double, _ size: Double, _ color: UInt32) {
        var size = size
        for quiet in quiet {
            let u = ((x + 0.5) / Double(columns) - quiet.x) / quiet.width
            let v = ((y + 0.5) / Double(rows) - quiet.y) / quiet.height
            let away = u * u + v * v
            if away < 1 { size *= 1 - quiet.strength * smooth((1 - away.squareRoot()) / 0.45) }
        }
        guard size >= 0.05 else { return }
        dots.append(Dot(x: Float(x + 0.5), y: Float(y + 0.5), size: Float(size), color: color))
    }

    /// A cell's width on a screen this big: small enough for a picture, big enough to see it's dots.
    static func pitch(for size: CGSize) -> CGFloat {
        max(3.5, min(size.width * 0.0055, size.height * 0.009))
    }
}

// MARK: - The scenes' maths, as in website/lib/dots/field.ts

nonisolated enum Ink {
    static let ink: UInt32 = 0x17211C
    static let cream: UInt32 = 0xFFF9EC
    static let sky: UInt32 = 0xBBD4FF
    static let pale: UInt32 = 0xDFE9FF
    static let leaf: UInt32 = 0x25B35F
    static let deep: UInt32 = 0x119149
    static let sun: UInt32 = 0xFFDC3D
    static let blue: UInt32 = 0x8FB5FB

    /// Part of the way from one colour to another, in so many steps, so a frame has few colours.
    static func mix(_ a: UInt32, _ b: UInt32, _ t: Double, steps: Double = 8) -> UInt32 {
        let k = (clamp(t) * steps).rounded() / steps
        func part(_ shift: UInt32) -> UInt32 {
            let from = Double((a >> shift) & 255), to = Double((b >> shift) & 255)
            return UInt32((from + (to - from) * k).rounded()) << shift
        }
        return part(16) | part(8) | part(0)
    }
}

nonisolated func clamp(_ x: Double, _ low: Double = 0, _ high: Double = 1) -> Double { min(high, max(low, x)) }

/// Eased in and out, from 0 to 1. `ease` on the website.
nonisolated func smooth(_ x: Double) -> Double {
    let t = clamp(x)
    return t * t * (3 - 2 * t)
}

/// The same "random" number from 0 to 1 every time for a pair of numbers. `hash` on the website.
nonisolated func chance(_ a: Double, _ b: Double = 0) -> Double {
    let s = sin(a * 127.1 + b * 311.7) * 43758.5453
    return s - s.rounded(.down)
}

/// Smooth noise from 0 to 1.
nonisolated func noise(_ x: Double, _ seed: Double = 0) -> Double {
    let i = x.rounded(.down)
    let a = chance(i, seed)
    return a + (chance(i + 1, seed) - a) * smooth(x - i)
}

/// Rough, natural ground: a few sizes of noise on top of each other.
nonisolated func ridge(_ x: Double, _ seed: Double) -> Double {
    noise(x, seed) * 0.55 + noise(x * 2.3, seed + 1) * 0.28 + noise(x * 5.1, seed + 2) * 0.12 + noise(x * 11, seed + 3) * 0.05
}
