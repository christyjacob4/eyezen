import SwiftUI

/// The rings' colours: the beads, and text in each ring's colour that stays readable on light
/// and dark grounds.
enum RingPalette {
    static let focus = Paint.leaf
    static let rest = Paint.sky
    static let eyes = Paint.sun

    static func focusText(_ scheme: ColorScheme) -> Color { scheme == .dark ? Color(hex: 0x4FD688) : Color(hex: 0x0C7F3E) }
    static func restText(_ scheme: ColorScheme) -> Color { scheme == .dark ? Paint.sky : Color(hex: 0x3561B8) }
    static func eyesText(_ scheme: ColorScheme) -> Color { scheme == .dark ? Paint.sun : Color(hex: 0x8A6500) }
}

/// The day's three rings of beads around a pupil: Focus outside, Rest in the middle, Eyes inside.
/// The pupil lights up once all three close. Made for dark displays, at any size.
struct RingsView: View {
    var rings: DayRings
    /// A bead's width.
    var lineWidth: CGFloat
    var showsPupil: Bool = true

    var body: some View {
        Canvas { context, size in
            let side = min(size.width, size.height)
            let centre = CGPoint(x: size.width / 2, y: size.height / 2)
            let outer = side / 2 - lineWidth / 2
            let step = lineWidth * 1.42
            let unlit = Paint.cream.opacity(0.26)
            for (index, ring) in [(rings.focus, RingPalette.focus), (rings.rest, RingPalette.rest), (rings.eyes, RingPalette.eyes)].enumerated() {
                let radius = outer - CGFloat(index) * step
                guard radius > lineWidth / 2 else { continue }
                DotRing.draw(in: context, centre: centre, radius: radius, progress: min(1, max(0, ring.0)),
                             count: max(6, Int(2 * .pi * radius / (lineWidth * 1.24))), dot: lineWidth, lit: ring.1, unlit: unlit, small: 0.36)
            }
            guard showsPupil else { return }
            let room = outer - 2 * step - lineWidth / 2
            guard room > 1 else { return }
            var pupil = Path()
            pupil.addDot(centre, room * (rings.allClosed ? 1.24 : 0.5))
            context.fill(pupil, with: .color(rings.allClosed ? Paint.cream : unlit))
        }
        .aspectRatio(1, contentMode: .fit)
        .animation(nil, value: rings.focus)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Focus \(Self.percent(rings.focus)), rest \(Self.percent(rings.rest)), eyes \(Self.percent(rings.eyes))")
    }

    static func percent(_ value: Double) -> String { "\(Int((min(1, value) * 100).rounded()))%" }
}
