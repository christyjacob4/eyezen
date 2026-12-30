import AppKit
import SwiftUI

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
    }
}

extension View {
    func card(padding: CGFloat = 14) -> some View { modifier(CardModifier(padding: padding)) }
}

// MARK: - Progress ring

/// A share of time as a ring of dots, as many as fit round it.
struct ProgressRing: View {
    var progress: Double
    var lineWidth: CGFloat = 8
    var tint: Color = Paint.leaf
    var track: Color = Theme.unlit

    var body: some View {
        GeometryReader { geometry in
            let radius = (min(geometry.size.width, geometry.size.height) - lineWidth) / 2
            DotRing(progress: min(1, max(0, progress)), count: max(8, Int(2 * .pi * radius / (lineWidth * 1.32))),
                    dot: lineWidth, lit: tint, unlit: track)
        }
    }
}

// MARK: - Stat tile

struct StatTile: View {
    let title: String
    let value: String
    var caption: String?
    var symbol: String?
    var tint: Color = Theme.quiet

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
                    .foregroundStyle(.soft)
            }
            Text(value)
                .font(.heading(20))
                .monospacedDigit()
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            if let caption {
                Text(caption)
                    .font(.system(size: 10))
                    .foregroundStyle(.faint)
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
                .overlay(Image(systemName: "app").font(.system(size: size * 0.5)).foregroundStyle(.soft))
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
                        .foregroundStyle(.soft)
                }
                // The line is kept even when empty, so every row is the same height.
                Text(subtitle ?? " ")
                    .font(.system(size: 10.5))
                    .foregroundStyle(.faint)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .accessibilityHidden(subtitle == nil)
                DotBar(fraction: fraction, tint: tint, height: 5)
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
                .title(17)
            Spacer()
            if let trailing {
                Text(trailing)
                    .font(.system(size: 11))
                    .foregroundStyle(.soft)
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
                .foregroundStyle(.faint)
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.soft)
            if let message {
                Text(message)
                    .font(.system(size: 11))
                    .foregroundStyle(.faint)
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
