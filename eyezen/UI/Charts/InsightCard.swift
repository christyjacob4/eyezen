import SwiftUI

/// One insight: a title, a big value, a line of context and a tiny chart.
struct InsightCard: View {
    let insight: DayInsight

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Image(systemName: insight.symbol)
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 22, height: 22)
                    .background(tint.opacity(0.15), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                Text(insight.title)
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(.secondary)
                Spacer(minLength: 0)
            }
            Text(insight.value)
                .font(.system(size: 22, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .foregroundStyle(insight.kind == .trend ? tint : .primary)
            visual
                .frame(height: 18)
            Text(insight.detail)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .card(padding: 14)
    }

    var tint: Color { Self.tint(for: insight) }

    static func tint(for insight: DayInsight) -> Color {
        switch insight.kind {
        case .peakHour: Color(hex: 0xF59E0B)
        case .longestRun: Theme.accent
        case .deepWork: Color(hex: 0x8B5CF6)
        case .breaks: Theme.calm
        case .trend: insight.isPositive == false ? Color(hex: 0xF97316) : Theme.accent
        case .claude: Color(hex: 0xE07A5F)
        case .distraction: Color(hex: 0xEF4444)
        case .switches: Color(hex: 0x3B82F6)
        }
    }

    @ViewBuilder
    private var visual: some View {
        let series = insight.series
        switch insight.kind {
        case .peakHour, .switches:
            // Working hours only, 6:00 to 22:00.
            MiniBars(values: Array(series.dropFirst(6).prefix(16)), highlight: insight.highlight.map { $0 - 6 }, tint: tint)
        case .deepWork:
            MiniBars(values: series, highlightWhere: { $0 >= DayInsights.deepWorkThreshold / 60 }, tint: tint)
        case .longestRun, .claude:
            MiniBars(values: series, highlight: insight.highlight ?? series.indices.max { series[$0] < series[$1] }, tint: tint)
        case .breaks, .distraction:
            SplitBar(fraction: series.count == 2 && series.reduce(0, +) > 0 ? series[0] / series.reduce(0, +) : 0, tint: tint)
        case .trend:
            CompareBars(average: series.first ?? 0, today: series.last ?? 0, tint: tint)
        }
    }
}

/// Today against the average, as two thin bars.
struct CompareBars: View {
    let average: Double
    let today: Double
    var tint: Color

    var body: some View {
        let top = max(average, today, 1)
        GeometryReader { geo in
            VStack(alignment: .leading, spacing: 4) {
                Capsule().fill(Color.primary.opacity(0.18))
                    .frame(width: max(6, geo.size.width * average / top), height: 6)
                Capsule().fill(tint)
                    .frame(width: max(6, geo.size.width * today / top), height: 6)
            }
            .frame(maxHeight: .infinity, alignment: .center)
        }
    }
}

/// A row of tiny bars, with some emphasised.
struct MiniBars: View {
    let values: [Double]
    var highlight: Int? = nil
    var highlightWhere: ((Double) -> Bool)? = nil
    var tint: Color

    var body: some View {
        Canvas { context, size in
            guard !values.isEmpty else { return }
            let top = max(values.max() ?? 1, 1)
            let gap: CGFloat = 2
            let width = max(1.5, (size.width - gap * CGFloat(values.count - 1)) / CGFloat(values.count))
            for (index, value) in values.enumerated() {
                let height = max(2, CGFloat(value / top) * size.height)
                let rect = CGRect(x: CGFloat(index) * (width + gap), y: size.height - height, width: width, height: height)
                let emphasised = index == highlight || (highlightWhere?(value) ?? false)
                context.fill(Path(roundedRect: rect, cornerRadius: min(2, width / 2)),
                             with: .color(emphasised ? tint : tint.opacity(0.28)))
            }
        }
    }
}

/// A two-part bar: taken versus missed.
struct SplitBar: View {
    let fraction: Double
    var tint: Color

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(tint.opacity(0.18))
                Capsule().fill(tint).frame(width: max(6, geo.size.width * min(1, max(0, fraction))))
            }
        }
        .frame(height: 8)
        .frame(maxHeight: .infinity, alignment: .center)
    }
}
