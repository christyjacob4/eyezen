import SwiftUI

/// Pictures made of round dots. A picture is rows of characters, one per dot: "." is no dot and a
/// letter is an ink. The larger ones are drawn by `website/art` and copied into Resources/Pictures.
enum Dots {
    static func paint(_ ink: Character) -> Color {
        switch ink {
        case "k": Paint.ink
        case "c": Paint.cream
        case "s": Paint.sky
        case "p": Paint.pale
        case "g": Paint.leaf
        case "d": Paint.leafDeep
        case "y": Paint.sun
        default: .clear
        }
    }

    /// One path per ink, so a picture is a handful of fills however many dots it has.
    static func paths(_ rows: [String], pitch: CGFloat, origin: CGPoint = .zero, dot: CGFloat = 0.86) -> [(Character, Path)] {
        var paths: [Character: Path] = [:]
        let inset = pitch * (1 - dot) / 2, side = pitch * dot
        for (y, row) in rows.enumerated() {
            for (x, ink) in row.enumerated() where ink != "." && ink != "_" {
                paths[ink, default: Path()].addEllipse(in: CGRect(x: origin.x + CGFloat(x) * pitch + inset,
                                                                  y: origin.y + CGFloat(y) * pitch + inset,
                                                                  width: side, height: side))
            }
        }
        return paths.sorted { $0.key < $1.key }.map { ($0.key, $0.value) }
    }

    /// `top` laid over `rows` at a column and row. "." shows what's underneath and "_" clears it.
    static func stamp(_ rows: [String], _ patch: DotArt.Patch) -> [String] {
        guard !patch.rows.isEmpty else { return rows }
        return rows.enumerated().map { y, row in
            guard patch.rows.indices.contains(y - patch.y) else { return row }
            var line = Array(row)
            for (i, ink) in patch.rows[y - patch.y].enumerated() where ink != "." && line.indices.contains(patch.x + i) {
                line[patch.x + i] = ink == "_" ? "." : ink
            }
            return String(line)
        }
    }

    /// Dot digits and a few letters, five by seven.
    static let glyphs: [Character: [String]] = [
        "0": ["01110", "10001", "10001", "10001", "10001", "10001", "01110"],
        "1": ["00100", "01100", "00100", "00100", "00100", "00100", "01110"],
        "2": ["01110", "10001", "00001", "00110", "01000", "10000", "11111"],
        "3": ["01110", "10001", "00001", "00110", "00001", "10001", "01110"],
        "4": ["00010", "00110", "01010", "10010", "11111", "00010", "00010"],
        "5": ["11111", "10000", "11110", "00001", "00001", "10001", "01110"],
        "6": ["01110", "10000", "10000", "11110", "10001", "10001", "01110"],
        "7": ["11111", "00001", "00010", "00100", "00100", "01000", "01000"],
        "8": ["01110", "10001", "10001", "01110", "10001", "10001", "01110"],
        "9": ["01110", "10001", "10001", "01111", "00001", "00001", "01110"],
        ":": ["0", "0", "1", "0", "1", "0", "0"],
    ]

    /// Where the lit dots of a line of digits are, a dot apart, seven rows tall.
    static func lit(_ text: String) -> (width: Int, dots: [(x: Int, y: Int)]) {
        var dots: [(Int, Int)] = []
        var x = 0
        for character in text {
            guard let glyph = glyphs[character] else { continue }
            for (y, row) in glyph.enumerated() {
                for (dx, bit) in row.enumerated() where bit == "1" { dots.append((x + dx, y)) }
            }
            x += glyph[0].count + 1
        }
        return (max(0, x - 1), dots)
    }
}

/// A drawn picture, with patches for the parts that move.
struct DotArt: Decodable {
    struct Patch: Decodable {
        let x: Int
        let y: Int
        let rows: [String]
    }

    let rows: [String]
    /// The hero cat's tail through one sway, and its eye closing.
    let tail: [Patch]?
    let blink: [Patch]?

    var columns: Int { rows.first?.count ?? 1 }

    static let cat = load("hero-cat")
    static let peekingCat = load("peeking-cat")
    static let questionCat = load("question-cat")
    static let faraway = load("faraway")
    static let padlock = load("padlock")

    private static func load(_ name: String) -> DotArt {
        guard let url = Bundle.main.url(forResource: name, withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let art = try? JSONDecoder().decode(DotArt.self, from: data)
        else {
            assertionFailure("Missing picture \(name)")
            return DotArt(rows: ["."], tail: nil, blink: nil)
        }
        return art
    }
}

/// A picture that fits the space it's given.
struct DotPicture: View {
    let rows: [String]
    var dot: CGFloat = 0.86
    /// Swaps inks, say to light a picture for a different ground.
    var swap: [Character: Color] = [:]

    var body: some View {
        let columns = rows.map(\.count).max() ?? 1
        Canvas { context, size in
            let pitch = min(size.width / CGFloat(columns), size.height / CGFloat(rows.count))
            let origin = CGPoint(x: (size.width - pitch * CGFloat(columns)) / 2, y: (size.height - pitch * CGFloat(rows.count)) / 2)
            for (ink, path) in Dots.paths(rows, pitch: pitch, origin: origin, dot: dot) {
                context.fill(path, with: .color(swap[ink] ?? Dots.paint(ink)))
            }
        }
        .aspectRatio(CGFloat(columns) / CGFloat(max(1, rows.count)), contentMode: .fit)
        .accessibilityHidden(true)
    }
}

// MARK: - Numbers in dots

/// The time on a small dot display: lit digits on a field of faint dots.
struct DotClock: View {
    let text: String
    var pitch: CGFloat = 7
    var lit: Color = Paint.ink
    var unlit: Color = Paint.ink.opacity(0.14)
    /// Faint rows above and below the digits.
    var margin = 1

    var body: some View {
        Canvas { context, size in
            let columns = Int(size.width / pitch)
            let rows = 7 + margin * 2
            let left = (size.width - CGFloat(columns) * pitch) / 2
            let digits = Dots.lit(text)
            let start = (columns - digits.width) / 2
            let on = Set(digits.dots.map { ($0.x + start) + ($0.y + margin) * columns })
            var bright = Path(), faint = Path()
            for y in 0..<rows {
                for x in 0..<columns {
                    let centre = CGPoint(x: left + (CGFloat(x) + 0.5) * pitch, y: (CGFloat(y) + 0.5) * pitch)
                    if on.contains(x + y * columns) {
                        bright.addDot(centre, pitch * 0.88)
                    } else {
                        faint.addDot(centre, pitch * 0.34)
                    }
                }
            }
            context.fill(faint, with: .color(unlit))
            context.fill(bright, with: .color(lit))
        }
        .frame(height: CGFloat(7 + margin * 2) * pitch)
        .accessibilityElement()
        .accessibilityLabel(text)
    }
}

/// A countdown as a row of dots, one for each minute (or second): the ones left are full, the
/// ones gone are small.
struct DotCountdown: View {
    /// How much is left, from 0 to 1.
    let remaining: Double
    let count: Int
    var lit: Color = Paint.ink
    var unlit: Color = Paint.ink.opacity(0.3)
    var perRow = 25
    var maxDot: CGFloat = 9

    var body: some View {
        let rows = max(1, Int((Double(count) / Double(perRow)).rounded(.up)))
        let columns = min(count, perRow)
        Canvas { context, size in
            let pitch = size.width / CGFloat(columns)
            let full = min(maxDot, pitch * 0.8)
            let left = remaining * Double(count)
            var on = Path(), off = Path()
            for index in 0..<count {
                let centre = CGPoint(x: (CGFloat(index % columns) + 0.5) * pitch,
                                     y: (CGFloat(index / columns) + 0.5) * size.height / CGFloat(rows))
                // Time runs out from the left. The dot it's on shrinks as it goes.
                let share = min(1, max(0, left - Double(count - 1 - index)))
                if share > 0.02 {
                    on.addDot(centre, full * (0.38 + 0.62 * share))
                } else {
                    off.addDot(centre, full * 0.38)
                }
            }
            context.fill(off, with: .color(unlit))
            context.fill(on, with: .color(lit))
        }
        .frame(height: CGFloat(rows) * (maxDot + 4))
        .accessibilityHidden(true)
    }
}

/// A share of something as a row of dots: full dots up to it, small ones after.
struct DotBar: View {
    let fraction: Double
    var tint: Color = Paint.leaf
    var unlit: Color = Theme.unlit
    var height: CGFloat = 6

    var body: some View {
        Canvas { context, size in
            let pitch = height * 1.3
            let count = max(1, Int(size.width / pitch))
            let step = size.width / CGFloat(count)
            let filled = max(1, Int((min(1, max(0, fraction)) * Double(count)).rounded()))
            var on = Path(), off = Path()
            for index in 0..<count {
                let centre = CGPoint(x: (CGFloat(index) + 0.5) * step, y: size.height / 2)
                if index < filled { on.addDot(centre, height) } else { off.addDot(centre, height * 0.4) }
            }
            context.fill(off, with: .color(unlit))
            context.fill(on, with: .color(tint))
        }
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

/// A ring of dots, lit clockwise from the top.
struct DotRing: View {
    let progress: Double
    var count = 20
    var dot: CGFloat = 5
    var lit: Color = Paint.leaf
    var unlit: Color = Theme.unlit

    var body: some View {
        Canvas { context, size in
            Self.draw(in: context, centre: CGPoint(x: size.width / 2, y: size.height / 2),
                      radius: min(size.width, size.height) / 2 - dot / 2, progress: progress, count: count, dot: dot, lit: lit, unlit: unlit)
        }
        .animation(nil, value: progress)
        .accessibilityHidden(true)
    }

    static func draw(in context: GraphicsContext, centre: CGPoint, radius: CGFloat, progress: Double, count: Int,
                     dot: CGFloat, lit: Color, unlit: Color, small: CGFloat = 0.4) {
        var on = Path(), off = Path()
        let filled = progress * Double(count)
        for index in 0..<count {
            let angle = 2 * Double.pi * Double(index) / Double(count) - .pi / 2
            let point = CGPoint(x: centre.x + radius * cos(angle), y: centre.y + radius * sin(angle))
            let share = min(1, max(0, filled - Double(index)))
            if share > 0.02 { on.addDot(point, dot * (small + (1 - small) * share)) } else { off.addDot(point, dot * small) }
        }
        context.fill(off, with: .color(unlit))
        context.fill(on, with: .color(lit))
    }
}

/// How large a dot is for a level from 0 (nothing) to 4 (the most), as a share of its cell.
enum DotScale {
    static let sizes: [CGFloat] = [0.24, 0.46, 0.64, 0.8, 0.96]
    static func size(_ level: Int) -> CGFloat { sizes[min(max(level, 0), 4)] }
}

extension Path {
    mutating func addDot(_ centre: CGPoint, _ diameter: CGFloat) {
        addEllipse(in: CGRect(x: centre.x - diameter / 2, y: centre.y - diameter / 2, width: diameter, height: diameter))
    }
}

// MARK: - The meadow

/// Grass in halftone, growing towards the ground, with the cat on its laptop if you like. The
/// same scene as the top of eyezen.dev, by day or by night.
struct Meadow: View {
    struct Inks {
        let sky: Color
        let grass: Color
        let ground: Color
        /// Stand-ins for the cat's own inks, so it shows on this sky.
        var cat: [Character: Color] = [:]

        static let day = Inks(sky: Paint.sky, grass: Paint.leaf, ground: Paint.leafDeep)
        /// Moonlight: the same meadow in the dark, and a cat lit in blue.
        static let night = Inks(sky: Color(hex: 0x0E1714), grass: Color(hex: 0x1B6B3E), ground: Color(hex: 0x134D2D),
                                cat: ["k": Color(hex: 0x3A4C5E), "c": Paint.sky])
        static let leaf = Inks(sky: Paint.leaf, grass: Paint.leafDeep, ground: Paint.leafDeep)
    }

    var inks: Inks = .day
    var pitch: CGFloat = 8
    /// Rows from nothing to full-sized grass.
    var fade: Double = 26
    /// The cat's left edge as a share of the width, or nil for no cat.
    var cat: CGFloat?
    /// A breeze through the grass and a cat that isn't a statue. Off under Reduce Motion.
    var moves = false

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if moves, !reduceMotion {
            // A dozen frames a second suits dots, and costs under a tenth of one core on a laptop screen.
            TimelineView(.animation(minimumInterval: 1 / 12)) { timeline in
                picture(timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 86_400))
            }
        } else {
            picture(nil)
        }
    }

    private func picture(_ time: Double?) -> some View {
        Canvas(rendersAsynchronously: time == nil) { context, size in
            let columns = Int((size.width / pitch).rounded(.up)) + 1
            let rows = Int((size.height / pitch).rounded(.up))
            // Counted out from the middle, so the dots stay put as a window grows.
            let left = size.width / 2 - CGFloat(columns / 2) * pitch
            var grass = Path(), ground = Path()
            for up in 0..<rows {
                let grown = min(1, 1 - (Double(up) - 3) / fade)
                guard grown > 0 else { break }
                let share = 0.09 + 0.67 * grown * grown * (3 - 2 * grown)
                let y = size.height - (CGFloat(up) + 0.5) * pitch
                for column in 0..<columns {
                    var diameter = share
                    if let time, share > 0.14 {
                        diameter *= 1 + 0.5 * (Self.gust(Double(column), Double(up), time) - 0.5)
                        diameter = min(0.94, diameter)
                    }
                    let centre = CGPoint(x: left + CGFloat(column) * pitch, y: y)
                    if up < 3 { ground.addDot(centre, pitch * diameter) } else { grass.addDot(centre, pitch * diameter) }
                }
            }
            context.fill(grass, with: .color(inks.grass))
            context.fill(ground, with: .color(inks.ground))

            if let cat {
                let column = ((size.width * cat - left) / pitch).rounded()
                let origin = CGPoint(x: left + (column - 0.5) * pitch, y: size.height - CGFloat(DotArt.cat.rows.count + 2) * pitch)
                for (ink, path) in Dots.paths(Self.pose(time), pitch: pitch, origin: origin) {
                    context.fill(path, with: .color(inks.cat[ink] ?? Dots.paint(ink)))
                }
            }
        }
        .accessibilityHidden(true)
    }

    /// Slow waves of wind, from 0 to 1, crossing the grass from the left.
    private static func gust(_ x: Double, _ y: Double, _ time: Double) -> Double {
        let a = sin(x * 0.075 - time * 0.55 + sin(y * 0.11 + time * 0.13) * 1.3)
        let b = sin(x * 0.031 + y * 0.09 - time * 0.34)
        return 0.5 + 0.3 * a + 0.2 * b
    }

    /// The cat with its tail and eyelid where they are at `time`.
    private static func pose(_ time: Double?) -> [String] {
        let art = DotArt.cat
        guard let time, let tails = art.tail, let blinks = art.blink, tails.count > 1, blinks.count > 1 else { return art.rows }
        let mood = max(0, sin(time * 0.31))
        let tail = Int(((sin(time * 1.7) * mood + 1) / 2 * Double(tails.count - 1)).rounded())
        var rows = Dots.stamp(art.rows, tails[tail])
        let blink = time.truncatingRemainder(dividingBy: 5.3)
        if blink < 0.5 { rows = Dots.stamp(rows, blinks[blink < 0.1 || blink > 0.4 ? 0 : 1]) }
        return rows
    }
}
