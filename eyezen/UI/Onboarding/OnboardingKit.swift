import SwiftUI

// Shared pieces for the install and onboarding windows.

/// A calm, slowly drifting green glow over a faint dot grid.
struct AuroraBackground: View {
    var intensity: Double = 1
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let dark = colorScheme == .dark
        ZStack {
            (dark ? Color(hex: 0x070B09) : Color(hex: 0xF6F8F7))
            TimelineView(.animation(minimumInterval: 1 / 20, paused: reduceMotion)) { context in
                let t = reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate
                Canvas { ctx, size in
                    func blob(_ color: Color, _ x: Double, _ y: Double, _ r: Double, _ opacity: Double) {
                        let rect = CGRect(x: x * size.width - r, y: y * size.height - r, width: r * 2, height: r * 2)
                        ctx.fill(Path(ellipseIn: rect), with: .radialGradient(
                            Gradient(colors: [color.opacity(opacity * intensity), color.opacity(0)]),
                            center: CGPoint(x: rect.midX, y: rect.midY), startRadius: 0, endRadius: r))
                    }
                    let a = dark ? 0.34 : 0.22
                    blob(Color(hex: 0x22C55E), 0.5 + 0.08 * sin(t / 7), -0.05 + 0.04 * cos(t / 9), size.width * 0.55, a)
                    blob(Color(hex: 0x2DD4BF), 0.15 + 0.06 * cos(t / 8), 0.25 + 0.05 * sin(t / 6), size.width * 0.35, a * 0.6)
                    blob(Color(hex: 0x86EFAC), 0.88 + 0.05 * sin(t / 10), 0.3 + 0.06 * cos(t / 7), size.width * 0.3, a * 0.5)
                }
            }
            DotGrid()
                .foregroundStyle(dark ? Color.white.opacity(0.07) : Color.black.opacity(0.06))
                .mask(RadialGradient(colors: [.black, .clear], center: .top, startRadius: 0, endRadius: 520))
        }
        .ignoresSafeArea()
    }
}

struct DotGrid: View {
    var spacing: CGFloat = 18

    var body: some View {
        Canvas { ctx, size in
            var path = Path()
            var y: CGFloat = spacing / 2
            while y < size.height {
                var x: CGFloat = spacing / 2
                while x < size.width {
                    path.addEllipse(in: CGRect(x: x - 0.75, y: y - 0.75, width: 1.5, height: 1.5))
                    x += spacing
                }
                y += spacing
            }
            ctx.fill(path, with: .foreground)
        }
    }
}

/// A physical-looking key, as in "⌃ ⌥ ⌘ P".
struct Keycap: View {
    let label: String
    var size: CGFloat = 15
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let dark = colorScheme == .dark
        Text(label)
            .font(.system(size: size, weight: .medium, design: .rounded))
            .foregroundStyle(.primary.opacity(0.85))
            .frame(minWidth: size * 2.1, minHeight: size * 2.1)
            .padding(.horizontal, label.count > 1 ? size * 0.5 : 0)
            .background(
                RoundedRectangle(cornerRadius: size * 0.45, style: .continuous)
                    .fill(LinearGradient(colors: dark ? [Color(hex: 0x2A2F2C), Color(hex: 0x1C201E)]
                                                      : [.white, Color(hex: 0xF1F3F2)],
                                         startPoint: .top, endPoint: .bottom))
                    .shadow(color: .black.opacity(dark ? 0.6 : 0.16), radius: 0, y: size * 0.12)
                    .shadow(color: .black.opacity(dark ? 0.4 : 0.08), radius: size * 0.4, y: size * 0.2)
            )
            .overlay(
                RoundedRectangle(cornerRadius: size * 0.45, style: .continuous)
                    .strokeBorder(Color.primary.opacity(dark ? 0.12 : 0.1), lineWidth: 1)
            )
    }
}

struct KeyCombo: View {
    let keys: [String]
    var size: CGFloat = 15

    var body: some View {
        HStack(spacing: size * 0.35) {
            ForEach(Array(keys.enumerated()), id: \.offset) { _, key in Keycap(label: key, size: size) }
        }
    }
}

/// The app icon with soft breathing rings behind it.
struct GlowingAppIcon: View {
    var size: CGFloat = 120
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { context in
                let t = reduceMotion ? 0 : context.date.timeIntervalSinceReferenceDate
                ZStack {
                    ForEach(0..<3) { i in
                        let phase = (t / 4 + Double(i) / 3).truncatingRemainder(dividingBy: 1)
                        Circle()
                            .strokeBorder(Theme.accent.opacity(0.35 * (1 - phase)), lineWidth: 1.2)
                            .frame(width: size * (1.05 + phase * 0.9), height: size * (1.05 + phase * 0.9))
                    }
                }
            }
            Circle()
                .fill(RadialGradient(colors: [Theme.accent.opacity(0.35), .clear], center: .center,
                                     startRadius: 0, endRadius: size * 0.9))
                .frame(width: size * 1.8, height: size * 1.8)
                .blur(radius: 10)
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .interpolation(.high)
                .frame(width: size, height: size)
                .shadow(color: .black.opacity(0.25), radius: size * 0.12, y: size * 0.06)
        }
        .frame(width: size * 2, height: size * 2)
    }
}

/// A large primary button in the brand green, with an optional key hint.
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
                        .font(.system(size: 11, weight: .bold, design: .rounded))
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(.white.opacity(0.22), in: RoundedRectangle(cornerRadius: 4, style: .continuous))
                }
            }
            .frame(minWidth: width)
        }
        .buttonStyle(BrandButtonStyle())
        .keyboardShortcut(.defaultAction)
    }
}

/// Solid brand green with a soft glow. Drawn by hand so it looks the same
/// whether or not the window is active.
struct BrandButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: 12, style: .continuous)
        configuration.label
            .font(.system(size: 14, weight: .semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, 20)
            .frame(height: 40)
            .background(shape.fill(LinearGradient(colors: [Color(hex: 0x2BC864), Color(hex: 0x15A046)],
                                                  startPoint: .top, endPoint: .bottom)))
            .overlay(shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.45), .white.opacity(0.05)],
                                                       startPoint: .top, endPoint: .bottom), lineWidth: 1))
            .shadow(color: Color(hex: 0x16A34A).opacity(configuration.isPressed ? 0.2 : 0.4), radius: 14, y: 5)
            .brightness(configuration.isPressed ? -0.06 : 0)
            .scaleEffect(configuration.isPressed ? 0.98 : 1)
            .opacity(isEnabled ? 1 : 0.55)
            .animation(.smooth(duration: 0.15), value: configuration.isPressed)
    }
}

/// A quiet, translucent secondary button.
struct QuietButtonStyle: ButtonStyle {
    var height: CGFloat = 40
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: height * 0.3, style: .continuous)
        configuration.label
            .font(.system(size: height > 34 ? 13.5 : 12, weight: .medium))
            .foregroundStyle(.primary)
            .padding(.horizontal, height > 34 ? 18 : 12)
            .frame(height: height)
            .background(shape.fill(Color.primary.opacity(configuration.isPressed ? 0.14 : 0.08)))
            .overlay(shape.strokeBorder(Color.primary.opacity(0.12), lineWidth: 1))
            .contentShape(shape)
            .opacity(isEnabled ? 1 : 0.5)
            .animation(.smooth(duration: 0.15), value: configuration.isPressed)
    }
}
