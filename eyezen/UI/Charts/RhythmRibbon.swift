import SwiftUI

/// One day as a strip: focus coloured by category, breaks as small ticks above it.
struct RhythmRibbon: View {
    let records: [SegmentRecord]
    let breaks: [Date]
    let range: ClosedRange<Date>
    var stripHeight: CGFloat = 28
    var showsHours = true
    var tickColor: Color = Theme.calm
    var trackColor: Color = .primary.opacity(0.06)
    var labelColor: Color = .secondary
    var labelSize: CGFloat = 10

    private var tickArea: CGFloat { breaks.isEmpty ? 0 : max(8, stripHeight * 0.32) }

    var body: some View {
        VStack(spacing: 5) {
            Canvas { context, size in draw(in: &context, size: size) }
                .frame(height: stripHeight + tickArea)
            if showsHours { hourLabels }
        }
        .accessibilityElement()
        .accessibilityLabel("Your day from \(Format.time(range.lowerBound)) to \(Format.time(range.upperBound)), with \(breaks.count) breaks")
    }

    // MARK: Drawing

    private func draw(in context: inout GraphicsContext, size: CGSize) {
        let strip = CGRect(x: 0, y: tickArea, width: size.width, height: stripHeight)
        let radius = min(8, stripHeight / 3)
        let track = Path(roundedRect: strip, cornerRadius: radius, style: .continuous)
        context.fill(track, with: .color(trackColor))

        context.drawLayer { layer in
            layer.clip(to: track)
            for block in Self.blocks(records, in: range) {
                let x0 = x(block.start, width: size.width)
                let x1 = max(x0 + 1.5, x(block.end, width: size.width))
                let rect = CGRect(x: x0, y: strip.minY, width: x1 - x0, height: strip.height)
                layer.fill(Path(rect), with: .linearGradient(
                    Gradient(colors: [block.category.color, block.category.color.opacity(0.78)]),
                    startPoint: CGPoint(x: rect.midX, y: rect.minY), endPoint: CGPoint(x: rect.midX, y: rect.maxY)))
            }
            // A soft highlight along the top edge gives the strip some depth.
            layer.fill(Path(CGRect(x: 0, y: strip.minY, width: size.width, height: strip.height * 0.4)),
                       with: .linearGradient(Gradient(colors: [.white.opacity(0.16), .white.opacity(0)]),
                                             startPoint: CGPoint(x: 0, y: strip.minY),
                                             endPoint: CGPoint(x: 0, y: strip.minY + strip.height * 0.4)))
        }

        for time in breaks where range.contains(time) {
            let cx = x(time, width: size.width)
            let tick = CGRect(x: cx - 1.75, y: 0, width: 3.5, height: tickArea - 3)
            context.fill(Path(roundedRect: tick, cornerRadius: 1.75), with: .color(tickColor))
        }
    }

    private func x(_ date: Date, width: CGFloat) -> CGFloat {
        let span = range.upperBound.timeIntervalSince(range.lowerBound)
        guard span > 0 else { return 0 }
        return CGFloat(date.timeIntervalSince(range.lowerBound) / span) * width
    }

    private var hourLabels: some View {
        GeometryReader { geo in
            let hours = Self.labelHours(in: range, width: geo.size.width)
            ZStack(alignment: .topLeading) {
                ForEach(hours, id: \.self) { date in
                    Text(date, format: .dateTime.hour())
                        .font(.system(size: labelSize, weight: .medium).monospacedDigit())
                        .foregroundStyle(labelColor)
                        .fixedSize()
                        .position(x: min(max(x(date, width: geo.size.width), 14), geo.size.width - 14),
                                  y: labelSize * 0.7)
                }
            }
        }
        .frame(height: labelSize * 1.4)
    }

    // MARK: Layout helpers

    struct Block: Hashable {
        let start: Date
        let end: Date
        let category: ActivityCategory
    }

    /// Segments clipped to the range, with neighbours of the same category merged
    /// across gaps of under a minute so the strip reads as calm blocks.
    static func blocks(_ records: [SegmentRecord], in range: ClosedRange<Date>) -> [Block] {
        var result: [Block] = []
        for record in records.sorted(by: { $0.start < $1.start }) {
            let start = max(record.start, range.lowerBound)
            let end = min(record.end, range.upperBound)
            guard end > start else { continue }
            if let last = result.last, last.category == record.category, start.timeIntervalSince(last.end) < 60 {
                result[result.count - 1] = Block(start: last.start, end: max(last.end, end), category: last.category)
            } else {
                result.append(Block(start: start, end: end, category: record.category))
            }
        }
        return result
    }

    /// Whole hours to label, spaced so they don't collide.
    static func labelHours(in range: ClosedRange<Date>, width: CGFloat, calendar: Calendar = .current) -> [Date] {
        let span = range.upperBound.timeIntervalSince(range.lowerBound) / 3600
        guard span > 0, width > 0 else { return [] }
        let step = [1, 2, 3, 4, 6].first { width / CGFloat(span / Double($0)) >= 48 } ?? 6
        var hours: [Date] = []
        var cursor = calendar.dateInterval(of: .hour, for: range.lowerBound)?.start ?? range.lowerBound
        if cursor < range.lowerBound { cursor = cursor.addingTimeInterval(3600) }
        while cursor <= range.upperBound {
            if calendar.component(.hour, from: cursor) % step == 0 { hours.append(cursor) }
            cursor = cursor.addingTimeInterval(3600)
        }
        return hours
    }

    /// The span to draw for a day: at least 9:00–18:00, widened to cover all activity,
    /// and up to now for today.
    static func dayRange(for day: Date, records: [SegmentRecord], breaks: [Date],
                         now: Date = .now, calendar: Calendar = .current) -> ClosedRange<Date> {
        let start = calendar.startOfDay(for: day)
        let nine = start.addingTimeInterval(9 * 3600)
        let six = start.addingTimeInterval(18 * 3600)
        let first = (records.map(\.start) + breaks).min() ?? nine
        var last = (records.map(\.end) + breaks).max() ?? six
        if calendar.isDate(day, inSameDayAs: now) { last = max(last, min(now, start.addingTimeInterval(86_399))) }
        func hourStart(_ date: Date) -> Date { calendar.dateInterval(of: .hour, for: date)?.start ?? date }
        let lower = hourStart(min(first, nine))
        let end = max(last, six)
        let upper = min(hourStart(end) == end ? end : hourStart(end).addingTimeInterval(3600),
                        start.addingTimeInterval(86_400))
        return lower...max(upper, lower.addingTimeInterval(3600))
    }
}

/// The categories that appear in a set of records, as a small colour key.
struct CategoryLegend: View {
    let categories: [ActivityCategory]
    var labelColor: Color = .secondary
    var size: CGFloat = 11

    var body: some View {
        HStack(spacing: 12) {
            ForEach(categories) { category in
                HStack(spacing: 5) {
                    RoundedRectangle(cornerRadius: 2, style: .continuous)
                        .fill(category.color)
                        .frame(width: size * 0.75, height: size * 0.75)
                    Text(category.title)
                        .font(.system(size: size))
                        .foregroundStyle(labelColor)
                }
            }
        }
    }

    /// Categories by time spent, longest first.
    static func categories(in records: [SegmentRecord], limit: Int = 6) -> [ActivityCategory] {
        var totals: [ActivityCategory: TimeInterval] = [:]
        for record in records { totals[record.category, default: 0] += record.duration }
        return totals.sorted { $0.value > $1.value }.prefix(limit).map(\.key)
    }
}
