import AppKit
import SwiftUI
import UniformTypeIdentifiers

/// The shapes the share card comes in.
enum FocusCardLayout: String, CaseIterable, Identifiable {
    case landscape, square

    var id: String { rawValue }
    var title: String { self == .landscape ? "Wide" : "Square" }
    /// Point size; rendered at 2× for sharing.
    var size: CGSize { self == .landscape ? CGSize(width: 1200, height: 630) : CGSize(width: 1080, height: 1080) }
}

/// A day of focus as one picture, made to be shared.
struct FocusCardView: View {
    let report: DayReport
    let layout: FocusCardLayout

    @Environment(\.colorScheme) private var colorScheme

    private var palette: Palette { colorScheme == .dark ? .dark : .light }

    var body: some View {
        ZStack {
            CardBackground(palette: palette)
            Group {
                switch layout {
                case .landscape: landscape
                case .square: square
                }
            }
        }
        .frame(width: layout.size.width, height: layout.size.height)
        .foregroundStyle(palette.text)
        .environment(\.colorScheme, colorScheme)
    }

    // MARK: Layouts

    private var landscape: some View {
        VStack(alignment: .leading, spacing: 0) {
            header(iconSize: 40, titleSize: 22, dateSize: 18)
            Spacer(minLength: 24)
            HStack(alignment: .top, spacing: 40) {
                VStack(alignment: .leading, spacing: 16) {
                    eyebrow(size: 14)
                    BigDuration(seconds: report.focus, size: 112, unitScale: 0.42)
                    statsRow(size: 22, labelSize: 15, spacing: 30)
                }
                Spacer(minLength: 0)
                topApps(width: 380, iconSize: 32, nameSize: 17, rowSpacing: 16)
                    .padding(.top, 8)
            }
            Spacer(minLength: 24)
            ribbon(height: 40, labelSize: 13)
            footer(size: 15).padding(.top, 22)
        }
        .padding(.horizontal, 60)
        .padding(.vertical, 52)
    }

    private var square: some View {
        VStack(alignment: .leading, spacing: 0) {
            header(iconSize: 44, titleSize: 24, dateSize: 19)
            Spacer(minLength: 30)
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 0) {
                    eyebrow(size: 16)
                    BigDuration(seconds: report.focus, size: 150, unitScale: 0.42)
                        .padding(.top, 10)
                }
                Spacer(minLength: 16)
                if let score = report.eyeScore {
                    ScoreRing(value: score, label: "eye score", lineWidth: 16, numberSize: 54,
                              trackColor: palette.track, labelColor: palette.muted)
                        .frame(width: 190, height: 190)
                }
            }
            statsRow(size: 26, labelSize: 17, spacing: 34, showsScore: report.eyeScore == nil)
                .padding(.top, 18)
            Spacer(minLength: 30)
            ribbon(height: 52, labelSize: 14)
            Spacer(minLength: 30)
            topApps(width: nil, iconSize: 38, nameSize: 20, rowSpacing: 18)
            Spacer(minLength: 30)
            footer(size: 17)
        }
        .padding(72)
    }

    // MARK: Pieces

    private func header(iconSize: CGFloat, titleSize: CGFloat, dateSize: CGFloat) -> some View {
        HStack(spacing: 12) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .interpolation(.high)
                .frame(width: iconSize, height: iconSize)
            Text("Eyezen")
                .font(.system(size: titleSize, weight: .semibold))
                .tracking(-0.3)
            Spacer()
            Text(report.day, format: .dateTime.weekday(.wide).day().month(.wide))
                .font(.system(size: dateSize, weight: .medium))
                .foregroundStyle(palette.muted)
        }
    }

    private func eyebrow(size: CGFloat) -> some View {
        Text(report.isToday ? "FOCUSED TODAY" : "FOCUSED")
            .font(.system(size: size, weight: .semibold))
            .tracking(size * 0.16)
            .foregroundStyle(palette.accent)
    }

    private func statsRow(size: CGFloat, labelSize: CGFloat, spacing: CGFloat, showsScore: Bool = true) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: spacing) {
            stat(symbol: "leaf.fill", value: "\(report.rested)", label: report.rested == 1 ? "break" : "breaks",
                 tint: Color(hex: 0x5EEAD4), size: size, labelSize: labelSize)
            if showsScore, let score = report.eyeScore {
                stat(symbol: "eye.fill", value: Format.percent(score), label: "eyes rested",
                     tint: Color(hex: 0x4ADE80), size: size, labelSize: labelSize)
            }
            if report.streak > 0 {
                stat(symbol: "flame.fill", value: "\(report.streak)", label: report.streak == 1 ? "day streak" : "day streak",
                     tint: Color(hex: 0xFB923C), size: size, labelSize: labelSize)
            }
        }
    }

    private func stat(symbol: String, value: String, label: String, tint: Color, size: CGFloat, labelSize: CGFloat) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 7) {
            Image(systemName: symbol)
                .font(.system(size: size * 0.72, weight: .semibold))
                .foregroundStyle(tint)
            Text(value)
                .font(.system(size: size, weight: .semibold, design: .rounded))
                .monospacedDigit()
            Text(label)
                .font(.system(size: labelSize, weight: .medium))
                .foregroundStyle(palette.muted)
        }
    }

    private func ribbon(height: CGFloat, labelSize: CGFloat) -> some View {
        RhythmRibbon(records: report.records, breaks: report.breakTimes, range: report.range,
                     stripHeight: height, tickColor: Color(hex: 0x5EEAD4), trackColor: palette.track,
                     labelColor: palette.muted, labelSize: labelSize)
    }

    @ViewBuilder
    private func topApps(width: CGFloat?, iconSize: CGFloat, nameSize: CGFloat, rowSpacing: CGFloat) -> some View {
        let apps = Array(report.summary.apps.prefix(3))
        if !apps.isEmpty {
            let longest = apps.first?.duration ?? 1
            VStack(alignment: .leading, spacing: rowSpacing) {
                Text("TOP APPS")
                    .font(.system(size: nameSize * 0.72, weight: .semibold))
                    .tracking(nameSize * 0.1)
                    .foregroundStyle(palette.muted)
                ForEach(apps) { app in
                    HStack(spacing: 12) {
                        AppIcon(bundleID: app.bundleID, size: iconSize)
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(app.appName).font(.system(size: nameSize, weight: .medium)).lineLimit(1)
                                Spacer(minLength: 8)
                                Text(Format.duration(app.duration))
                                    .font(.system(size: nameSize * 0.88, weight: .medium).monospacedDigit())
                                    .foregroundStyle(palette.muted)
                            }
                            GeometryReader { geo in
                                ZStack(alignment: .leading) {
                                    Capsule().fill(palette.track)
                                    Capsule().fill(app.category.color)
                                        .frame(width: max(8, geo.size.width * app.duration / longest))
                                }
                            }
                            .frame(height: nameSize * 0.32)
                        }
                    }
                }
            }
            .frame(width: width)
        }
    }

    private func footer(size: CGFloat) -> some View {
        HStack {
            if let line = report.headlineInsights {
                Text(line)
                    .font(.system(size: size, weight: .medium))
                    .foregroundStyle(palette.text.opacity(0.85))
                    .lineLimit(1)
            }
            Spacer(minLength: 16)
            Text("Eyezen for Mac")
                .font(.system(size: size * 0.9, weight: .medium))
                .foregroundStyle(palette.muted)
        }
    }

    // MARK: Look

    struct Palette {
        let background: Color
        let text: Color
        let muted: Color
        let track: Color
        let accent: Color
        let glow: Double
        let dots: Color
        let grain: Double

        static let dark = Palette(background: Color(hex: 0x070B09), text: Color(hex: 0xF1F5F3), muted: Color(hex: 0x8FA39A),
                                  track: .white.opacity(0.08), accent: Color(hex: 0x4ADE80), glow: 0.32,
                                  dots: .white.opacity(0.07), grain: 0.14)
        static let light = Palette(background: Color(hex: 0xF6F8F7), text: Color(hex: 0x0D1511), muted: Color(hex: 0x5B6862),
                                   track: .black.opacity(0.06), accent: Color(hex: 0x15803D), glow: 0.2,
                                   dots: .black.opacity(0.06), grain: 0.1)
    }
}

/// The card's ground: a soft green glow over a faint dot grid. Drawn without
/// materials so `ImageRenderer` reproduces it exactly.
struct CardBackground: View {
    let palette: FocusCardView.Palette

    var body: some View {
        ZStack {
            palette.background
            Canvas { context, size in
                func glow(_ hex: UInt, _ x: Double, _ y: Double, _ radius: Double, _ opacity: Double) {
                    let rect = CGRect(x: x * size.width - radius, y: y * size.height - radius, width: radius * 2, height: radius * 2)
                    context.fill(Path(ellipseIn: rect), with: .radialGradient(
                        Gradient(colors: [Color(hex: hex).opacity(opacity), Color(hex: hex).opacity(0)]),
                        center: CGPoint(x: rect.midX, y: rect.midY), startRadius: 0, endRadius: radius))
                }
                glow(0x22C55E, 0.18, -0.1, size.width * 0.5, palette.glow)
                glow(0x2DD4BF, 0.95, 0.15, size.width * 0.35, palette.glow * 0.6)
                glow(0x86EFAC, 0.6, 1.1, size.width * 0.4, palette.glow * 0.35)
            }
            DotGrid(spacing: 22)
                .foregroundStyle(palette.dots)
                .mask(LinearGradient(colors: [.black, .black.opacity(0)], startPoint: .top, endPoint: .bottom))
            // Fine grain hides the banding that 8-bit gradients show on large flat areas.
            if let grain = Grain.image {
                Image(decorative: grain, scale: 2)
                    .resizable(resizingMode: .tile)
                    .blendMode(.overlay)
                    .opacity(palette.grain)
            }
        }
    }
}

/// A tile of fixed random noise.
private enum Grain {
    static let image: CGImage? = {
        let size = 128
        var bytes = [UInt8](repeating: 255, count: size * size * 4)
        var seed: UInt64 = 0x9E37_79B9_7F4A_7C15
        for pixel in 0..<(size * size) {
            seed = seed &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            let value = UInt8(truncatingIfNeeded: seed >> 56)
            bytes[pixel * 4] = value
            bytes[pixel * 4 + 1] = value
            bytes[pixel * 4 + 2] = value
        }
        guard let provider = CGDataProvider(data: Data(bytes) as CFData) else { return nil }
        return CGImage(width: size, height: size, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: size * 4,
                       space: CGColorSpaceCreateDeviceRGB(),
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue),
                       provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    }()
}

/// "5h 12m" with the units set smaller than the numbers.
struct BigDuration: View {
    let seconds: TimeInterval
    var size: CGFloat
    var unitScale: CGFloat = 0.45

    var body: some View {
        let total = Int(seconds) / 60
        let hours = total / 60
        let minutes = total % 60
        HStack(alignment: .firstTextBaseline, spacing: size * 0.04) {
            if hours > 0 {
                number("\(hours)")
                unit("h")
                    .padding(.trailing, size * 0.12)
            }
            number("\(minutes)")
            unit("m")
        }
        .accessibilityElement()
        .accessibilityLabel(Format.duration(seconds))
    }

    private func number(_ text: String) -> some View {
        Text(text)
            .font(.system(size: size, weight: .semibold, design: .rounded))
            .monospacedDigit()
            .tracking(-size * 0.03)
    }

    private func unit(_ text: String) -> some View {
        Text(text)
            .font(.system(size: size * unitScale, weight: .semibold, design: .rounded))
            .opacity(0.6)
    }
}

// MARK: - Rendering

enum FocusCardRenderer {
    static func image(_ report: DayReport, layout: FocusCardLayout, scheme: ColorScheme, scale: CGFloat = 2) -> NSImage? {
        let renderer = ImageRenderer(content: FocusCardView(report: report, layout: layout)
            .environment(\.colorScheme, scheme))
        renderer.scale = scale
        renderer.proposedSize = ProposedViewSize(layout.size)
        return renderer.nsImage
    }

    static func png(_ image: NSImage) -> Data? {
        guard let tiff = image.tiffRepresentation, let rep = NSBitmapImageRep(data: tiff) else { return nil }
        return rep.representation(using: .png, properties: [:])
    }

    static func fileName(for report: DayReport) -> String {
        "Eyezen \(report.day.formatted(.iso8601.year().month().day())).png"
    }
}

// MARK: - Share sheet

/// The two pictures of a day: its print, or the focus summary.
enum ShareCardKind: String, CaseIterable, Identifiable {
    case print, focus

    var id: String { rawValue }
    var title: String { self == .print ? "Day print" : "Focus" }
}

/// Preview, style and share the card.
struct ShareCardSheet: View {
    let report: DayReport

    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var kind: ShareCardKind = .print
    @State private var layout: FocusCardLayout = .landscape
    @State private var dark = true
    @State private var dayPrint: DayPrint?
    @State private var image: NSImage?
    @State private var copied = false

    private var scheme: ColorScheme { dark ? .dark : .light }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Share your day").font(.system(size: 17, weight: .semibold))
                    // Short enough to stay on one line beside the three pickers.
                    Text(kind == .print ? "Your day, hour by hour." : "A picture of your focus.")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
                Picker("Card", selection: $kind) {
                    ForEach(ShareCardKind.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                Picker("Layout", selection: $layout) {
                    ForEach(FocusCardLayout.allCases) { Text($0.title).tag($0) }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
                Picker("Theme", selection: $dark) {
                    Text("Dark").tag(true)
                    Text("Light").tag(false)
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .fixedSize()
            }

            let previewWidth: CGFloat = layout == .landscape ? 680 : 440
            let scale = previewWidth / layout.size.width
            Group {
                if kind == .print, let dayPrint {
                    DayPrintCardView(print: dayPrint, layout: layout, collectionNumber: model.collectionNumber(of: dayPrint))
                } else {
                    FocusCardView(report: report, layout: layout)
                }
            }
                .environment(\.colorScheme, scheme)
                .scaleEffect(scale, anchor: .topLeading)
                .frame(width: previewWidth, height: layout.size.height * scale, alignment: .topLeading)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                .shadow(color: .black.opacity(0.25), radius: 18, y: 8)
                .frame(maxWidth: .infinity)
                .animation(.smooth, value: layout)

            HStack(spacing: 10) {
                Button {
                    guard let image else { return }
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.writeObjects([image])
                    withAnimation { copied = true }
                } label: {
                    Label(copied ? "Copied" : "Copy Image", systemImage: copied ? "checkmark" : "doc.on.doc")
                }
                .keyboardShortcut("c", modifiers: .command)

                Button {
                    save()
                } label: {
                    Label("Save…", systemImage: "arrow.down.circle")
                }
                .keyboardShortcut("s", modifiers: .command)

                Spacer()

                if let image {
                    ShareLink(item: Image(nsImage: image),
                              preview: SharePreview("My day with Eyezen", image: Image(nsImage: image))) {
                        Label("Share…", systemImage: "square.and.arrow.up")
                    }
                }
                Button("Done") { dismiss() }
                    .keyboardShortcut(.cancelAction)
            }
            .controlSize(.large)
        }
        .padding(22)
        .frame(width: 724)
        .onAppear {
            let drawn = model.dayPrint(for: report.day)
            dayPrint = drawn
            if !drawn.isCollected { kind = .focus }
        }
        .task(id: "\(kind.rawValue)-\(layout.rawValue)-\(dark)-\(dayPrint != nil)") {
            copied = false
            if kind == .print, let dayPrint {
                image = DayPrintCardRenderer.image(dayPrint, layout: layout, scheme: scheme,
                                                   collectionNumber: model.collectionNumber(of: dayPrint))
            } else {
                image = FocusCardRenderer.image(report, layout: layout, scheme: scheme)
            }
        }
    }

    private func save() {
        guard let image, let data = FocusCardRenderer.png(image) else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.png]
        panel.nameFieldStringValue = kind == .print ? "Eyezen day print \(report.day.formatted(.iso8601.year().month().day())).png"
                                                    : FocusCardRenderer.fileName(for: report)
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return }
        try? data.write(to: url)
    }
}
