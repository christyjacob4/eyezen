import SwiftUI

/// One insight on a flat block of colour: a title, a big value, a tiny chart in dots and a line
/// of context.
struct InsightCard: View {
    let insight: DayInsight
    /// Its place in the grid, which decides its colour.
    let index: Int

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(insight.title)
                .font(.system(size: 12.5))
                .foregroundStyle(.soft)
            Text(insight.value)
                .title(32)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.top, 4)
            visual
                .frame(height: 34)
                .padding(.vertical, 10)
            Text(insight.detail)
                .font(.system(size: 12))
                .foregroundStyle(.soft)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .block(Self.paint(at: index), padding: 15)
    }

    private var tint: Color { Paint.ink }

    /// Blue, green, yellow across each row, whichever insights a day has.
    static func paint(at index: Int) -> Color {
        [Paint.sky, Paint.leaf, Paint.sun, Paint.pale, Paint.leaf, Paint.sun][index % 6]
    }

    @ViewBuilder
    private var visual: some View {
        let series = insight.series
        switch insight.kind {
        case .peakHour, .switches, .topApp, .mostChecked, .firstThing:
            let hours = DayInsights.hoursShown(series)
            MiniBars(values: Array(series[hours]), highlight: insight.highlight.map { $0 - hours.lowerBound }, tint: tint)
        case .deepWork:
            MiniBars(values: series, highlightWhere: { $0 >= DayInsights.deepWorkThreshold / 60 }, tint: tint)
        case .longestRun, .timeAway, .barelyUsed:
            MiniBars(values: series, highlight: insight.highlight ?? series.indices.max { series[$0] < series[$1] }, tint: tint)
        case .breaks, .distraction:
            SplitBar(fraction: series.count == 2 && series.reduce(0, +) > 0 ? series[0] / series.reduce(0, +) : 0, tint: tint)
        case .trend:
            CompareBars(average: series.first ?? 0, today: series.last ?? 0, tint: tint)
        }
    }
}

/// Today against the average, as two rows of dots.
struct CompareBars: View {
    let average: Double
    let today: Double
    var tint: Color

    var body: some View {
        let top = max(average, today, 1)
        VStack(alignment: .leading, spacing: 6) {
            DotBar(fraction: average / top, tint: tint.opacity(0.4), unlit: tint.opacity(0.2), height: 7)
            DotBar(fraction: today / top, tint: tint, unlit: tint.opacity(0.2), height: 7)
        }
        .frame(maxHeight: .infinity)
    }
}

/// Columns of dots, a dot for each step up, with some columns emphasised.
struct MiniBars: View {
    let values: [Double]
    var highlight: Int? = nil
    var highlightWhere: ((Double) -> Bool)? = nil
    var tint: Color

    var body: some View {
        Canvas { context, size in
            guard !values.isEmpty else { return }
            let top = max(values.max() ?? 1, 1)
            let step = min(size.width / CGFloat(values.count), 13)
            let pitch = min(step, size.height / 4)
            let rows = max(1, Int(size.height / pitch))
            var bold = Path(), quiet = Path(), base = Path()
            for (index, value) in values.enumerated() {
                let x = (CGFloat(index) + 0.5) * step
                let filled = value > 0 ? max(1, Int((value / top * Double(rows)).rounded())) : 0
                let emphasised = index == highlight || (highlightWhere?(value) ?? false)
                for row in 0..<max(1, filled) {
                    let centre = CGPoint(x: x, y: size.height - (CGFloat(row) + 0.5) * pitch)
                    if filled == 0 { base.addDot(centre, pitch * 0.3) }
                    else if emphasised { bold.addDot(centre, pitch * 0.84) }
                    else { quiet.addDot(centre, pitch * 0.84) }
                }
            }
            context.fill(base, with: .color(tint.opacity(0.35)))
            context.fill(quiet, with: .color(tint.opacity(0.34)))
            context.fill(bold, with: .color(tint))
        }
        .accessibilityHidden(true)
    }
}

/// Taken versus missed, in dots.
struct SplitBar: View {
    let fraction: Double
    var tint: Color

    var body: some View {
        DotBar(fraction: fraction, tint: tint, unlit: tint.opacity(0.35), height: 8)
            .frame(maxHeight: .infinity)
    }
}
