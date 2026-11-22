import SwiftUI

/// Months of focus at a glance, one square per day, like a contribution graph.
struct FocusHeatmap: View {
    /// Focus seconds keyed by the start of each day.
    let focusByDay: [Date: TimeInterval]
    var endDate: Date = .now
    /// Fits as many weeks as the width allows, up to this many.
    var maxWeeks = 52
    var cell: CGFloat = 12
    var gap: CGFloat = 3
    var showsLegend = true
    var labelColor: Color = .secondary
    var calendar: Calendar = .mondayFirst

    @Environment(\.colorScheme) private var colorScheme

    private let labelWidth: CGFloat = 26

    var body: some View {
        GeometryReader { geo in
            let weeks = max(4, min(maxWeeks, Int((geo.size.width - labelWidth + gap) / (cell + gap))))
            let start = Self.gridStart(endDate: endDate, weeks: weeks, calendar: calendar)
            VStack(alignment: .leading, spacing: 6) {
                monthLabels(start: start, weeks: weeks)
                    .padding(.leading, labelWidth)
                HStack(alignment: .top, spacing: 0) {
                    weekdayLabels
                    Canvas { context, _ in draw(in: &context, start: start, weeks: weeks) }
                        .frame(width: CGFloat(weeks) * (cell + gap) - gap, height: 7 * (cell + gap) - gap)
                }
                if showsLegend { legend.padding(.leading, labelWidth) }
            }
        }
        .frame(height: 7 * (cell + gap) - gap + 18 + (showsLegend ? 24 : 0))
        .accessibilityElement()
        .accessibilityLabel("Focus heatmap")
    }

    private func draw(in context: inout GraphicsContext, start: Date, weeks: Int) {
        let today = calendar.startOfDay(for: endDate)
        for index in 0..<(weeks * 7) {
            guard let day = calendar.date(byAdding: .day, value: index, to: start), day <= today else { continue }
            let rect = CGRect(x: CGFloat(index / 7) * (cell + gap), y: CGFloat(index % 7) * (cell + gap),
                              width: cell, height: cell)
            let level = Self.level(focusByDay[calendar.startOfDay(for: day)] ?? 0)
            context.fill(Path(roundedRect: rect, cornerRadius: cell * 0.28, style: .continuous),
                         with: .color(Self.color(level: level, scheme: colorScheme)))
            if day == today {
                context.stroke(Path(roundedRect: rect.insetBy(dx: -1.5, dy: -1.5), cornerRadius: cell * 0.36, style: .continuous),
                               with: .color(Self.color(level: 4, scheme: colorScheme).opacity(0.9)), lineWidth: 1.2)
            }
        }
    }

    private func monthLabels(start: Date, weeks: Int) -> some View {
        let marks: [(Int, Date)] = (0..<weeks).compactMap { week in
            guard let monday = calendar.date(byAdding: .weekOfYear, value: week, to: start) else { return nil }
            let previous = calendar.date(byAdding: .weekOfYear, value: -1, to: monday)
            let isNewMonth = week == 0 ? calendar.component(.day, from: monday) <= 7
                : calendar.component(.month, from: monday) != calendar.component(.month, from: previous ?? monday)
            return isNewMonth ? (week, monday) : nil
        }
        return ZStack(alignment: .leading) {
            ForEach(marks, id: \.0) { week, date in
                Text(date, format: .dateTime.month(.abbreviated))
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(labelColor)
                    .fixedSize()
                    .offset(x: CGFloat(week) * (cell + gap))
            }
        }
        .frame(height: 12, alignment: .leading)
    }

    private var weekdayLabels: some View {
        VStack(alignment: .leading, spacing: gap) {
            ForEach(0..<7, id: \.self) { row in
                Text(row % 2 == 0 ? Self.weekdaySymbol(row, calendar: calendar) : "")
                    .font(.system(size: 9.5, weight: .medium))
                    .foregroundStyle(labelColor)
                    .frame(width: labelWidth, height: cell, alignment: .leading)
            }
        }
    }

    private var legend: some View {
        HStack(spacing: 4) {
            Text("Less").font(.system(size: 10)).foregroundStyle(labelColor)
            ForEach(0..<5, id: \.self) { level in
                RoundedRectangle(cornerRadius: 2.5, style: .continuous)
                    .fill(Self.color(level: level, scheme: colorScheme))
                    .frame(width: 10, height: 10)
            }
            Text("More").font(.system(size: 10)).foregroundStyle(labelColor)
        }
        .frame(height: 18)
    }

    // MARK: Scale

    /// 0: none, 1: under 1 h, 2: 1–3 h, 3: 3–5 h, 4: 5 h or more.
    static func level(_ seconds: TimeInterval) -> Int {
        switch seconds {
        case ..<60: 0
        case ..<3600: 1
        case ..<(3 * 3600): 2
        case ..<(5 * 3600): 3
        default: 4
        }
    }

    static func color(level: Int, scheme: ColorScheme) -> Color {
        let dark: [UInt] = [0x16241D, 0x14532D, 0x15803D, 0x22C55E, 0x4ADE80]
        let light: [UInt] = [0xEAF2ED, 0xBBF7D0, 0x4ADE80, 0x16A34A, 0x166534]
        let ramp = scheme == .dark ? dark : light
        return Color(hex: ramp[min(max(level, 0), 4)])
    }

    /// The Monday that starts the first column.
    static func gridStart(endDate: Date, weeks: Int, calendar: Calendar = .mondayFirst) -> Date {
        let thisWeek = calendar.dateInterval(of: .weekOfYear, for: endDate)?.start ?? calendar.startOfDay(for: endDate)
        return calendar.date(byAdding: .weekOfYear, value: -(weeks - 1), to: thisWeek) ?? thisWeek
    }

    private static func weekdaySymbol(_ row: Int, calendar: Calendar) -> String {
        // Row 0 is Monday.
        let symbols = calendar.shortWeekdaySymbols
        return symbols[(row + 1) % 7]
    }
}

extension Calendar {
    /// The current calendar, but with weeks starting on Monday.
    static var mondayFirst: Calendar {
        var calendar = Calendar.current
        calendar.firstWeekday = 2
        return calendar
    }
}

/// A 0–100 score as a gradient ring with the number in the middle.
struct ScoreRing: View {
    let value: Double
    var label: String = "score"
    var lineWidth: CGFloat = 9
    var numberSize: CGFloat = 26
    var trackColor: Color = .primary.opacity(0.08)
    var labelColor: Color = .secondary

    var body: some View {
        let clamped = min(1, max(0, value))
        ZStack {
            Circle().stroke(trackColor, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: max(0.001, clamped))
                .stroke(AngularGradient(colors: [Color(hex: 0x22C55E), Color(hex: 0x5EEAD4), Color(hex: 0x22C55E)],
                                        center: .center),
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            VStack(spacing: 0) {
                Text("\(Int((clamped * 100).rounded()))")
                    .font(.system(size: numberSize, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                Text(label)
                    .font(.system(size: max(9, numberSize * 0.36), weight: .medium))
                    .foregroundStyle(labelColor)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("\(label): \(Int((clamped * 100).rounded())) out of 100")
    }
}
