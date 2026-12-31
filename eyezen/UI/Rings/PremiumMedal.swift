import AppKit
import SwiftUI

/// The inks of each metal and enamel: in shade, as it is, and where the light catches it.
enum MedalStyle {
    static func metal(_ metal: Award.Metal) -> [Color] {
        let hexes: [UInt] = switch metal {
        case .gold: [0xB9860C, 0xEFBE2F, 0xFFE88F]
        case .silver: [0x74818C, 0xB3BFCA, 0xE9EFF4]
        case .rose: [0xB4674F, 0xE79F88, 0xFBD3C5]
        case .bronze: [0x8A511B, 0xCE8745, 0xF3C390]
        case .platinum: [0x66789A, 0xA3B4D2, 0xE3EBF9]
        case .graphite: [0x3B434C, 0x77828D, 0xCDD5DB]
        }
        return hexes.map { Color(hex: $0) }
    }

    static func enamel(_ enamel: Award.Enamel) -> [Color] {
        let hexes: [UInt] = switch enamel {
        case .green: [0x108043, 0x25B35F, 0x8FE8B2]
        case .blue: [0x3257AD, 0x5B8DF0, 0xBBD4FF]
        case .amber: [0xD08F00, 0xFFC93F, 0xFFF0AD]
        case .teal: [0x13776D, 0x2FBBAB, 0xADF0E6]
        case .violet: [0x6344B8, 0x9C7EF1, 0xDCD0FF]
        case .rose: [0xB23B67, 0xF1779E, 0xFFC9D6]
        case .midnight: [0x17211C, 0x32427A, 0x93A5D8]
        case .ember: [0xB35013, 0xF28643, 0xFFCDA8]
        case .forest: [0x0C4728, 0x17834B, 0x8FE8B2]
        case .ice: [0x4489BA, 0x91CEF6, 0xEDF7FF]
        case .ruby: [0x902236, 0xDB4F62, 0xFFB6BE]
        case .wine: [0x641A34, 0xA84061, 0xEBBBCA]
        }
        return hexes.map { Color(hex: $0) }
    }

    /// A colour that stands for the award in text and progress bars: its enamel, or its metal.
    static func accent(_ award: Award, dark: Bool) -> Color {
        let colors = award.enamel.map(enamel) ?? metal(award.metal)
        return dark ? colors[2] : colors[0]
    }
}

/// The outlines of the medals, in a 200-point square centred on (100, 100). Pure, so they're unit-tested.
enum MedalShapes {
    static func path(_ shape: Award.Shape) -> Path {
        switch shape {
        case .coin: Path(ellipseIn: CGRect(x: 8, y: 8, width: 184, height: 184))
        case .hexagon: rounded(polygon(6, radius: 96, rotation: -90), radius: 16)
        case .octagon: rounded(polygon(8, radius: 94, rotation: -67.5), radius: 12)
        case .burst: rounded(star(14, outer: 96, inner: 84), radius: 4)
        case .rosette: scallop(20, radius: 86, bump: 15)
        case .shield: shield
        }
    }

    /// How much smaller the bevel and the face are than the outline.
    static func scales(_ shape: Award.Shape, lettered: Bool) -> (bevel: CGFloat, face: CGFloat) {
        switch shape {
        case .coin: (0.87, lettered ? 0.79 : 0.78)
        case .shield: (0.88, 0.77)
        case .burst: (0.87, 0.76)
        default: (0.87, 0.77)
        }
    }

    static func scaled(_ path: Path, by scale: CGFloat) -> Path {
        path.applying(CGAffineTransform(translationX: 100, y: 100).scaledBy(x: scale, y: scale).translatedBy(x: -100, y: -100))
    }

    static func polygon(_ count: Int, radius: Double, rotation: Double) -> [CGPoint] {
        (0..<count).map { index in
            let angle = (rotation + 360 * Double(index) / Double(count)) * .pi / 180
            return CGPoint(x: 100 + radius * cos(angle), y: 100 + radius * sin(angle))
        }
    }

    static func star(_ points: Int, outer: Double, inner: Double) -> [CGPoint] {
        (0..<(points * 2)).map { index in
            let radius = index.isMultiple(of: 2) ? outer : inner
            let angle = (-90 + 180 * Double(index) / Double(points)) * .pi / 180
            return CGPoint(x: 100 + radius * cos(angle), y: 100 + radius * sin(angle))
        }
    }

    /// A polygon with each corner rounded by a quadratic curve.
    static func rounded(_ points: [CGPoint], radius: Double) -> Path {
        var path = Path()
        for index in points.indices {
            let previous = points[(index + points.count - 1) % points.count]
            let corner = points[index]
            let next = points[(index + 1) % points.count]
            let toPrevious = CGVector(dx: previous.x - corner.x, dy: previous.y - corner.y)
            let toNext = CGVector(dx: next.x - corner.x, dy: next.y - corner.y)
            let l1 = hypot(toPrevious.dx, toPrevious.dy), l2 = hypot(toNext.dx, toNext.dy)
            let r = min(radius, l1 / 2, l2 / 2)
            let a = CGPoint(x: corner.x + toPrevious.dx / l1 * r, y: corner.y + toPrevious.dy / l1 * r)
            let b = CGPoint(x: corner.x + toNext.dx / l2 * r, y: corner.y + toNext.dy / l2 * r)
            if index == 0 { path.move(to: a) } else { path.addLine(to: a) }
            path.addQuadCurve(to: b, control: corner)
        }
        path.closeSubpath()
        return path
    }

    /// A circle of outward bumps, each an arc between neighbouring points.
    static func scallop(_ count: Int, radius: Double, bump: Double) -> Path {
        let points = polygon(count, radius: radius, rotation: -90)
        var path = Path()
        path.move(to: points[0])
        for index in 0..<count {
            let start = points[index], end = points[(index + 1) % count]
            let mid = CGPoint(x: (start.x + end.x) / 2, y: (start.y + end.y) / 2)
            let half = hypot(end.x - start.x, end.y - start.y) / 2
            let inset = sqrt(max(0, bump * bump - half * half))
            let outward = CGVector(dx: mid.x - 100, dy: mid.y - 100)
            let length = hypot(outward.dx, outward.dy)
            let centre = CGPoint(x: mid.x - outward.dx / length * inset, y: mid.y - outward.dy / length * inset)
            let a0 = atan2(start.y - centre.y, start.x - centre.x)
            var delta = atan2(end.y - centre.y, end.x - centre.x) - a0
            // The short way round: with the arc's centre inside the chord, that's the outward bulge.
            while delta <= -.pi { delta += 2 * .pi }
            while delta > .pi { delta -= 2 * .pi }
            let steps = 14
            for step in 1...steps {
                let angle = a0 + delta * Double(step) / Double(steps)
                path.addLine(to: CGPoint(x: centre.x + bump * cos(angle), y: centre.y + bump * sin(angle)))
            }
        }
        path.closeSubpath()
        return path
    }

    static let shield: Path = {
        var path = Path()
        path.move(to: CGPoint(x: 100, y: 6))
        path.addCurve(to: CGPoint(x: 178, y: 22), control1: CGPoint(x: 122, y: 18), control2: CGPoint(x: 150, y: 22))
        path.addCurve(to: CGPoint(x: 186, y: 60), control1: CGPoint(x: 184, y: 30), control2: CGPoint(x: 186, y: 44))
        path.addCurve(to: CGPoint(x: 100, y: 196), control1: CGPoint(x: 186, y: 118), control2: CGPoint(x: 154, y: 162))
        path.addCurve(to: CGPoint(x: 14, y: 60), control1: CGPoint(x: 46, y: 162), control2: CGPoint(x: 14, y: 118))
        path.addCurve(to: CGPoint(x: 22, y: 22), control1: CGPoint(x: 14, y: 44), control2: CGPoint(x: 16, y: 30))
        path.addCurve(to: CGPoint(x: 100, y: 6), control1: CGPoint(x: 50, y: 22), control2: CGPoint(x: 78, y: 18))
        path.closeSubpath()
        return path
    }()
}

/// An award's medal in dots: a rim in its metal, a face in its enamel, the emblem picked out in
/// cream or ink, shaded with checkerboards like everything else that's drawn this way. Locked,
/// it's the same medal in unlit dots. A count shows when it's been earned more than once.
///
/// Laid out in a 200 × 222-point space (the medal, then room below for the count) and scaled to
/// fit, with more dots the larger it's drawn.
struct PremiumMedal: View {
    let award: Award
    var earned = true
    var count = 0
    /// The slow sweep of light, for the showcase moments. Off under Reduce Motion.
    var shine = false
    /// Leave room below for the count, so medals line up whether or not they have one.
    var reservesCountSpace = true

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static let designSize = CGSize(width: 200, height: 222)

    var body: some View {
        GeometryReader { geometry in
            let grid = MedalGrid.make(award, columns: MedalGrid.columns(for: geometry.size.width))
            if shine, earned, !reduceMotion {
                TimelineView(.animation(minimumInterval: 1 / 20)) { timeline in
                    canvas(grid, sheen: Self.sheenOffset(at: timeline.date))
                }
            } else {
                canvas(grid, sheen: nil)
            }
        }
        .aspectRatio(reservesCountSpace ? 200 / 222 : 1, contentMode: .fit)
        .accessibilityElement()
        .accessibilityLabel(accessibilityText)
    }

    private var accessibilityText: String {
        guard earned else { return "\(award.title), not earned yet" }
        return count > 1 ? "\(award.title), earned \(count) times" : award.title
    }

    private func canvas(_ grid: MedalGrid, sheen: CGFloat?) -> some View {
        let height: CGFloat = reservesCountSpace ? 222 : 200
        return Canvas { context, size in
            let scale = min(size.width / 200, size.height / height)
            context.translateBy(x: (size.width - 200 * scale) / 2, y: (size.height - height * scale) / 2)
            context.scaleBy(x: scale, y: scale)
            grid.draw(in: context, earned: earned, sheen: sheen)
            if earned, count > 1 { drawCount(context) }
        }
    }

    /// "×7" on a dark tag that overlaps the medal's bottom edge.
    private func drawCount(_ context: GraphicsContext) {
        let text = "×\(count)"
        let width = 24 + CGFloat(text.count) * 9
        let tag = CGRect(x: 100 - width / 2, y: 188, width: width, height: 29)
        context.fill(Path(roundedRect: tag.insetBy(dx: -4, dy: -4), cornerRadius: 11), with: .color(Theme.ground))
        context.fill(Path(roundedRect: tag, cornerRadius: 7), with: .color(Theme.text))
        context.draw(Text(text).font(.system(size: 16, weight: .semibold)).monospacedDigit().foregroundStyle(Theme.ground),
                     at: CGPoint(x: 100, y: tag.midY), anchor: .center)
    }

    /// Where the light is: still for most of a 6.5-second cycle, then sweeping across.
    static func sheenOffset(at date: Date) -> CGFloat? {
        let cycle = 6.5
        let t = date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: cycle) / cycle
        guard t > 0.62 else { return nil }
        let progress = (t - 0.62) / 0.38
        return CGFloat(progress * 330)
    }
}

/// A medal worked out dot by dot, in the 200-point design space. Each is made once per size.
struct MedalGrid {
    enum Part { case rim, bevel, face, emblem }

    private struct Dot {
        let centre: CGPoint
        let part: Part
        let color: Color
    }

    private let dots: [Dot]
    private let pitch: CGFloat

    private static var cache: [String: MedalGrid] = [:]

    /// Enough dots to read the emblem, and no more than suits the size.
    static func columns(for width: CGFloat) -> Int {
        width < 56 ? 24 : width < 180 ? 42 : width < 260 ? 52 : 60
    }

    static func make(_ award: Award, columns: Int) -> MedalGrid {
        let key = "\(award.id)-\(columns)"
        if let cached = cache[key] { return cached }
        let grid = MedalGrid(award, columns: columns)
        cache[key] = grid
        return grid
    }

    private init(_ award: Award, columns: Int) {
        let pitch = 200 / CGFloat(columns)
        self.pitch = pitch
        let outer = MedalShapes.path(award.shape)
        let bevel = MedalShapes.scaled(outer, by: 0.84), face = MedalShapes.scaled(outer, by: 0.755)
        let metal = MedalStyle.metal(award.metal)
        let enamel = award.enamel.map(MedalStyle.enamel) ?? metal
        let mask = EmblemMask.make(award.emblem)
        // On bare metal the emblem is struck dark; on enamel it's inlaid light.
        let inlay = award.enamel == nil ? Paint.ink : Paint.cream

        var dots: [Dot] = []
        for y in 0..<columns {
            for x in 0..<columns {
                let centre = CGPoint(x: (CGFloat(x) + 0.5) * pitch, y: (CGFloat(y) + 0.5) * pitch)
                guard outer.contains(centre) else { continue }
                // Lit from the top left, from 0 in shade to 1 in full light.
                let light = 0.5 - (Double(centre.x) * 0.55 + Double(centre.y) * 0.83 - 138) / 200
                func shaded(_ inks: [Color], _ low: Double, _ high: Double) -> Color {
                    // Half light and half shade alternate, dot by dot.
                    let nudge = (x + y).isMultiple(of: 2) ? 0.075 : -0.075
                    return light + nudge > high ? inks[2] : light + nudge < low ? inks[0] : inks[1]
                }
                if case .rings = award.emblem, face.contains(centre), let ring = Self.ring(centre) {
                    dots.append(Dot(centre: centre, part: .emblem, color: ring))
                } else if face.contains(centre), mask?.covers(centre, pitch) == true {
                    dots.append(Dot(centre: centre, part: .emblem, color: inlay))
                } else if face.contains(centre) {
                    dots.append(Dot(centre: centre, part: .face, color: shaded(enamel, 0.26, 0.76)))
                } else if bevel.contains(centre) {
                    dots.append(Dot(centre: centre, part: .bevel, color: metal[0]))
                } else {
                    dots.append(Dot(centre: centre, part: .rim, color: shaded(metal, 0.42, 2)))
                }
            }
        }
        self.dots = dots
    }

    /// The day's three rings, as an emblem.
    private static func ring(_ point: CGPoint) -> Color? {
        let away = hypot(point.x - 100, point.y - 100)
        if abs(away - 52) < 5 { return Paint.leaf }
        if abs(away - 35) < 5 { return Paint.sky }
        if abs(away - 18.5) < 5 { return Paint.sun }
        return away < 7 ? Paint.cream : nil
    }

    func draw(in context: GraphicsContext, earned: Bool, sheen: CGFloat?) {
        var paths: [Color: Path] = [:]
        let unlit = Theme.unlit
        for dot in dots {
            if earned {
                var color = dot.color
                if let sheen {
                    // A slanting band of light, on its way across.
                    let along = dot.centre.x * 0.93 + dot.centre.y * 0.37 + 70
                    if abs(along - sheen) < 15 { color = Paint.cream }
                }
                paths[color, default: Path()].addDot(dot.centre, pitch * (dot.part == .bevel ? 0.6 : 0.93))
            } else {
                paths[unlit, default: Path()].addDot(dot.centre, pitch * (dot.part == .emblem ? 0.8 : dot.part == .rim ? 0.52 : 0.26))
            }
        }
        for (color, path) in paths { context.fill(path, with: .color(color)) }
    }

    #if DEBUG
    /// The medal as rows of letters, one a dot, with what each letter's colour is. Small letters
    /// are the bevel's smaller dots. For the website (lib/dots/medals-shown.json has the chosen ones).
    func rows(columns: Int) -> (rows: [String], colors: [String: String]) {
        var letters: [String: Character] = [:]
        var grid = Array(repeating: Array(repeating: Character("."), count: columns), count: columns)
        for dot in dots {
            let c = NSColor(dot.color).usingColorSpace(.sRGB)!
            let hex = String(format: "#%02x%02x%02x", Int((c.redComponent * 255).rounded()), Int((c.greenComponent * 255).rounded()), Int((c.blueComponent * 255).rounded()))
            let key = dot.part == .bevel ? "small \(hex)" : hex
            if letters[key] == nil {
                let used = letters.keys.count { $0.hasPrefix("small") == (dot.part == .bevel) }
                letters[key] = Character(UnicodeScalar(UInt8((dot.part == .bevel ? 97 : 65) + used)))
            }
            grid[Int(dot.centre.y / pitch)][Int(dot.centre.x / pitch)] = letters[key]!
        }
        return (grid.map { String($0) }, Dictionary(uniqueKeysWithValues: letters.map { (String($1), $0.replacingOccurrences(of: "small ", with: "")) }))
    }
    #endif
}

/// An emblem's shape, sampled from its text or symbol.
private struct EmblemMask {
    private static let side = 200
    private let alpha: [UInt8]

    static func make(_ emblem: Award.Emblem) -> EmblemMask? {
        let content: Text
        switch emblem {
        case .rings: return nil
        case .text(let string):
            let size: CGFloat = string.count <= 1 ? 104 : string.count == 2 ? 88 : string.count == 3 ? 56 : 46
            content = Text(string).font(.system(size: size, weight: .bold, design: .rounded)).tracking(string.count >= 3 ? -1 : 0)
        case .symbol(let name):
            content = Text(Image(systemName: name)).font(.system(size: 78, weight: .bold))
        }
        let renderer = ImageRenderer(content: content.foregroundStyle(.black).frame(width: CGFloat(side), height: CGFloat(side)))
        renderer.scale = 1
        var pixels = [UInt8](repeating: 0, count: side * side * 4)
        guard let image = renderer.cgImage,
              let context = CGContext(data: &pixels, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
                                      space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        context.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
        return EmblemMask(alpha: stride(from: 3, to: pixels.count, by: 4).map { pixels[$0] })
    }

    /// Whether the emblem fills enough of the cell around a point to light its dot.
    func covers(_ centre: CGPoint, _ pitch: CGFloat) -> Bool {
        var total = 0, count = 0
        let reach = max(1, Int(pitch * 0.42))
        for y in stride(from: Int(centre.y) - reach, through: Int(centre.y) + reach, by: 1) {
            for x in stride(from: Int(centre.x) - reach, through: Int(centre.x) + reach, by: 1)
            where x >= 0 && y >= 0 && x < Self.side && y < Self.side {
                total += Int(alpha[y * Self.side + x])
                count += 1
            }
        }
        return count > 0 && total / count > 108
    }
}
