import SwiftUI

/// Months of focus at a glance, one dot per day: the bigger the dot, the longer the focus.
struct FocusHeatmap: View {
    /// Focus seconds keyed by the start of each day.
    let focusByDay: [Date: TimeInterval]
    var endDate: Date = .now
    /// Fits as many weeks as the width allows, up to this many.
    var maxWeeks = 52
    var cell: CGFloat = 12
    var gap: CGFloat = 3
    var showsLegend = true
    var labelColor: Color = Theme.quiet
    var calendar: Calendar = .mondayFirst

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
            let centre = CGPoint(x: rect.midX, y: rect.midY)
            var dot = Path()
            dot.addDot(centre, (cell + gap) * DotScale.size(level) * 0.94)
            context.fill(dot, with: .color(level == 0 ? Theme.unlit : day == today ? Paint.sun : Paint.leaf))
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
                Circle()
                    .fill(level == 0 ? Theme.unlit : Paint.leaf)
                    .frame(width: 13 * DotScale.size(level), height: 13 * DotScale.size(level))
                    .frame(width: 13, height: 13)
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

/// A 0–100 score as a ring of dots with the number in the middle.
struct ScoreRing: View {
    let value: Double
    var label: String = "score"
    var lineWidth: CGFloat = 9
    var numberSize: CGFloat = 26
    var trackColor: Color = Theme.unlit
    var labelColor: Color = Theme.quiet

    var body: some View {
        let clamped = min(1, max(0, value))
        ZStack {
            ProgressRing(progress: clamped, lineWidth: lineWidth, tint: Paint.leaf, track: trackColor)
            VStack(spacing: 0) {
                Text("\(Int((clamped * 100).rounded()))")
                    .font(.display(numberSize * 1.1))
                    .monospacedDigit()
                Text(label)
                    .font(.system(size: max(9, numberSize * 0.34)))
                    .foregroundStyle(labelColor)
            }
        }
        .accessibilityElement()
        .accessibilityLabel("\(label): \(Int((clamped * 100).rounded())) out of 100")
    }
}
