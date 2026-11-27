import SwiftUI

/// The rings' colours: the arcs, and text in each ring's colour that stays readable on
/// light and dark backgrounds.
enum RingPalette {
    static let focus = Color(hex: 0x22C55E)
    static let rest = Color(hex: 0x3B82F6)
    static let eyes = Color(hex: 0xF59E0B)

    static func focusText(_ scheme: ColorScheme) -> Color { scheme == .dark ? Color(hex: 0x4ADE80) : Color(hex: 0x15803D) }
    static func restText(_ scheme: ColorScheme) -> Color { scheme == .dark ? Color(hex: 0x60A5FA) : Color(hex: 0x1D4ED8) }
    static func eyesText(_ scheme: ColorScheme) -> Color { scheme == .dark ? Color(hex: 0xFBBF24) : Color(hex: 0xB45309) }
}

/// The day's three rings around a pupil: Focus outside, Rest in the middle, Eyes inside.
/// The pupil lights up once all three close. Draws at any size, from the notch to the dashboard.
struct RingsView: View {
    var rings: DayRings
    var lineWidth: CGFloat
    var trackOpacity: Double = 0.16
    var showsPupil: Bool = true

    @Environment(\.colorScheme) private var scheme

    var body: some View {
        GeometryReader { geometry in
            let size = min(geometry.size.width, geometry.size.height)
            let spacing = lineWidth * 1.2
            let margin = max(0.5, size * 0.025)
            let outer = size / 2 - lineWidth / 2 - margin
            ZStack {
                ring(radius: outer, progress: rings.focus, color: RingPalette.focus)
                ring(radius: outer - spacing, progress: rings.rest, color: RingPalette.rest)
                ring(radius: outer - 2 * spacing, progress: rings.eyes, color: RingPalette.eyes)
                if showsPupil {
                    pupil(radius: max(0.8, (outer - 2 * spacing - lineWidth / 2) * 0.56))
                }
            }
            .frame(width: geometry.size.width, height: geometry.size.height)
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Focus \(Self.percent(rings.focus)), rest \(Self.percent(rings.rest)), eyes \(Self.percent(rings.eyes))")
    }

    private func ring(radius: CGFloat, progress: Double, color: Color) -> some View {
        ZStack {
            Circle().stroke(color.opacity(trackOpacity), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0, min(1, progress)))
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .opacity(progress > 0 ? 1 : 0)
                .animation(.smooth(duration: 0.6), value: progress)
        }
        .frame(width: max(0, radius * 2), height: max(0, radius * 2))
    }

    /// Dark with a glint on light backgrounds; white with a soft glow on dark ones.
    private func pupil(radius: CGFloat) -> some View {
        let closed = rings.allClosed
        let dark = scheme == .dark
        return ZStack {
            Circle()
                .fill(closed ? (dark ? Color.white : Color(hex: 0x1C1917)) : (dark ? Color.white.opacity(0.14) : Color(hex: 0xE7E5E4)))
                .shadow(color: closed && dark ? .white.opacity(0.7) : .clear, radius: radius * 0.6)
            if closed && !dark {
                Circle()
                    .fill(.white)
                    .frame(width: radius * 0.46, height: radius * 0.46)
                    .offset(x: radius * 0.35, y: -radius * 0.35)
            }
        }
        .frame(width: radius * 2, height: radius * 2)
        .animation(.smooth(duration: 0.4), value: closed)
    }

    static func percent(_ value: Double) -> String { "\(Int((min(1, value) * 100).rounded()))%" }
}

// MARK: - Medals

/// An award's medal: its shape in the award's colours (grey until earned), an inner rim, and
/// its icon or label. Drawn in a 100-point square scaled to fit, so it's crisp at any size.
struct MedalView: View {
    let award: Award
    var earned: Bool = true

    var body: some View {
        Canvas { context, size in
            let scale = min(size.width, size.height) / 100
            context.translateBy(x: (size.width - 100 * scale) / 2, y: (size.height - 100 * scale) / 2)
            context.scaleBy(x: scale, y: scale)
            let colors = earned ? Self.colors(award.palette) : Self.grey
            let (outer, inner) = Self.shape(award.shape)
            context.fill(outer, with: .color(colors.fill))
            context.stroke(outer, with: .color(colors.stroke), style: StrokeStyle(lineWidth: 3.5, lineJoin: .round))
            context.stroke(inner, with: .color(colors.soft), style: StrokeStyle(lineWidth: 1.6, lineJoin: .round))
            context.stroke(Self.icon(award.icon), with: .color(colors.ink),
                           style: StrokeStyle(lineWidth: 3.2, lineCap: .round, lineJoin: .round))
            if !award.label.isEmpty {
                let big = award.icon == .none
                let text = Text(award.label)
                    .font(.system(size: big ? 22 : (award.label.count > 2 ? 10 : 11), weight: .bold))
                    .foregroundColor(colors.ink)
                context.draw(text, at: CGPoint(x: 50, y: big ? 50 : 36))
            }
        }
        .aspectRatio(1, contentMode: .fit)
        .accessibilityHidden(true)
    }

    struct Colors { let fill, stroke, soft, ink: Color }

    static func colors(_ palette: Award.Palette) -> Colors {
        switch palette {
        case .green: Colors(fill: Color(hex: 0xF0FDF4), stroke: Color(hex: 0x22C55E), soft: Color(hex: 0x86EFAC), ink: Color(hex: 0x15803D))
        case .blue: Colors(fill: Color(hex: 0xEFF6FF), stroke: Color(hex: 0x3B82F6), soft: Color(hex: 0x93C5FD), ink: Color(hex: 0x1D4ED8))
        case .amber: Colors(fill: Color(hex: 0xFFFBEB), stroke: Color(hex: 0xF59E0B), soft: Color(hex: 0xFCD34D), ink: Color(hex: 0xB45309))
        case .violet: Colors(fill: Color(hex: 0xF5F3FF), stroke: Color(hex: 0x8B5CF6), soft: Color(hex: 0xC4B5FD), ink: Color(hex: 0x6D28D9))
        case .ink: Colors(fill: Color(hex: 0xFAFAF9), stroke: Color(hex: 0x44403C), soft: Color(hex: 0xA8A29E), ink: Color(hex: 0x1C1917))
        }
    }

    static let grey = Colors(fill: Color(hex: 0xF5F5F4), stroke: Color(hex: 0xA8A29E), soft: Color(hex: 0xD6D3D1), ink: Color(hex: 0x78716C))

    // MARK: Shapes, in a 100-point square

    private static func polygon(_ count: Int, radius: Double, rotation: Double) -> Path {
        var path = Path()
        for i in 0..<count {
            let angle = (rotation + 360 * Double(i) / Double(count)) * .pi / 180
            let point = CGPoint(x: 50 + radius * cos(angle), y: 50 + radius * sin(angle))
            i == 0 ? path.move(to: point) : path.addLine(to: point)
        }
        path.closeSubpath()
        return path
    }

    private static func burst(_ points: Int, outer: Double, inner: Double) -> Path {
        var path = Path()
        for i in 0..<(points * 2) {
            let radius = i.isMultiple(of: 2) ? outer : inner
            let angle = (-90 + 180 * Double(i) / Double(points)) * .pi / 180
            let point = CGPoint(x: 50 + radius * cos(angle), y: 50 + radius * sin(angle))
            i == 0 ? path.move(to: point) : path.addLine(to: point)
        }
        path.closeSubpath()
        return path
    }

    private static func lines(_ points: [(Double, Double)], closed: Bool = true) -> Path {
        var path = Path()
        for (i, p) in points.enumerated() {
            i == 0 ? path.move(to: CGPoint(x: p.0, y: p.1)) : path.addLine(to: CGPoint(x: p.0, y: p.1))
        }
        if closed { path.closeSubpath() }
        return path
    }

    static func shape(_ shape: Award.Shape) -> (Path, Path) {
        switch shape {
        case .circle: (polygon(64, radius: 44, rotation: -90), polygon(64, radius: 36, rotation: -90))
        case .hexagon: (polygon(6, radius: 46, rotation: -90), polygon(6, radius: 37, rotation: -90))
        case .octagon: (polygon(8, radius: 45, rotation: -67.5), polygon(8, radius: 37, rotation: -67.5))
        case .square: (polygon(4, radius: 56, rotation: -45), polygon(4, radius: 46, rotation: -45))
        case .burst: (burst(12, outer: 46, inner: 40), polygon(48, radius: 33, rotation: -90))
        case .shield:
            (lines([(50, 5), (88, 16), (88, 50), (50, 95), (12, 50), (12, 16)]),
             lines([(50, 15), (79, 23), (79, 49), (50, 84), (21, 49), (21, 23)]))
        }
    }

    // MARK: Icons, in the same square

    private static func circle(_ x: Double, _ y: Double, _ r: Double) -> Path {
        Path(ellipseIn: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
    }

    private static var eye: Path {
        var path = Path()
        path.move(to: CGPoint(x: 30, y: 54))
        path.addCurve(to: CGPoint(x: 50, y: 42), control1: CGPoint(x: 36, y: 46), control2: CGPoint(x: 43, y: 42))
        path.addCurve(to: CGPoint(x: 70, y: 54), control1: CGPoint(x: 57, y: 42), control2: CGPoint(x: 64, y: 46))
        path.addCurve(to: CGPoint(x: 50, y: 66), control1: CGPoint(x: 64, y: 62), control2: CGPoint(x: 57, y: 66))
        path.addCurve(to: CGPoint(x: 30, y: 54), control1: CGPoint(x: 43, y: 66), control2: CGPoint(x: 36, y: 62))
        path.closeSubpath()
        path.addPath(circle(50, 54, 4.5))
        return path
    }

    static func icon(_ icon: Award.Icon) -> Path {
        switch icon {
        case .eye:
            return eye
        case .rings:
            var path = circle(50, 50, 18)
            path.addPath(circle(50, 50, 10.5))
            path.addPath(circle(50, 50, 3))
            return path
        case .target:
            var path = circle(50, 51, 8)
            path.addPath(lines([(50, 36), (50, 42)], closed: false))
            path.addPath(lines([(50, 60), (50, 66)], closed: false))
            path.addPath(lines([(36, 51), (42, 51)], closed: false))
            path.addPath(lines([(58, 51), (64, 51)], closed: false))
            return path
        case .eagle:
            var path = eye
            path.addPath(lines([(50, 30), (50, 25)], closed: false))
            path.addPath(lines([(66, 36), (69, 32)], closed: false))
            path.addPath(lines([(34, 36), (31, 32)], closed: false))
            return path
        case .monthRings:
            var path = circle(50, 58, 12)
            path.addPath(circle(50, 58, 6))
            return path
        case .mountain:
            var path = lines([(30, 64), (42, 49), (50, 58), (56, 52), (70, 64)])
            path.addPath(circle(62, 44, 4))
            return path
        case .horizon:
            var path = lines([(28, 60), (72, 60)], closed: false)
            path.addPath(lines([(34, 66), (66, 66)], closed: false))
            path.addPath(lines([(38, 53), (46, 43), (52, 50), (57, 45), (66, 53)], closed: false))
            return path
        case .none:
            return Path()
        }
    }
}
