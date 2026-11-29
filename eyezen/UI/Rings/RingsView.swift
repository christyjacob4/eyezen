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
/// The pupil lights up once all three close. Draws at any size, from the menu bar island to the dashboard.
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
