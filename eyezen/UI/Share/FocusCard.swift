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
                    .padding(.top, 2)
            }
            Spacer(minLength: 24)
            ribbon(height: 40, labelSize: 13)
            footer(size: 15).padding(.top, 22)
        }
        .padding(.horizontal, 60)
        .padding(.top, 46)
        .padding(.bottom, 40 + CardBackground.grass)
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
        .padding([.horizontal, .top], 68)
        .padding(.bottom, 44 + CardBackground.grass)
    }

    // MARK: Pieces

    private func header(iconSize: CGFloat, titleSize: CGFloat, dateSize: CGFloat) -> some View {
        HStack(spacing: 12) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .interpolation(.high)
                .frame(width: iconSize, height: iconSize)
            Text("Eyezen")
                .title(titleSize * 1.3)
            Spacer()
            Text(report.day, format: .dateTime.weekday(.wide).day().month(.wide))
                .font(.system(size: dateSize, weight: .medium))
                .foregroundStyle(palette.muted)
        }
    }

    private func eyebrow(size: CGFloat) -> some View {
        Text(report.isToday ? "Focused today" : "Focused")
            .font(.system(size: size * 1.4))
            .foregroundStyle(palette.muted)
    }

    private func statsRow(size: CGFloat, labelSize: CGFloat, spacing: CGFloat, showsScore: Bool = true) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: spacing) {
            stat(symbol: "leaf.fill", value: "\(report.rested)", label: report.rested == 1 ? "break" : "breaks",
                 tint: palette.rest, size: size, labelSize: labelSize)
            if showsScore, let score = report.eyeScore {
                stat(symbol: "eye.fill", value: Format.percent(score), label: "eyes rested",
                     tint: palette.accent, size: size, labelSize: labelSize)
            }
            if report.streak > 0 {
                stat(symbol: "flame.fill", value: "\(report.streak)", label: report.streak == 1 ? "day streak" : "day streak",
                     tint: palette.rest, size: size, labelSize: labelSize)
            }
        }
    }

    private func stat(symbol: String, value: String, label: String, tint: Color, size: CGFloat, labelSize: CGFloat) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 7) {
            Image(systemName: symbol)
                .font(.system(size: size * 0.72, weight: .semibold))
                .foregroundStyle(tint)
            Text(value)
                .font(.display(size * 1.25))
                .monospacedDigit()
            Text(label)
                .font(.system(size: labelSize, weight: .medium))
                .foregroundStyle(palette.muted)
        }
    }

    private func ribbon(height: CGFloat, labelSize: CGFloat) -> some View {
        RhythmRibbon(records: report.records, breaks: report.breakTimes, range: report.range,
                     stripHeight: height, tickColor: palette.rest, trackColor: palette.track,
                     labelColor: palette.muted, labelSize: labelSize)
    }

    @ViewBuilder
    private func topApps(width: CGFloat?, iconSize: CGFloat, nameSize: CGFloat, rowSpacing: CGFloat) -> some View {
        let apps = Array(report.summary.apps.prefix(3))
        if !apps.isEmpty {
            let longest = apps.first?.duration ?? 1
            VStack(alignment: .leading, spacing: rowSpacing) {
                Text("Top apps")
                    .font(.system(size: nameSize))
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
                            DotBar(fraction: app.duration / longest, tint: app.category.color, unlit: palette.track, height: nameSize * 0.46)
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
        /// A dot that isn't lit.
        let track: Color
        let accent: Color
        /// Breaks.
        let rest: Color
        let grass: Color
        let ground: Color

        static let dark = Palette(background: Paint.ink, text: Paint.cream, muted: Paint.cream.opacity(0.74),
                                  track: Paint.cream.opacity(0.24), accent: Paint.leaf, rest: Paint.sun,
                                  grass: Color(hex: 0x1C7343), ground: Paint.leaf)
        static let light = Palette(background: Paint.cream, text: Paint.ink, muted: Paint.ink.opacity(0.74),
                                   track: Paint.ink.opacity(0.22), accent: Paint.leafDeep, rest: Color(hex: 0xE0A800),
                                   grass: Paint.leaf, ground: Paint.leafDeep)
    }
}

/// The card's ground: one flat ink, with a strip of grass along the bottom.
struct CardBackground: View {
    let palette: FocusCardView.Palette
    /// The room the grass takes.
    static let grass: CGFloat = 70

    var body: some View {
        ZStack(alignment: .bottom) {
            palette.background
            Meadow(inks: Meadow.Inks(sky: palette.background, grass: palette.grass, ground: palette.ground), pitch: 13, fade: 4)
                .frame(height: 13 * 7)
        }
    }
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
            .title(size * 1.12)
            .monospacedDigit()
    }

    private func unit(_ text: String) -> some View {
        Text(text)
            .title(size * unitScale * 1.2)
            .opacity(0.7)
    }
}

// MARK: - Rendering

enum FocusCardRenderer {
    static func image(_ report: DayReport, layout: FocusCardLayout, scheme: ColorScheme, scale: CGFloat = 2) -> NSImage? {
        picture(FocusCardView(report: report, layout: layout).environment(\.colorScheme, scheme), size: layout.size, scale: scale)
    }

    /// Draws a view as a picture to share. An app icon can be HDR, which would otherwise make the
    /// whole picture HDR, and look dim wherever that isn't understood.
    static func picture(_ view: some View, size: CGSize, scale: CGFloat) -> NSImage? {
        guard let space = CGColorSpace(name: CGColorSpace.sRGB),
              let context = CGContext(data: nil, width: Int(size.width * scale), height: Int(size.height * scale),
                                      bitsPerComponent: 8, bytesPerRow: 0, space: space,
                                      bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)
        else { return nil }
        let renderer = ImageRenderer(content: view)
        renderer.scale = scale
        renderer.proposedSize = ProposedViewSize(size)
        context.scaleBy(x: scale, y: scale)
        renderer.render(rasterizationScale: scale) { _, draw in draw(context) }
        return context.makeImage().map { NSImage(cgImage: $0, size: size) }
    }

    static func png(_ image: NSImage) -> Data? {
        guard let drawn = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else { return nil }
        return NSBitmapImageRep(cgImage: drawn).representation(using: .png, properties: [:])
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
                    Text("Share your day").title(24)
                    // Short enough to stay on one line beside the three pickers.
                    Text(kind == .print ? "Your day, hour by hour." : "A picture of your focus.")
                        .font(.system(size: 12))
                        .foregroundStyle(.soft)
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
                .clipShape(RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
                .overlay(RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous).strokeBorder(Theme.cardStroke))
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
        .pageText()
        .background(Theme.ground)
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
