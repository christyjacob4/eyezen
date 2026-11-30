import AppKit
import SwiftUI

enum Theme {
    /// Brand green; adapts between light (#16A34A) and dark (#4ADE80) via the asset catalog.
    static let accent = Color.accentColor
    /// The original Eyezen neon, used for glows on dark backdrops.
    static let glow = Color(hex: 0x3DFF88)
    static let calm = Color(hex: 0x5EEAD4)
    static let warning = Color(hex: 0xF59E0B)

    static let cardFill = Color.primary.opacity(0.045)
    static let cardStroke = Color.primary.opacity(0.08)
    static let cornerRadius: CGFloat = 14

    static func countdown(_ size: CGFloat) -> Font {
        .system(size: size, weight: .medium, design: .rounded).monospacedDigit()
    }
}

extension Color {
    nonisolated init(hex: UInt, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }
}

// MARK: - Card

struct CardModifier: ViewModifier {
    var padding: CGFloat = 14

    func body(content: Content) -> some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.cardFill, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous)
                    .strokeBorder(Theme.cardStroke, lineWidth: 1)
            )
    }
}

extension View {
    func card(padding: CGFloat = 14) -> some View { modifier(CardModifier(padding: padding)) }
}

// MARK: - Progress ring

struct ProgressRing: View {
    var progress: Double
    var lineWidth: CGFloat = 8
    var tint: Color = Theme.accent
    var track: Color = .primary.opacity(0.08)

    var body: some View {
        ZStack {
            Circle().stroke(track, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.001, min(1, progress)))
                .stroke(
                    AngularGradient(colors: [tint.opacity(0.55), tint], center: .center,
                                    startAngle: .degrees(0), endAngle: .degrees(360 * max(0.001, progress))),
                    style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                )
                .rotationEffect(.degrees(-90))
                .animation(.smooth(duration: 0.6), value: progress)
        }
    }
}

// MARK: - Stat tile

struct StatTile: View {
    let title: String
    let value: String
    var caption: String?
    var symbol: String?
    var tint: Color = .secondary

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                if let symbol {
                    Image(systemName: symbol)
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(tint)
                }
                Text(title)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            Text(value)
                .font(.system(size: 17, weight: .medium, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            if let caption {
                Text(caption)
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
            }
        }
        .card(padding: 11)
    }
}

// MARK: - App icon

enum AppIconCache {
    private static var cache: [String: NSImage] = [:]

    static func icon(for bundleID: String) -> NSImage? {
        if let cached = cache[bundleID] { return cached }
        guard let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleID) else { return nil }
        let image = NSWorkspace.shared.icon(forFile: url.path)
        cache[bundleID] = image
        return image
    }
}

struct AppIcon: View {
    let bundleID: String
    var size: CGFloat = 20

    var body: some View {
        if let image = AppIconCache.icon(for: bundleID) {
            Image(nsImage: image)
                .resizable()
                .interpolation(.high)
                .frame(width: size, height: size)
        } else {
            RoundedRectangle(cornerRadius: size * 0.25, style: .continuous)
                .fill(.quaternary)
                .frame(width: size, height: size)
                .overlay(Image(systemName: "app").font(.system(size: size * 0.5)).foregroundStyle(.secondary))
        }
    }
}

// MARK: - Site icon

/// A site's own icon on a small white tile, or its category's glyph until there is one (or
/// with site icons turned off).
struct SiteIcon: View {
    let domain: String
    let category: ActivityCategory
    var size: CGFloat = 24

    @Environment(AppModel.self) private var model
    @State private var image: NSImage?

    var body: some View {
        let tile = RoundedRectangle(cornerRadius: size * 0.25, style: .continuous)
        Group {
            if let image {
                Image(nsImage: image)
                    .resizable()
                    .interpolation(.high)
                    .aspectRatio(contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: size * 0.16, style: .continuous))
                    .padding(size * 0.14)
                    .frame(width: size, height: size)
                    .background(.white, in: tile)
                    .overlay(tile.strokeBorder(.black.opacity(0.08), lineWidth: 0.5))
                    .transition(.opacity)
            } else {
                Image(systemName: category.symbol)
                    .font(.system(size: size * 0.46, weight: .medium))
                    .foregroundStyle(category.color)
                    .frame(width: size, height: size)
                    .background(category.color.opacity(0.14), in: tile)
            }
        }
        .animation(.easeOut(duration: 0.2), value: image != nil)
        .task(id: model.prefs.showSiteIcons ? domain : "") {
            guard model.prefs.showSiteIcons else {
                image = nil
                return
            }
            image = await SiteIcons.shared.icon(for: domain).flatMap(NSImage.init(data:))
        }
    }
}

// MARK: - Usage row

struct UsageRow<Leading: View>: View {
    let title: String
    var subtitle: String?
    let duration: TimeInterval
    let fraction: Double
    var tint: Color = Theme.accent
    @ViewBuilder var leading: Leading

    var body: some View {
        HStack(spacing: 10) {
            leading
            VStack(alignment: .leading, spacing: 4) {
                HStack(alignment: .firstTextBaseline) {
                    Text(title)
                        .font(.system(size: 12, weight: .medium))
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    Text(Format.duration(duration))
                        .font(.system(size: 11, weight: .regular))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                }
                // The line is kept even when empty, so every row is the same height.
                Text(subtitle ?? " ")
                    .font(.system(size: 10.5))
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .accessibilityHidden(subtitle == nil)
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule().fill(.primary.opacity(0.06))
                        Capsule().fill(tint.gradient)
                            .frame(width: max(3, proxy.size.width * min(1, fraction)))
                    }
                }
                .frame(height: 4)
            }
        }
    }
}

// MARK: - Section header

struct SectionHeader: View {
    let title: String
    var trailing: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
            Spacer()
            if let trailing {
                Text(trailing)
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
    }
}

// MARK: - Empty state

struct EmptyHint: View {
    let symbol: String
    let title: String
    var message: String?

    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: symbol)
                .font(.system(size: 20, weight: .light))
                .foregroundStyle(.tertiary)
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)
            if let message {
                Text(message)
                    .font(.system(size: 11))
                    .foregroundStyle(.tertiary)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 14)
    }
}

// MARK: - AppKit visual effect

struct VisualEffectBackground: NSViewRepresentable {
    var material: NSVisualEffectView.Material = .fullScreenUI
    var blending: NSVisualEffectView.BlendingMode = .behindWindow

    func makeNSView(context: Context) -> NSVisualEffectView {
        let view = NSVisualEffectView()
        view.material = material
        view.blendingMode = blending
        view.state = .active
        return view
    }

    func updateNSView(_ view: NSVisualEffectView, context: Context) {
        view.material = material
        view.blendingMode = blending
    }
}
