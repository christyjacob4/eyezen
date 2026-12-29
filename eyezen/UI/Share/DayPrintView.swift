import AppKit
import SwiftUI

/// A day print: the hours across, the day's top apps down, each cell brighter the more
/// minutes that app had in that hour. The top row is the whole day, each hour in the colour
/// of what had most of it; the bottom row marks breaks.
struct DayPrintGrid: View {
    let print: DayPrint
    var cell: CGFloat = 14
    var gap: CGFloat = 3
    var labelWidth: CGFloat = 160
    var fontSize: CGFloat = 12
    /// An empty cell, and the colour of quiet text. The share card passes its own.
    var empty: Color = .primary.opacity(0.07)
    var muted: Color = .secondary

    var body: some View {
        VStack(alignment: .leading, spacing: gap) {
            axis
            row(label: "Whole day", total: print.activeMinutes, emphasized: true,
                help: "All your activity, each hour in the colour of what had most of it") {
                Image(systemName: "sun.max.fill")
                    .font(.system(size: fontSize * 0.9, weight: .semibold))
                    .foregroundStyle(muted)
            } cells: {
                ForEach(0..<DayPrint.hourCount, id: \.self) { column in
                    let minutes = print.minutes[column]
                    square(minutes: minutes, color: print.categories[column]?.color ?? .gray,
                           help: "\(Self.hourName(column)): \(Format.duration(minutes * 60))"
                               + (print.categories[column].map { ", mostly \($0.title.lowercased())" } ?? ""))
                }
            }
            ForEach(print.apps) { app in
                row(label: app.name, total: app.total, emphasized: false, help: app.category.title) {
                    AppIcon(bundleID: app.bundleID, size: fontSize * 1.35)
                } cells: {
                    ForEach(0..<DayPrint.hourCount, id: \.self) { column in
                        square(minutes: app.minutes[column], color: app.category.color,
                               help: "\(app.name), \(Self.hourName(column)): \(Format.duration(app.minutes[column] * 60))")
                    }
                }
            }
            breaksRow
        }
    }

    // MARK: Rows

    private var axis: some View {
        HStack(spacing: gap) {
            Color.clear.frame(width: labelWidth, height: 1)
            ForEach(0..<DayPrint.hourCount, id: \.self) { column in
                let hour = DayPrint.clockHour(ofColumn: column)
                Text(hour.isMultiple(of: 3) ? Self.axisLabel(hour) : "")
                    .font(.system(size: fontSize * 0.8))
                    .foregroundStyle(muted)
                    .fixedSize()
                    .frame(width: cell, alignment: .leading)
            }
        }
        .accessibilityHidden(true)
    }

    private func row<Leading: View, Cells: View>(label: String, total: Double, emphasized: Bool, help: String,
                                                 @ViewBuilder leading: () -> Leading,
                                                 @ViewBuilder cells: () -> Cells) -> some View {
        HStack(spacing: gap) {
            HStack(spacing: 7) {
                leading()
                    .frame(width: fontSize * 1.35, height: fontSize * 1.35)
                Text(label)
                    .font(.system(size: fontSize, weight: emphasized ? .semibold : .medium))
                    .lineLimit(1)
                Spacer(minLength: 6)
                Text(Format.duration(total * 60))
                    .font(.system(size: fontSize * 0.9).monospacedDigit())
                    .foregroundStyle(muted)
                    .lineLimit(1)
            }
            .padding(.trailing, 6)
            .frame(width: labelWidth, alignment: .leading)
            .help(help)
            cells()
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(label), \(Format.duration(total * 60))")
    }

    private var breaksRow: some View {
        HStack(spacing: gap) {
            HStack(spacing: 7) {
                Circle().fill(Theme.calm)
                    .frame(width: fontSize * 0.55, height: fontSize * 0.55)
                    .frame(width: fontSize * 1.35, height: fontSize * 1.35)
                Text("Breaks")
                    .font(.system(size: fontSize, weight: .medium))
                Spacer(minLength: 6)
                Text("\(print.breakCount)")
                    .font(.system(size: fontSize * 0.9).monospacedDigit())
                    .foregroundStyle(muted)
            }
            .padding(.trailing, 6)
            .frame(width: labelWidth, alignment: .leading)
            ForEach(0..<DayPrint.hourCount, id: \.self) { column in
                let count = print.breaks[column]
                Circle()
                    .fill(count > 0 ? Theme.calm : .clear)
                    .frame(width: cell * Self.dotScale(count), height: cell * Self.dotScale(count))
                    .frame(width: cell, height: cell)
                    .help(count > 0 ? "\(Self.hourName(column)): \(count == 1 ? "1 break" : "\(count) breaks")" : "")
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(print.breakCount == 1 ? "1 break" : "\(print.breakCount) breaks")
    }

    private func square(minutes: Double, color: Color, help: String) -> some View {
        let level = DayPrint.level(minutes: minutes)
        let shape = RoundedRectangle(cornerRadius: cell * 0.24, style: .continuous)
        return shape.fill(empty)
            .overlay { if level > 0 { shape.fill(color.opacity(DayPrint.strength[level])) } }
            .frame(width: cell, height: cell)
            .help(level > 0 ? help : "")
    }

    // MARK: Labels

    private static func dotScale(_ count: Int) -> CGFloat {
        switch count {
        case 0: 0
        case 1: 0.42
        case 2: 0.58
        default: 0.74
        }
    }

    /// "6a", or "06" where the clock runs to 24 hours.
    static func axisLabel(_ hour: Int) -> String {
        var components = DateComponents()
        components.hour = hour
        let label = (Calendar.current.date(from: components) ?? .now).formatted(.dateTime.hour(.defaultDigits(amPM: .narrow)))
        return String(label.filter { !$0.isWhitespace })
    }

    /// "9–10 AM" for a column.
    static func hourName(_ column: Int) -> String {
        let hour = DayPrint.clockHour(ofColumn: column)
        var components = DateComponents()
        components.hour = hour
        let start = Calendar.current.date(from: components) ?? .now
        return "\(start.formatted(.dateTime.hour())) – \(start.addingTimeInterval(3600).formatted(.dateTime.hour()))"
    }
}

/// The numbers above a print: time active, the longest focus, breaks and rings.
struct DayPrintStats: View {
    let print: DayPrint
    var valueSize: CGFloat = 20
    var labelSize: CGFloat = 11.5
    var spacing: CGFloat = 32
    /// Off where the time active is already shown large.
    var showsActive = true
    var muted: Color = .secondary

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: spacing) {
            if showsActive {
                stat(Format.duration(print.activeMinutes * 60), "Active")
            }
            stat(Format.duration(print.longestFocus * 60), "Longest focus")
            stat("\(print.breakCount)", print.breakCount == 1 ? "Break" : "Breaks")
            if let rings = print.ringsClosed {
                stat("\(rings) of 3", "Rings closed")
            }
        }
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.system(size: valueSize, weight: .semibold, design: .rounded).monospacedDigit())
            Text(label)
                .font(.system(size: labelSize))
                .foregroundStyle(muted)
        }
        .accessibilityElement(children: .combine)
    }
}

/// "Fewer minutes ▢▢▢▢▢ More · ● Break".
struct DayPrintLegend: View {
    var hue: Color = Color(hex: 0x22C55E)
    var size: CGFloat = 10
    var fontSize: CGFloat = 11
    var empty: Color = .primary.opacity(0.07)
    var muted: Color = .secondary
    var showsBreak = true

    var body: some View {
        HStack(spacing: 5) {
            Text("Fewer minutes")
            ForEach(0..<5, id: \.self) { level in
                let shape = RoundedRectangle(cornerRadius: size * 0.24, style: .continuous)
                shape.fill(empty)
                    .overlay { if level > 0 { shape.fill(hue.opacity(DayPrint.strength[level])) } }
                    .frame(width: size, height: size)
            }
            Text("More")
            if showsBreak {
                Circle().fill(Theme.calm)
                    .frame(width: size * 0.6, height: size * 0.6)
                    .padding(.leading, 12)
                Text("Break")
            }
        }
        .font(.system(size: fontSize))
        .foregroundStyle(muted)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Brighter cells mean more minutes in that hour")
    }
}

/// A print that fills the width it's given: the cells grow or shrink to fit.
struct FittedDayPrint: View {
    let print: DayPrint
    var labelWidth: CGFloat = 192
    var gap: CGFloat = 3

    @State private var width: CGFloat = 0

    private var cell: CGFloat { Self.cell(width: width, labelWidth: labelWidth, gap: gap) }

    /// The largest cell that fits all 24 hours in `width`, beside the labels.
    static func cell(width: CGFloat, labelWidth: CGFloat = 192, gap: CGFloat = 3) -> CGFloat {
        let columns = CGFloat(DayPrint.hourCount)
        return max(9, min(26, ((width - labelWidth - gap * columns) / columns).rounded(.down)))
    }

    var body: some View {
        DayPrintGrid(print: print, cell: cell, gap: gap, labelWidth: labelWidth)
            // The grid is as wide as its cells, so without a minimum of 0 it would hold the page
            // at the width it was last drawn for, and the window could grow but never shrink.
            .frame(minWidth: 0, maxWidth: .infinity, alignment: .leading)
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { width = $0 }
    }
}

// MARK: - Share card

/// The day print made to be shared: the day's numbers over its print.
struct DayPrintCardView: View {
    let print: DayPrint
    let layout: FocusCardLayout
    /// Which day of the collection this is, counting from the first.
    var collectionNumber: Int?

    @Environment(\.colorScheme) private var colorScheme

    private var palette: FocusCardView.Palette { colorScheme == .dark ? .dark : .light }
    private var square: Bool { layout == .square }

    var body: some View {
        ZStack {
            CardBackground(palette: palette)
            VStack(alignment: .leading, spacing: 0) {
                header
                Spacer(minLength: 20)
                if square {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("At my Mac")
                            .font(.system(size: 22, weight: .medium))
                            .foregroundStyle(palette.muted)
                        BigDuration(seconds: print.activeMinutes * 60, size: 120, unitScale: 0.42)
                    }
                    DayPrintStats(print: print, valueSize: 30, labelSize: 17, spacing: 44, showsActive: false, muted: palette.muted)
                        .padding(.top, 22)
                        .padding(.bottom, 52)
                } else {
                    DayPrintStats(print: print, valueSize: 34, labelSize: 16, spacing: 56, muted: palette.muted)
                        .padding(.bottom, 34)
                }
                // The label column is wide enough for "Google Chrome" beside its total.
                DayPrintGrid(print: print, cell: square ? 25 : 30, gap: 4, labelWidth: square ? 236 : 240,
                             fontSize: square ? 18 : 17, empty: palette.track, muted: palette.muted)
                Spacer(minLength: 18)
                footer
            }
            .padding(.horizontal, square ? 72 : 60)
            .padding(.vertical, square ? 68 : 46)
        }
        .frame(width: layout.size.width, height: layout.size.height)
        .foregroundStyle(palette.text)
        .environment(\.colorScheme, colorScheme)
    }

    private var header: some View {
        HStack(spacing: 12) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .interpolation(.high)
                .frame(width: square ? 44 : 40, height: square ? 44 : 40)
            Text("Eyezen")
                .font(.system(size: square ? 24 : 22, weight: .semibold))
                .tracking(-0.3)
            Spacer()
            Text(print.day, format: .dateTime.weekday(.wide).day().month(.wide))
                .font(.system(size: square ? 19 : 18, weight: .medium))
                .foregroundStyle(palette.muted)
        }
    }

    private var footer: some View {
        HStack {
            DayPrintLegend(size: square ? 14 : 13, fontSize: square ? 15 : 14, empty: palette.track, muted: palette.muted)
            Spacer(minLength: 16)
            Text(collectionNumber.map { "Day \($0) of my collection · Eyezen for Mac" } ?? "Eyezen for Mac")
                .font(.system(size: square ? 16 : 15, weight: .medium))
                .foregroundStyle(palette.muted)
        }
    }
}

enum DayPrintCardRenderer {
    static func image(_ print: DayPrint, layout: FocusCardLayout, scheme: ColorScheme, collectionNumber: Int?,
                      scale: CGFloat = 2) -> NSImage? {
        let renderer = ImageRenderer(content: DayPrintCardView(print: print, layout: layout, collectionNumber: collectionNumber)
            .environment(\.colorScheme, scheme))
        renderer.scale = scale
        renderer.proposedSize = ProposedViewSize(layout.size)
        return renderer.nsImage
    }
}

extension AppModel {
    /// Where a day sits in the collection: 1 for the first day collected.
    func collectionNumber(of dayPrint: DayPrint, calendar: Calendar = .current) -> Int? {
        guard dayPrint.isCollected else { return nil }
        var earlier = Set(prints.all.values.filter { $0.isCollected && $0.day < dayPrint.day }.map(\.day))
        // A print runs until 5 am the next morning, so yesterday's may not be saved yet.
        // Count the last two days as they stand, or today's number comes up one short.
        let today = calendar.startOfDay(for: stats.now())
        for offset in 0...1 {
            guard let recent = calendar.date(byAdding: .day, value: -offset, to: today),
                  recent < dayPrint.day, !earlier.contains(recent),
                  self.dayPrint(for: recent, calendar: calendar).isCollected
            else { continue }
            earlier.insert(recent)
        }
        return earlier.count + 1
    }
}
