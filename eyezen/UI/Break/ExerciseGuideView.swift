import SwiftUI

/// An exercise acted out in dots, the calm guide from the break screen, filling its frame. Everything
/// is worked out from `elapsed`, so it keeps in step with the countdown.
struct ExerciseGuideView: View {
    let style: GuideStyle
    /// Seconds into the exercise, or nil for a telling still moment.
    let elapsed: TimeInterval?
    var inks: CalmInks = .onLight

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Rows of dots from top to bottom, so it stays a picture made of dots at any size.
    nonisolated static let rows = 48

    var body: some View {
        Canvas { context, size in
            // With Reduce Motion, each guide holds a still moment.
            let t = (reduceMotion ? nil : elapsed) ?? CalmGuides.stillMoment(style)
            let pitch = size.height / CGFloat(Self.rows)
            let columns = Int((size.width / pitch).rounded(.up))
            let field = Self.dots(style, at: t, columns: columns, rows: Self.rows, inks: inks)
            var paths: [UInt32: Path] = [:]
            for dot in field.dots {
                paths[dot.color, default: Path()].addDot(CGPoint(x: CGFloat(dot.x) * pitch, y: CGFloat(dot.y) * pitch), CGFloat(dot.size) * pitch)
            }
            for (color, path) in paths { context.fill(path, with: .color(Color(hex: UInt(color)))) }
        }
        .accessibilityHidden(true)
    }

    /// A guide on a grid of dots, in the middle of it.
    nonisolated static func dots(_ style: GuideStyle, at t: Double, columns: Int, rows: Int, inks: CalmInks) -> DotField {
        var field = DotField(columns: columns, rows: rows, time: t)
        let unit = min(Double(rows) * 0.46, Double(columns) * 0.36)
        CalmGuides.draw(style, at: t, centre: (Double(columns) / 2, Double(rows) / 2), unit: unit, inks: inks, dim: 1, in: &field)
        return field
    }
}

/// The value at `p` along keyframes, eased in and out between each pair.
nonisolated func keyframes(_ p: Double, _ frames: [(Double, Double)]) -> Double {
    guard let first = frames.first, let last = frames.last else { return 0 }
    if p <= first.0 { return first.1 }
    for (a, b) in zip(frames, frames.dropFirst()) where p <= b.0 {
        let span = b.0 - a.0
        let x = span > 0 ? (p - a.0) / span : 1
        return a.1 + (b.1 - a.1) * ease(x)
    }
    return last.1
}

/// Ease in and out (or just out), from 0 to 1.
nonisolated func ease(_ x: Double, out: Bool = false) -> Double {
    let x = min(1, max(0, x))
    if out { return 1 - pow(1 - x, 3) }
    return x < 0.5 ? 4 * x * x * x : 1 - pow(-2 * x + 2, 3) / 2
}
