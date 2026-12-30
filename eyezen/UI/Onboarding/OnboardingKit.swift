import SwiftUI

// Shared pieces for the install and onboarding windows.

/// What a setup screen sits on.
enum SetupGround {
    /// The meadow under open sky, by day or by night, with the cat if there's room for it.
    case meadow(cat: Bool)
    /// The app's own page: cream, or ink at night.
    case page
    /// One flat green, whatever the time of day.
    case leaf
}

struct SetupBackground: View {
    let ground: SetupGround
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        switch ground {
        case .meadow(let cat):
            let inks: Meadow.Inks = scheme == .dark ? .night : .day
            ZStack(alignment: .bottom) {
                inks.sky
                Meadow(inks: inks, pitch: cat ? 5.4 : 6, fade: cat ? 26 : 16, cat: cat ? 0.05 : nil, moves: true)
                    .frame(height: cat ? 270 : 130)
            }
        case .page:
            Theme.ground
        case .leaf:
            Paint.leaf
        }
    }
}

extension View {
    /// Text that reads on a setup ground.
    @ViewBuilder
    func text(on ground: SetupGround) -> some View {
        if case .leaf = ground { onPaint() } else { pageText() }
    }
}

/// A flat key, as in "⌃ ⌥ ⌘ P".
struct Keycap: View {
    let label: String
    var size: CGFloat = 15

    var body: some View {
        Text(label)
            .font(.system(size: size, weight: .medium))
            .foregroundStyle(Theme.ground)
            .frame(minWidth: size * 2.1, minHeight: size * 2.1)
            .padding(.horizontal, label.count > 1 ? size * 0.5 : 0)
            .background(Theme.text, in: RoundedRectangle(cornerRadius: size * 0.4, style: .continuous))
    }
}

struct KeyCombo: View {
    let keys: [String]
    var size: CGFloat = 15

    var body: some View {
        HStack(spacing: size * 0.32) {
            ForEach(Array(keys.enumerated()), id: \.offset) { _, key in Keycap(label: key, size: size) }
        }
    }
}

/// The main button on a setup screen, with an optional key hint.
struct OnboardingPrimaryButton: View {
    let title: String
    var hint: String? = "↩"
    var width: CGFloat? = nil
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Text(title)
                if let hint {
                    Text(hint)
                        .font(.system(size: 11, weight: .semibold))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(Theme.ground.opacity(0.2), in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                }
            }
            .frame(minWidth: width)
        }
        .buttonStyle(FlatButtonStyle(height: 40))
        .keyboardShortcut(.defaultAction)
    }
}

// MARK: - The watching cat

/// The cat peeking over an edge, paws on it. It looks where you point and blinks slowly, the way
/// a cat does when it trusts you.
struct WatchingCat: View {
    /// Where to look, from -1 to 1 each way.
    var look: CGPoint = CGPoint(x: -0.6, y: 0)

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(minimumInterval: 1 / 12, paused: reduceMotion)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 5.8)
            DotPicture(rows: CatEyes.stamped(look: look, lid: reduceMotion ? 0 : CatEyes.lid(at: t)), dot: 0.88)
        }
        .accessibilityElement()
        .accessibilityLabel("A black and white cat peeking over the edge, watching you")
    }
}

enum CatEyes {
    /// The middle column of each eye, and the row they share.
    private static let columns = [18, 39], row = 29, radius = 6.3

    private static func inEye(_ x: Double, _ y: Double) -> Bool {
        pow(x / (radius + 0.5), 2) + pow(y / radius, 2) <= 1
    }

    /// Closing over a third of a second, shut for nearly half of one, opening slowly.
    static func lid(at t: Double) -> Double {
        keyframes(t, [(0, 0), (4.4, 0), (4.75, 1), (5.2, 1), (5.7, 0)])
    }

    static func stamped(look: CGPoint, lid: Double) -> [String] {
        let dx = (Double(look.x) * 2.6).rounded(), dy = (Double(look.y) * 1.4).rounded()
        return DotArt.peekingCat.rows.enumerated().map { y, line in
            guard abs(y - row) <= 6 else { return line }
            var line = Array(line)
            for column in columns {
                for x in (column - 7)...(column + 7) where inEye(Double(x - column), Double(y - row)) {
                    line[x] = ink(Double(x - column), Double(y - row), dx, dy, lid)
                }
            }
            return String(line)
        }
    }

    private static func ink(_ x: Double, _ y: Double, _ dx: Double, _ dy: Double, _ lid: Double) -> Character {
        if lid >= 0.98 { return abs(y - 2.4 + pow(x / 5, 2)) < 0.62 ? "s" : "k" }
        if y < -6 + lid * 9.2 { return "k" }
        let px = x - dx, py = y - dy
        if px == -1, py == -2 { return "c" }
        return pow(px / 2.3, 2) + pow(py / 4.4, 2) < 1 ? "k" : "y"
    }
}
