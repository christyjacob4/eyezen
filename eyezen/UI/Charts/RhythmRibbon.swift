import SwiftUI

/// One day as a strip of dots, each column a slice of time in the colour of what had most of it,
/// with breaks marked above.
struct RhythmRibbon: View {
    let records: [SegmentRecord]
    let breaks: [Date]
    let range: ClosedRange<Date>
    var stripHeight: CGFloat = 28
    var showsHours = true
    var tickColor: Color = Theme.calm
    var trackColor: Color = Theme.unlit
    var labelColor: Color = Theme.quiet
    var labelSize: CGFloat = 10

    private var pitch: CGFloat { Self.pitch(height: stripHeight) }
    private var tickArea: CGFloat { breaks.isEmpty ? 0 : pitch * 1.5 }

    /// Two rows of dots in a slim strip, up to six in a tall one.
    static func pitch(height: CGFloat) -> CGFloat {
        height / CGFloat(min(6, max(2, Int((height / 7).rounded()))))
    }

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
        let blocks = Self.blocks(records, in: range).map { (start: $0.start, end: $0.end, color: Optional($0.category.color)) }
        DotStrip.draw(blocks, in: context, rect: CGRect(x: 0, y: tickArea, width: size.width, height: stripHeight), pitch: pitch,
                      range: range, unlit: trackColor)
        var ticks = Path()
        for time in breaks where range.contains(time) {
            ticks.addDot(CGPoint(x: DotStrip.snap(x(time, width: size.width), width: size.width, pitch: pitch), y: pitch * 0.5), pitch * 0.86)
        }
        context.fill(ticks, with: .color(tickColor))
    }

    private func x(_ date: Date, width: CGFloat) -> CGFloat {
        let span = range.upperBound.timeIntervalSince(range.lowerBound)
        guard span > 0 else { return 0 }
        return CGFloat(date.timeIntervalSince(range.lowerBound) / span) * width
    }

    private var hourLabels: some View {
        GeometryReader { geo in
            let hours = Self.labelHours(in: range, width: geo.size.width, spacing: max(48, labelSize * 5.2))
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
    static func labelHours(in range: ClosedRange<Date>, width: CGFloat, spacing: CGFloat = 48, calendar: Calendar = .current) -> [Date] {
        let span = range.upperBound.timeIntervalSince(range.lowerBound) / 3600
        guard span > 0, width > 0 else { return [] }
        let step = [1, 2, 3, 4, 6].first { width / CGFloat(span / Double($0)) >= spacing } ?? 6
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

/// Time as columns of dots. A column takes the colour of whatever had most of its slice, and
/// slices where nothing happened are small, unlit dots.
enum DotStrip {
    static func columns(_ width: CGFloat, pitch: CGFloat) -> Int { max(1, Int(width / pitch)) }

    /// The middle of the column that `x` falls in.
    static func snap(_ x: CGFloat, width: CGFloat, pitch: CGFloat) -> CGFloat {
        let count = columns(width, pitch: pitch), step = width / CGFloat(count)
        return (CGFloat(min(count - 1, max(0, Int(x / step)))) + 0.5) * step
    }

    /// `blocks` in time order, with a nil colour for time that's drawn quietly.
    static func draw(_ blocks: [(start: Date, end: Date, color: Color?)], in context: GraphicsContext, rect: CGRect, pitch: CGFloat,
                     range: ClosedRange<Date>, unlit: Color) {
        let count = columns(rect.width, pitch: pitch), step = rect.width / CGFloat(count)
        let rows = max(1, Int((rect.height / pitch).rounded()))
        let slice = range.upperBound.timeIntervalSince(range.lowerBound) / Double(count)
        guard slice > 0 else { return }
        var empty = Path()
        for column in 0..<count {
            let from = range.lowerBound.addingTimeInterval(Double(column) * slice), to = from.addingTimeInterval(slice)
            var best: (time: TimeInterval, index: Int)?
            for (index, block) in blocks.enumerated() where block.start < to && block.end > from {
                let time = min(block.end, to).timeIntervalSince(max(block.start, from))
                if time > (best?.time ?? 0) { best = (time, index) }
            }
            let x = rect.minX + (CGFloat(column) + 0.5) * step
            // Under a quarter of the slice isn't enough to light it.
            let block = best.flatMap { $0.time >= slice * 0.25 ? blocks[$0.index] : nil }
            if let block {
                var dots = Path()
                for row in 0..<rows { dots.addDot(CGPoint(x: x, y: rect.minY + (CGFloat(row) + 0.5) * pitch), pitch * (block.color == nil ? 0.5 : 0.86)) }
                context.fill(dots, with: .color(block.color ?? unlit))
            } else {
                for row in 0..<rows { empty.addDot(CGPoint(x: x, y: rect.minY + (CGFloat(row) + 0.5) * pitch), pitch * 0.28) }
            }
        }
        context.fill(empty, with: .color(unlit))
    }
}

/// The categories that appear in a set of records, as a small colour key.
struct CategoryLegend: View {
    let categories: [ActivityCategory]
    var labelColor: Color = Theme.quiet
    var size: CGFloat = 11

    var body: some View {
        HStack(spacing: 12) {
            ForEach(categories) { category in
                HStack(spacing: 5) {
                    Circle()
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
