import AppKit
import SwiftUI

/// The colours of each metal and enamel.
enum MedalStyle {
    /// Seven stops across a metal, dark to bright to dark, so it reads as polished.
    static func metal(_ metal: Award.Metal) -> [Color] {
        let hexes: [UInt] = switch metal {
        case .gold: [0x6B4A12, 0xB98524, 0xFFE6A1, 0xE3B04B, 0xFFF4D2, 0xB5801F, 0x6E4B12]
        case .silver: [0x4A5058, 0x9CA5AE, 0xF9FBFC, 0xC3CAD1, 0xFFFFFF, 0x8C949C, 0x4D535A]
        case .rose: [0x6B3324, 0xBF7B62, 0xFFE3D6, 0xE2A58D, 0xFFF2EC, 0xB36B53, 0x6E3627]
        case .bronze: [0x4A2610, 0xA35C2A, 0xF6C899, 0xC9803F, 0xFFE5C8, 0x94511F, 0x4E2911]
        case .platinum: [0x3E4757, 0x8E9BB0, 0xF2F6FC, 0xB9C4D6, 0xFFFFFF, 0x7D8AA1, 0x414B5C]
        case .graphite: [0x1B1E23, 0x4E555F, 0xC7CDD5, 0x79828D, 0xEEF1F4, 0x454B54, 0x1E2126]
        }
        return hexes.map { Color(hex: $0) }
    }

    /// Light, base and deep, for an enamel lit from the top left.
    static func enamel(_ enamel: Award.Enamel) -> [Color] {
        let hexes: [UInt] = switch enamel {
        case .green: [0x7DF2AE, 0x16A34A, 0x0A4D24]
        case .blue: [0x9CC6FF, 0x2563EB, 0x0F2766]
        case .amber: [0xFFDB8A, 0xF59E0B, 0x7A3F04]
        case .teal: [0x7FF5E3, 0x0D9488, 0x053F3A]
        case .violet: [0xD4C8FF, 0x7C3AED, 0x33137A]
        case .rose: [0xFFB3BF, 0xE11D48, 0x6E0C26]
        case .midnight: [0x7E90C2, 0x24335C, 0x0B1226]
        case .ember: [0xFFC48A, 0xEA580C, 0x6B2209]
        case .forest: [0x9AF0BC, 0x15803D, 0x052A14]
        case .ice: [0xE6F6FF, 0x38BDF8, 0x0B4565]
        case .ruby: [0xFF9AA8, 0xBE123C, 0x5A0618]
        case .wine: [0xE6A3B8, 0x9F1239, 0x4A0519]
        }
        return hexes.map { Color(hex: $0) }
    }

    /// A colour that stands for the award in text and progress bars: its enamel, or its metal.
    static func accent(_ award: Award, dark: Bool) -> Color {
        if let enamel = award.enamel {
            let colors = Self.enamel(enamel)
            return dark ? colors[0] : colors[1]
        }
        let colors = metal(award.metal)
        return dark ? colors[3] : colors[1]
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

/// An award's medal: polished metal rim and bevel, coloured enamel or satin metal face with
/// fine engraving, a raised emblem, lettering round a coin's edge, a gloss and, where it's
/// wanted, a slow sweep of light. Locked, it's a quiet silhouette. A count shows when it's
/// been earned more than once.
///
/// Drawn in a 200 × 222-point space (the medal, then room below for the count) and scaled
/// to fit, so it's crisp from 30 points to full screen.
struct PremiumMedal: View {
    let award: Award
    var earned = true
    var count = 0
    /// The slow sweep of light, for the showcase moments. Off under Reduce Motion.
    var shine = false
    /// Leave room below for the count, so medals line up whether or not they have one.
    var reservesCountSpace = true

    @Environment(\.colorScheme) private var scheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static let designSize = CGSize(width: 200, height: 222)

    var body: some View {
        Group {
            if shine, earned, !reduceMotion {
                TimelineView(.animation(minimumInterval: 1 / 30)) { timeline in
                    canvas(sheen: Self.sheenOffset(at: timeline.date))
                }
            } else {
                canvas(sheen: nil)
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

    private func canvas(sheen: CGFloat?) -> some View {
        let painter = MedalPainter(award: award, earned: earned, count: count, dark: scheme == .dark, sheen: sheen)
        let height: CGFloat = reservesCountSpace ? 222 : 200
        return Canvas { context, size in
            let scale = min(size.width / 200, size.height / height)
            context.translateBy(x: (size.width - 200 * scale) / 2, y: (size.height - height * scale) / 2)
            context.scaleBy(x: scale, y: scale)
            painter.draw(in: &context)
        }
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

/// Paints one medal into a context already scaled to the 200-point design space.
struct MedalPainter {
    let award: Award
    let earned: Bool
    let count: Int
    let dark: Bool
    /// How far the sweep of light has travelled, or nil when it's not passing.
    let sheen: CGFloat?

    private var metal: [Color] { MedalStyle.metal(award.metal) }
    private var lettered: Bool { award.shape == .coin && (award.arcTop != nil || award.arcBottom != nil) }

    func draw(in context: inout GraphicsContext) {
        let outer = MedalShapes.path(award.shape)
        let scales = MedalShapes.scales(award.shape, lettered: lettered)
        let bevel = MedalShapes.scaled(outer, by: scales.bevel)
        let face = MedalShapes.scaled(outer, by: scales.face)
        if earned {
            drawEarned(&context, outer: outer, bevel: bevel, face: face)
            if count > 1 { drawCount(&context) }
        } else {
            drawLocked(&context, outer: outer, bevel: bevel, face: face)
        }
    }

    // MARK: Earned

    private func drawEarned(_ context: inout GraphicsContext, outer: Path, bevel: Path, face: Path) {
        let metal = metal
        let box = outer.boundingRect
        let rim = Gradient(stops: zip(metal, [0, 0.17, 0.36, 0.5, 0.63, 0.82, 1]).map { .init(color: $0, location: $1) })
        let reversed = Gradient(stops: zip(metal, [0, 0.2, 0.42, 0.55, 0.7, 0.86, 1]).map { .init(color: $0, location: $1) })

        // The rim, casting the medal's shadow.
        context.drawLayer { layer in
            layer.addFilter(.shadow(color: .black.opacity(dark ? 0.55 : 0.28), radius: 7, x: 0, y: 7))
            layer.fill(outer, with: .linearGradient(rim, startPoint: box.origin, endPoint: CGPoint(x: box.maxX, y: box.maxY)))
        }
        context.stroke(outer, with: .linearGradient(
            Gradient(stops: [.init(color: .white.opacity(0.95), location: 0), .init(color: .white.opacity(0.1), location: 0.45),
                             .init(color: .black.opacity(0.45), location: 1)]),
            startPoint: CGPoint(x: box.midX, y: box.minY), endPoint: CGPoint(x: box.midX, y: box.maxY)), lineWidth: 2.2)

        // A coin's milled edge.
        if award.shape == .coin {
            context.stroke(Path(ellipseIn: CGRect(x: 12, y: 12, width: 176, height: 176)), with: .color(metal[6].opacity(0.38)),
                           style: StrokeStyle(lineWidth: 5, dash: [1.4, 2.6]))
        }

        // The bevel, lit the other way so the edge reads as cut.
        let bevelBox = bevel.boundingRect
        context.fill(bevel, with: .linearGradient(reversed, startPoint: CGPoint(x: bevelBox.maxX, y: bevelBox.maxY),
                                                  endPoint: bevelBox.origin))
        context.stroke(bevel, with: .color(.black.opacity(0.22)), lineWidth: 1.2)

        // The face: enamel, or satin metal.
        let faceBox = face.boundingRect
        let faceColors = award.enamel.map(MedalStyle.enamel) ?? [metal[4], metal[3], metal[5]]
        context.fill(face, with: .radialGradient(
            Gradient(stops: [.init(color: faceColors[0], location: 0), .init(color: faceColors[1], location: 0.55),
                             .init(color: faceColors[2], location: 1)]),
            center: CGPoint(x: faceBox.minX + 0.36 * faceBox.width, y: faceBox.minY + 0.3 * faceBox.height),
            startRadius: 0, endRadius: 0.85 * max(faceBox.width, faceBox.height)))

        // Engraving, the face's inner shadow and its gloss, all inside the face.
        var inside = context
        inside.clip(to: face)
        inside.stroke(engraving, with: .color(.white.opacity(award.enamel == nil ? 0.16 : 0.07)), lineWidth: 0.9)
        inside.stroke(face, with: .color(.black.opacity(0.38)), lineWidth: 7)
        inside.fill(Path(ellipseIn: CGRect(x: 22, y: 6, width: 156, height: 92)), with: .linearGradient(
            Gradient(stops: [.init(color: .white.opacity(0.55), location: 0), .init(color: .white.opacity(0.06), location: 0.6),
                             .init(color: .white.opacity(0), location: 1)]),
            startPoint: CGPoint(x: 100, y: 6), endPoint: CGPoint(x: 100, y: 98)))

        if lettered { drawLettering(&context) }
        drawEmblem(&context, locked: false)

        if let sheen {
            var light = context
            light.clip(to: outer)
            light.translateBy(x: 100, y: 100)
            light.rotate(by: .degrees(22))
            light.translateBy(x: -100, y: -100)
            light.fill(Path(CGRect(x: -70 + sheen, y: -30, width: 46, height: 290)), with: .linearGradient(
                Gradient(colors: [.white.opacity(0), .white.opacity(0.55), .white.opacity(0)]),
                startPoint: CGPoint(x: -70 + sheen, y: 0), endPoint: CGPoint(x: -24 + sheen, y: 0)))
        }
    }

    /// Fine concentric rings, or rays from the centre on a sunburst.
    private var engraving: Path {
        var path = Path()
        if award.shape == .burst {
            for index in 0..<48 {
                let angle = 2 * .pi * Double(index) / 48
                path.move(to: CGPoint(x: 100, y: 100))
                path.addLine(to: CGPoint(x: 100 + 110 * cos(angle), y: 100 + 110 * sin(angle)))
            }
        } else {
            for radius in stride(from: 10.0, through: 90, by: 5) {
                path.addEllipse(in: CGRect(x: 100 - radius, y: 100 - radius, width: 2 * radius, height: 2 * radius))
            }
        }
        return path
    }

    // MARK: Emblem

    private func drawEmblem(_ context: inout GraphicsContext, locked: Bool) {
        let lockLine = lockColors.line
        switch award.emblem {
        case .rings:
            let rings: [(CGFloat, Color)] = [(37, Color(hex: 0x22C55E)), (25, Color(hex: 0x3B82F6)), (13, Color(hex: 0xF59E0B))]
            if locked {
                for (radius, _) in rings {
                    context.stroke(circle(radius), with: .color(lockLine), lineWidth: 4.5)
                }
                return
            }
            for (radius, _) in rings {
                context.stroke(circle(radius, dy: 2.2), with: .color(.black.opacity(0.38)), lineWidth: 7.5)
            }
            for (radius, color) in rings {
                context.stroke(circle(radius), with: .color(color), lineWidth: 7)
                context.stroke(circle(radius, dy: -1.6), with: .color(.white.opacity(0.28)), lineWidth: 1)
            }
            context.fill(circle(4.6), with: .color(.white))
        case .text(let string):
            let size = textSize(string)
            let make = { (color: Color) in
                Text(string).font(.system(size: size, weight: .heavy, design: .rounded))
                    .tracking(string.count >= 3 ? -2 : -1).foregroundColor(color)
            }
            raised(&context, locked: locked, lockLine: lockLine, make: make)
        case .symbol(let name):
            let make = { (color: Color) in
                Text(Image(systemName: name)).font(.system(size: 60, weight: .bold)).foregroundColor(color)
            }
            raised(&context, locked: locked, lockLine: lockLine, make: make)
        }
    }

    /// Draws an emblem as if struck: a shadow below, a highlight above, then the metal.
    private func raised(_ context: inout GraphicsContext, locked: Bool, lockLine: Color, make: (Color) -> Text) {
        let centre = CGPoint(x: 100, y: lettered ? 101 : 100)
        if locked {
            context.draw(make(lockLine), at: centre, anchor: .center)
            return
        }
        context.draw(make(.black.opacity(0.45)), at: CGPoint(x: centre.x, y: centre.y + 2.6), anchor: .center)
        context.draw(make(.white.opacity(0.55)), at: CGPoint(x: centre.x, y: centre.y - 1.2), anchor: .center)
        let metal = metal
        let shape = make(.white)
        context.drawLayer { layer in
            layer.clipToLayer { mask in mask.draw(shape, at: centre, anchor: .center) }
            layer.fill(Path(CGRect(x: 20, y: 40, width: 160, height: 120)), with: .linearGradient(
                Gradient(stops: [.init(color: metal[4], location: 0), .init(color: metal[2], location: 0.45),
                                 .init(color: metal[3], location: 0.55), .init(color: metal[1], location: 1)]),
                startPoint: CGPoint(x: 100, y: 62), endPoint: CGPoint(x: 100, y: 138)))
        }
    }

    private func textSize(_ string: String) -> CGFloat {
        switch string.count {
        case ...1: 74
        case 2: 64
        case 3: string.allSatisfy(\.isNumber) ? 52 : 42
        default: 38
        }
    }

    private func circle(_ radius: CGFloat, dy: CGFloat = 0) -> Path {
        Path(ellipseIn: CGRect(x: 100 - radius, y: 100 - radius + dy, width: 2 * radius, height: 2 * radius))
    }

    // MARK: Lettering

    /// Letters round a coin: along the top, reading outwards, and along the bottom, upright.
    private func drawLettering(_ context: inout GraphicsContext) {
        let ink = award.enamel == nil ? metal[6].opacity(0.85) : Color.white.opacity(0.85)
        if let top = award.arcTop { drawArc(top, radius: 55, top: true, ink: ink, context: &context) }
        if let bottom = award.arcBottom { drawArc(bottom, radius: 61, top: false, ink: ink, context: &context) }
    }

    private func drawArc(_ string: String, radius: CGFloat, top: Bool, ink: Color, context: inout GraphicsContext) {
        let font = NSFont.systemFont(ofSize: 10.5, weight: .bold)
        let spacing: CGFloat = 3.2
        let glyphs = string.map(String.init)
        let widths = glyphs.map { (NSAttributedString(string: $0, attributes: [.font: font]).size().width) }
        let total = widths.reduce(0, +) + spacing * CGFloat(max(0, glyphs.count - 1))
        var cursor = -total / 2
        for (glyph, width) in zip(glyphs, widths) {
            let along = cursor + width / 2
            let angle = along / radius
            var g = context
            g.translateBy(x: 100, y: 100)
            if top {
                g.rotate(by: .radians(Double(angle)))
                g.draw(Text(glyph).font(.system(size: 10.5, weight: .bold)).foregroundColor(ink),
                       at: CGPoint(x: 0, y: -radius), anchor: .bottom)
            } else {
                g.rotate(by: .radians(Double(-angle)))
                g.draw(Text(glyph).font(.system(size: 10.5, weight: .bold)).foregroundColor(ink),
                       at: CGPoint(x: 0, y: radius), anchor: .bottom)
            }
            cursor += width + spacing
        }
    }

    // MARK: Count

    /// "×7" on a dark capsule framed in the medal's metal, overlapping its bottom edge.
    private func drawCount(_ context: inout GraphicsContext) {
        let text = "×\(count)"
        let width = 26 + CGFloat(text.count) * 9.5
        let rect = CGRect(x: 100 - width / 2, y: 186, width: width, height: 30)
        let capsule = Path(roundedRect: rect, cornerRadius: 15)
        context.fill(capsule, with: .color(Color(hex: 0x0F1115).opacity(0.92)))
        let metal = metal
        context.stroke(capsule, with: .linearGradient(
            Gradient(stops: zip(metal, [0, 0.17, 0.36, 0.5, 0.63, 0.82, 1]).map { .init(color: $0, location: $1) }),
            startPoint: rect.origin, endPoint: CGPoint(x: rect.maxX, y: rect.maxY)), lineWidth: 2)
        context.draw(Text(text).font(.system(size: 16, weight: .bold, design: .rounded)).foregroundColor(.white),
                     at: CGPoint(x: 100, y: rect.midY), anchor: .center)
    }

    // MARK: Locked

    private var lockColors: (top: Color, bottom: Color, line: Color) {
        dark ? (Color(hex: 0x2C3038), Color(hex: 0x1A1D22), Color(hex: 0x454B55))
             : (Color(hex: 0xE7E5E4), Color(hex: 0xD6D3D1), Color(hex: 0xB7B2AE))
    }

    private func drawLocked(_ context: inout GraphicsContext, outer: Path, bevel: Path, face: Path) {
        let colors = lockColors
        let box = outer.boundingRect
        context.fill(outer, with: .linearGradient(Gradient(colors: [colors.top, colors.bottom]),
                                                  startPoint: box.origin, endPoint: CGPoint(x: box.maxX, y: box.maxY)))
        context.stroke(bevel, with: .color(colors.line), lineWidth: 1.6)
        context.stroke(face, with: .color(colors.line.opacity(0.6)), lineWidth: 1.2)
        drawEmblem(&context, locked: true)
    }
}
