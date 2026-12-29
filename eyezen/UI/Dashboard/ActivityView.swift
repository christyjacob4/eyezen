import SwiftUI

/// Activity: the shape of the day as a ribbon you can explore, where the time went by
/// category, and a timeline of readable stretches grouped by hour.
struct ActivityView: View {
    let day: Date

    @Environment(AppModel.self) private var model
    @State private var summary: ActivitySummary = .empty
    @State private var timeline: ActivityTimeline = .empty
    @State private var breaks: [Date] = []
    @State private var longestFocus: TimeInterval = 0
    @State private var search = ""
    @State private var category: ActivityCategory?
    @State private var expanded: Set<String> = []

    var body: some View {
        DashboardPage(title: "Activity", subtitle: day.formatted(.dateTime.weekday(.wide).day().month(.wide))) {
            ProLocked(feature: .activityInsights) {
                if summary.total > 0 {
                    ScrollViewReader { proxy in
                        VStack(alignment: .leading, spacing: 16) {
                            ActivityOverview(summary: summary, timeline: timeline, breaks: breaks, longestFocus: longestFocus,
                                             category: $category) { hour in
                                withAnimation(.smooth) { proxy.scrollTo(hour, anchor: .top) }
                            }
                            timelineCard
                        }
                    }
                } else {
                    EmptyHint(symbol: "chart.bar.xaxis", title: "Nothing recorded on this day",
                              message: "Apps and sites you use show up here as you work.")
                        .padding(.vertical, 40)
                        .card(padding: 16)
                }
            }
        }
        .searchable(text: $search, placement: .toolbar, prompt: "Search apps, sites, titles")
        .task(id: "\(day.timeIntervalSince1970)-\(model.tracker.revision)") {
            while !Task.isCancelled {
                let records = model.tracker.records(on: day)
                summary = ActivitySummary.make(from: records)
                timeline = ActivityTimeline.make(records)
                longestFocus = model.focusRuns(on: day).max() ?? 0
                breaks = model.stats.sessions(on: day)
                    .filter { $0.type != "focus" && ($0.outcome == "completed" || $0.outcome == "natural") }
                    .map(\.startTime)
                try? await Task.sleep(for: .seconds(30))
            }
        }
    }

    // MARK: Timeline

    private var timelineCard: some View {
        let items = timeline.filtered(category: category, search: search)
        let hours = ActivityTimeline.hours(items)
        let longest = max(60, items.map(\.duration).max() ?? 60)
        let stretches = items.count(where: { if case .stretch = $0 { true } else { false } })
        return VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline) {
                Text("Timeline").font(.system(size: 15, weight: .semibold))
                Spacer()
                Text(countLine(stretches: stretches, filtering: category != nil || !search.isEmpty))
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
            if items.isEmpty {
                EmptyHint(symbol: "magnifyingglass", title: search.isEmpty ? "Nothing in this category" : "No matches",
                          message: search.isEmpty ? nil : "Nothing on this day matches \u{201C}\(search)\u{201D}.")
                    .padding(.vertical, 20)
            } else {
                LazyVStack(alignment: .leading, spacing: 0) {
                    ForEach(hours) { hour in
                        HourHeader(start: hour.start, slices: hourSlices(hour.start))
                            .id(hour.start)
                        ForEach(hour.items) { item in
                            switch item {
                            case .stretch(let stretch):
                                StretchRow(stretch: stretch, longest: longest, expanded: binding(for: item.id))
                            case .switches(let switches):
                                SwitchesRow(switches: switches, expanded: binding(for: item.id))
                            }
                        }
                    }
                }
            }
        }
        .card(padding: 18)
    }

    private func countLine(stretches: Int, filtering: Bool) -> String {
        let main = stretches == 1 ? "1 stretch" : "\(stretches) stretches"
        if filtering { return main }
        let folded = timeline.foldedCount
        return folded > 0 ? "\(main), \(folded) quick switches folded in" : main
    }

    /// The hour's time by category, for its header.
    private func hourSlices(_ start: Date) -> [(ActivityCategory, TimeInterval)] {
        let hour = Calendar.current.component(.hour, from: start)
        return summary.hours.filter { $0.hour == hour }
            .sorted { $0.duration > $1.duration }
            .map { ($0.category, $0.duration) }
    }

    private func binding(for id: String) -> Binding<Bool> {
        Binding(get: { expanded.contains(id) }, set: { open in
            withAnimation(.smooth(duration: 0.25)) {
                if open { expanded.insert(id) } else { expanded.remove(id) }
            }
        })
    }
}

// MARK: - Overview

/// The top of the page: the day's totals, the ribbon, and the categories, which also filter.
private struct ActivityOverview: View {
    let summary: ActivitySummary
    let timeline: ActivityTimeline
    let breaks: [Date]
    let longestFocus: TimeInterval
    @Binding var category: ActivityCategory?
    let pickHour: (Date) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .lastTextBaseline, spacing: 28) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(Format.duration(summary.total))
                        .font(.system(size: 34, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                    if let first = summary.firstActivity, let last = summary.lastActivity {
                        Text("active, from \(Format.time(first)) to \(Format.time(last))")
                            .font(.system(size: 12.5))
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer(minLength: 12)
                Stat(value: "\(breaks.count)", label: breaks.count == 1 ? "break" : "breaks")
                Stat(value: "\(timeline.stretchCount)", label: timeline.stretchCount == 1 ? "stretch" : "stretches")
                if longestFocus >= 60 {
                    Stat(value: Format.duration(longestFocus), label: "longest focus")
                }
            }

            DayRibbon(breaks: breaks, range: Self.range(of: summary),
                      highlight: category, timeline: timeline, pickHour: pickHour)

            Divider()

            CategoryBreakdown(categories: summary.categories, total: summary.total, selection: $category)
        }
        .card(padding: 20)
    }

    /// From the hour of the first activity to the end of the hour of the last, at least two hours.
    static func range(of summary: ActivitySummary, calendar: Calendar = .current) -> ClosedRange<Date> {
        guard let first = summary.firstActivity, let last = summary.lastActivity else { return Date.now...Date.now }
        let lower = calendar.dateInterval(of: .hour, for: first)?.start ?? first
        let lastHour = calendar.dateInterval(of: .hour, for: last)
        var upper = lastHour?.start == last ? last : (lastHour?.end ?? last)
        upper = max(upper, lower.addingTimeInterval(2 * 3600))
        return lower...upper
    }
}

private struct Stat: View {
    let value: String
    let label: String

    var body: some View {
        VStack(alignment: .trailing, spacing: 2) {
            Text(value)
                .font(.system(size: 17, weight: .semibold, design: .rounded))
                .monospacedDigit()
            Text(label)
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)
                .lineLimit(1)
        }
    }
}

// MARK: - Day ribbon

/// The day as one strip of category colour, drawn from the same stretches as the timeline
/// so it reads calmly, with quick switches in grey and breaks marked above. Hovering shows
/// what was happening; clicking jumps the timeline to that hour.
private struct DayRibbon: View {
    let breaks: [Date]
    let range: ClosedRange<Date>
    let highlight: ActivityCategory?
    let timeline: ActivityTimeline
    let pickHour: (Date) -> Void

    @State private var hoverX: CGFloat?

    private let labelRow: CGFloat = 26
    private let tickArea: CGFloat = 9
    private let strip: CGFloat = 40

    var body: some View {
        VStack(spacing: 6) {
            GeometryReader { geo in
                let width = geo.size.width
                ZStack(alignment: .topLeading) {
                    Canvas { context, size in draw(in: &context, size: size) }
                    if let hoverX {
                        hover(at: hoverX, width: width)
                    } else {
                        Text("Hover over the day to see what you were doing, or click to jump to that hour.")
                            .font(.system(size: 11))
                            .foregroundStyle(.tertiary)
                            .padding(.top, 5)
                            .allowsHitTesting(false)
                    }
                }
                .contentShape(Rectangle())
                .onContinuousHover { phase in
                    switch phase {
                    case .active(let point): hoverX = min(max(0, point.x), width)
                    case .ended: hoverX = nil
                    }
                }
                .onTapGesture(coordinateSpace: .local) { point in
                    let time = date(at: point.x, width: width)
                    pickHour(Calendar.current.dateInterval(of: .hour, for: time)?.start ?? time)
                }
            }
            .frame(height: labelRow + tickArea + strip)

            hourLabels
        }
        .accessibilityElement()
        .accessibilityLabel("Your day from \(Format.time(range.lowerBound)) to \(Format.time(range.upperBound)), with \(breaks.count) breaks")
        .accessibilityHint("Hover to see what you were doing, click to jump to that hour")
    }

    private func stripRect(_ width: CGFloat) -> CGRect {
        CGRect(x: 0, y: labelRow + tickArea, width: width, height: strip)
    }

    private func draw(in context: inout GraphicsContext, size: CGSize) {
        let rect = stripRect(size.width)
        let track = Path(roundedRect: rect, cornerRadius: 10, style: .continuous)
        context.fill(track, with: .color(.primary.opacity(0.06)))

        context.drawLayer { layer in
            layer.clip(to: track)
            for block in blocks {
                let x0 = x(block.start, width: size.width)
                let x1 = max(x0 + 1.5, x(block.end, width: size.width))
                let bar = CGRect(x: x0, y: rect.minY, width: x1 - x0, height: rect.height)
                guard let category = block.category else {
                    layer.fill(Path(bar), with: .color(.primary.opacity(highlight == nil ? 0.16 : 0.08)))
                    continue
                }
                let dimmed = highlight != nil && highlight != category
                let color = category.color.opacity(dimmed ? 0.18 : 1)
                layer.fill(Path(bar), with: .linearGradient(
                    Gradient(colors: [color, color.opacity(dimmed ? 1 : 0.8)]),
                    startPoint: CGPoint(x: bar.midX, y: bar.minY), endPoint: CGPoint(x: bar.midX, y: bar.maxY)))
            }
            layer.fill(Path(CGRect(x: 0, y: rect.minY, width: size.width, height: rect.height * 0.4)),
                       with: .linearGradient(Gradient(colors: [.white.opacity(0.16), .white.opacity(0)]),
                                             startPoint: CGPoint(x: 0, y: rect.minY),
                                             endPoint: CGPoint(x: 0, y: rect.minY + rect.height * 0.4)))
        }

        for time in breaks where range.contains(time) {
            let bx = x(time, width: size.width)
            let tick = CGRect(x: bx - 1.75, y: labelRow, width: 3.5, height: tickArea - 3)
            context.fill(Path(roundedRect: tick, cornerRadius: 1.75), with: .color(Theme.calm))
        }
    }

    /// A hairline at the pointer and, above it, what was happening then.
    @ViewBuilder
    private func hover(at px: CGFloat, width: CGFloat) -> some View {
        let time = date(at: px, width: width)
        let rect = stripRect(width)
        Rectangle()
            .fill(.primary.opacity(0.75))
            .frame(width: 1.5, height: rect.height + 6)
            .offset(x: px - 0.75, y: rect.minY - 3)
            .allowsHitTesting(false)
        HoverLabel(time: time, item: timeline.item(at: time))
            .fixedSize()
            .alignmentGuide(.leading) { d in -min(max(px - d.width / 2, 0), width - d.width) }
            .allowsHitTesting(false)
    }

    /// Stretches in their category's colour and quick switches in grey (nil), with
    /// neighbours of the same kind joined across short gaps.
    private var blocks: [(start: Date, end: Date, category: ActivityCategory?)] {
        var result: [(start: Date, end: Date, category: ActivityCategory?)] = []
        for item in timeline.items {
            let category: ActivityCategory? = if case .stretch(let stretch) = item { stretch.category } else { nil }
            if let last = result.last, last.category == category, item.start.timeIntervalSince(last.end) < 90 {
                result[result.count - 1].end = max(last.end, item.end)
            } else {
                result.append((item.start, item.end, category))
            }
        }
        return result
    }

    private var hourLabels: some View {
        GeometryReader { geo in
            let labels = RhythmRibbon.labelHours(in: range, width: geo.size.width)
            ZStack(alignment: .topLeading) {
                ForEach(labels, id: \.self) { date in
                    Text(date, format: .dateTime.hour())
                        .font(.system(size: 10.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(.secondary)
                        .fixedSize()
                        .position(x: min(max(x(date, width: geo.size.width), 16), geo.size.width - 16), y: 7)
                }
            }
        }
        .frame(height: 14)
    }

    private func x(_ date: Date, width: CGFloat) -> CGFloat {
        let span = range.upperBound.timeIntervalSince(range.lowerBound)
        guard span > 0 else { return 0 }
        return CGFloat(date.timeIntervalSince(range.lowerBound) / span) * width
    }

    private func date(at x: CGFloat, width: CGFloat) -> Date {
        let span = range.upperBound.timeIntervalSince(range.lowerBound)
        return range.lowerBound.addingTimeInterval(span * Double(min(max(0, x / max(width, 1)), 1)))
    }
}

/// "11:42 PM  Ghostty · eyezen".
private struct HoverLabel: View {
    let time: Date
    let item: ActivityTimeline.Item?

    var body: some View {
        HStack(spacing: 6) {
            Text(Format.time(time))
                .font(.system(size: 11, weight: .semibold).monospacedDigit())
            switch item {
            case .stretch(let stretch):
                Circle().fill(stretch.category.color).frame(width: 7, height: 7)
                Text(StretchText.headline(stretch)).font(.system(size: 11))
            case .switches(let switches):
                Image(systemName: "arrow.left.arrow.right").font(.system(size: 9, weight: .semibold))
                Text("\(switches.entries.count) quick switches").font(.system(size: 11))
            case nil:
                Text("Away").font(.system(size: 11)).foregroundStyle(.secondary)
            }
        }
        .lineLimit(1)
        .padding(.horizontal, 9)
        .padding(.vertical, 4)
        .background(.regularMaterial, in: Capsule())
        .overlay(Capsule().strokeBorder(Theme.cardStroke))
        .shadow(color: .black.opacity(0.08), radius: 4, y: 2)
    }
}

// MARK: - Categories

/// Where the time went: one proportional bar, and a chip per category that filters the page.
private struct CategoryBreakdown: View {
    let categories: [ActivitySummary.CategoryUsage]
    let total: TimeInterval
    @Binding var selection: ActivityCategory?

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            GeometryReader { geo in
                let gap: CGFloat = 2
                let usable = geo.size.width - gap * CGFloat(max(0, categories.count - 1))
                HStack(spacing: gap) {
                    ForEach(categories) { usage in
                        Rectangle()
                            .fill(usage.category.color)
                            .opacity(selection == nil || selection == usage.category ? 1 : 0.22)
                            .frame(width: max(2, usable * usage.duration / max(total, 1)))
                    }
                }
                .clipShape(Capsule())
            }
            .frame(height: 10)
            .accessibilityHidden(true)

            FlowLayout(spacing: 6) {
                ForEach(categories) { usage in
                    chip(usage)
                }
            }

            HStack(spacing: 6) {
                Image(systemName: "cursorarrow.click.2").font(.system(size: 10))
                Text("Something in the wrong place? Right-click it in the timeline to choose its category.")
            }
            .font(.system(size: 11))
            .foregroundStyle(.tertiary)
        }
    }

    private func chip(_ usage: ActivitySummary.CategoryUsage) -> some View {
        let selected = selection == usage.category
        let dimmed = selection != nil && !selected
        return Button {
            withAnimation(.smooth(duration: 0.25)) { selection = selected ? nil : usage.category }
        } label: {
            HStack(spacing: 6) {
                Circle().fill(usage.category.color).frame(width: 8, height: 8)
                Text(usage.category.title).font(.system(size: 12, weight: .medium))
                Text(Format.duration(usage.duration))
                    .font(.system(size: 12).monospacedDigit())
                    .foregroundStyle(.secondary)
                Text(Format.percent(usage.duration / max(total, 1)))
                    .font(.system(size: 11).monospacedDigit())
                    .foregroundStyle(.tertiary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(selected ? usage.category.color.opacity(0.14) : Color.primary.opacity(0.04), in: Capsule())
            .overlay(Capsule().strokeBorder(selected ? usage.category.color.opacity(0.55) : Theme.cardStroke))
            .opacity(dimmed ? 0.5 : 1)
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .help(selected ? "Show every category" : "Show only \(usage.category.title)")
        .accessibilityLabel("\(usage.category.title), \(Format.duration(usage.duration)), \(Format.percent(usage.duration / max(total, 1)))")
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Lays its children out in rows, wrapping when a row is full.
private struct FlowLayout: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let rows = rows(width: proposal.width ?? .infinity, subviews: subviews)
        let height = rows.reduce(0) { $0 + $1.height } + spacing * CGFloat(max(0, rows.count - 1))
        let width = rows.map(\.width).max() ?? 0
        return CGSize(width: proposal.width ?? width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var y = bounds.minY
        for row in rows(width: bounds.width, subviews: subviews) {
            var x = bounds.minX
            for index in row.indices {
                let size = subviews[index].sizeThatFits(.unspecified)
                subviews[index].place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
                x += size.width + spacing
            }
            y += row.height + spacing
        }
    }

    private struct Row {
        var indices: [Int] = []
        var width: CGFloat = 0
        var height: CGFloat = 0
    }

    private func rows(width: CGFloat, subviews: Subviews) -> [Row] {
        var rows: [Row] = [Row()]
        for index in subviews.indices {
            let size = subviews[index].sizeThatFits(.unspecified)
            if !rows[rows.count - 1].indices.isEmpty, rows[rows.count - 1].width + spacing + size.width > width {
                rows.append(Row())
            }
            var row = rows[rows.count - 1]
            row.width += (row.indices.isEmpty ? 0 : spacing) + size.width
            row.height = max(row.height, size.height)
            row.indices.append(index)
            rows[rows.count - 1] = row
        }
        return rows.filter { !$0.indices.isEmpty }
    }
}

// MARK: - Timeline rows

/// "11 PM", a bar of the hour by category, and how much of it was active.
private struct HourHeader: View {
    let start: Date
    let slices: [(ActivityCategory, TimeInterval)]

    var body: some View {
        let active = slices.reduce(0) { $0 + $1.1 }
        HStack(spacing: 12) {
            Text(start, format: .dateTime.hour())
                .font(.system(size: 13, weight: .semibold).monospacedDigit())
                .frame(width: 64, alignment: .trailing)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(.primary.opacity(0.07))
                    HStack(spacing: 0) {
                        ForEach(Array(slices.enumerated()), id: \.offset) { _, slice in
                            Rectangle()
                                .fill(slice.0.color.opacity(0.85))
                                .frame(width: geo.size.width * min(1, slice.1 / 3600))
                        }
                    }
                    .clipShape(Capsule())
                }
            }
            .frame(height: 5)
            Text(Format.duration(active))
                .font(.system(size: 11.5).monospacedDigit())
                .foregroundStyle(.secondary)
                .frame(width: 52, alignment: .trailing)
        }
        .padding(.top, 18)
        .padding(.bottom, 6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(start.formatted(.dateTime.hour())), \(Format.duration(active)) active")
        .accessibilityAddTraits(.isHeader)
    }
}

enum StretchText {
    /// "Ghostty · eyezen", "Comet · github.com", "Slack".
    static func headline(_ stretch: ActivityTimeline.Stretch) -> String {
        if let project = project(stretch.context) { return "\(stretch.appName) · \(project)" }
        if let domain = stretch.domain { return "\(stretch.appName) · \(domain)" }
        return stretch.appName
    }

    /// "Claude Code · eyezen" → "eyezen".
    static func project(_ context: String?) -> String? {
        guard let context else { return nil }
        guard let last = context.components(separatedBy: " · ").last, !last.isEmpty else { return context }
        return last
    }
}

/// One stretch: when, the app and its site or project, what it was about, and how long.
/// Clicking shows each entry; right-clicking changes its category.
private struct StretchRow: View {
    let stretch: ActivityTimeline.Stretch
    /// The longest item in view, for the duration bar.
    let longest: TimeInterval
    @Binding var expanded: Bool
    @State private var hovering = false

    private var expandable: Bool { stretch.entries.count > 1 || !stretch.detours.isEmpty || stretch.titles.count > 1 }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Button { if expandable { expanded.toggle() } } label: { row }
                .buttonStyle(.plain)
                .accessibilityLabel(accessibilityText)
                .accessibilityHint(expandable ? (expanded ? "Hides the entries" : "Shows each entry") : "")
            if expanded {
                StretchDetails(stretch: stretch)
                    .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .background(hovering || expanded ? Color.primary.opacity(0.035) : .clear,
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .onHover { hovering = $0 }
        .contextMenu {
            // A Claude Code session counts as coding whatever the terminal is filed under.
            if let domain = stretch.domain {
                CategoryMenu(subject: .site(domain))
            }
            CategoryMenu(subject: .app(bundleID: stretch.bundleID, name: stretch.appName))
        }
    }

    private var row: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .trailing, spacing: 2) {
                Text(Format.time(stretch.start))
                    .font(.system(size: 12, weight: .medium))
                Text(Format.time(stretch.end))
                    .font(.system(size: 11))
                    .foregroundStyle(.tertiary)
            }
            .monospacedDigit()
            .frame(width: 64, alignment: .trailing)

            Capsule()
                .fill(stretch.category.color)
                .frame(width: 3, height: 34)

            AppIcon(bundleID: stretch.bundleID, size: 26)

            VStack(alignment: .leading, spacing: 3) {
                HStack(spacing: 7) {
                    Text(stretch.appName)
                        .font(.system(size: 13, weight: .semibold))
                        .lineLimit(1)
                        .layoutPriority(2)
                    subject.layoutPriority(1)
                }
                if let line = detailLine {
                    Text(line)
                        .font(.system(size: 11.5))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)

            VStack(alignment: .trailing, spacing: 5) {
                Text(Format.duration(stretch.active))
                    .font(.system(size: 13, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                Capsule()
                    .fill(.primary.opacity(0.07))
                    .frame(width: 64, height: 4)
                    .overlay(alignment: .leading) {
                        Capsule()
                            .fill(stretch.category.color)
                            .frame(width: max(4, 64 * min(1, stretch.active / longest)), height: 4)
                    }
            }

            Image(systemName: "chevron.right")
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(.tertiary)
                .rotationEffect(.degrees(expanded ? 90 : 0))
                .opacity(expandable ? 1 : 0)
                .frame(width: 12)
        }
        .padding(.vertical, 9)
        .padding(.trailing, 10)
        .contentShape(Rectangle())
    }

    @ViewBuilder
    private var subject: some View {
        if let project = StretchText.project(stretch.context) {
            HStack(spacing: 4) {
                Image(systemName: "sparkle").font(.system(size: 8.5, weight: .bold))
                Text(project).lineLimit(1).truncationMode(.tail)
            }
            .font(.system(size: 10.5, weight: .semibold))
            .foregroundStyle(Color(hex: 0xC2410C))
            .padding(.horizontal, 7)
            .padding(.vertical, 2)
            .background(Color(hex: 0xD97757).opacity(0.14), in: Capsule())
            .help(stretch.context ?? "")
        } else if let domain = stretch.domain {
            Text(domain)
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.middle)
        }
    }

    /// The top titles, then how it was split up when that's worth knowing.
    private var detailLine: String? {
        var parts = stretch.titles.prefix(2).map(\.text)
        if stretch.titles.count > 2 { parts.append("\(stretch.titles.count - 2) more") }
        if parts.isEmpty, stretch.entries.count > 1 { parts.append("\(stretch.entries.count) entries") }
        if !stretch.detours.isEmpty {
            parts.append(stretch.detours.count == 1 ? "1 brief detour" : "\(stretch.detours.count) brief detours")
        }
        return parts.isEmpty ? nil : parts.joined(separator: " · ")
    }

    private var accessibilityText: String {
        var text = "\(StretchText.headline(stretch)), \(Format.time(stretch.start)) to \(Format.time(stretch.end)), \(Format.duration(stretch.active))"
        if let line = detailLine { text += ". \(line)" }
        return text
    }
}

/// A stretch's entries, and the detours folded into it.
private struct StretchDetails: View {
    let stretch: ActivityTimeline.Stretch

    private static let limit = 12

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Array(stretch.entries.suffix(Self.limit).reversed().enumerated()), id: \.offset) { _, entry in
                EntryLine(entry: entry, showsApp: false)
            }
            if stretch.entries.count > Self.limit {
                Text("and \(stretch.entries.count - Self.limit) earlier")
                    .font(.system(size: 11))
                    .foregroundStyle(.tertiary)
            }
            if !stretch.detours.isEmpty {
                let names = stretch.detours.map { "\($0.appName) \(Format.duration($0.duration))" }
                Text("Brief detours: \(names.prefix(6).joined(separator: ", "))\(names.count > 6 ? " and more" : "")")
                    .font(.system(size: 11))
                    .foregroundStyle(.tertiary)
                    .lineLimit(2)
            }
        }
        .padding(.leading, 64 + 12 + 3 + 12 + 26 + 12)
        .padding(.trailing, 34)
        .padding(.bottom, 12)
    }
}

/// One raw entry: when, what, how long.
private struct EntryLine: View {
    let entry: SegmentRecord
    let showsApp: Bool

    var body: some View {
        HStack(spacing: 10) {
            Text(Format.time(entry.start))
                .font(.system(size: 11).monospacedDigit())
                .foregroundStyle(.tertiary)
                .frame(width: 58, alignment: .leading)
            if showsApp {
                AppIcon(bundleID: entry.bundleID, size: 14)
                Text(entry.appName).font(.system(size: 11.5, weight: .medium)).lineLimit(1)
            }
            Text(entry.title ?? entry.domain ?? (showsApp ? "" : entry.appName))
                .font(.system(size: 11.5))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .truncationMode(.tail)
            Spacer(minLength: 8)
            Text(Format.duration(entry.duration))
                .font(.system(size: 11).monospacedDigit())
                .foregroundStyle(.tertiary)
        }
    }
}

/// Switches under a minute, gathered into one quiet row.
private struct SwitchesRow: View {
    let switches: ActivityTimeline.Switches
    @Binding var expanded: Bool
    @State private var hovering = false

    var body: some View {
        let apps = switches.apps
        VStack(alignment: .leading, spacing: 0) {
            Button { expanded.toggle() } label: {
                HStack(alignment: .center, spacing: 12) {
                    Text(Format.time(switches.start))
                        .font(.system(size: 12, weight: .medium).monospacedDigit())
                        .foregroundStyle(.secondary)
                        .frame(width: 64, alignment: .trailing)
                    Capsule()
                        .fill(.primary.opacity(0.14))
                        .frame(width: 3, height: 22)
                    // Two overlapping icons fit the icon column.
                    HStack(spacing: -6) {
                        ForEach(apps.prefix(2), id: \.bundleID) { app in
                            AppIcon(bundleID: app.bundleID, size: 16)
                                .shadow(color: .black.opacity(0.15), radius: 1)
                        }
                    }
                    .frame(width: 26, alignment: .leading)
                    HStack(spacing: 6) {
                        Text(switches.entries.count == 1 ? "A quick switch" : "\(switches.entries.count) quick switches")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.secondary)
                        Text(names(apps))
                            .font(.system(size: 11.5))
                            .foregroundStyle(.tertiary)
                            .lineLimit(1)
                            .truncationMode(.tail)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    Text(Format.duration(switches.total))
                        .font(.system(size: 12).monospacedDigit())
                        .foregroundStyle(.secondary)
                    Image(systemName: "chevron.right")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(.tertiary)
                        .rotationEffect(.degrees(expanded ? 90 : 0))
                        .frame(width: 12)
                }
                .padding(.vertical, 6)
                .padding(.trailing, 10)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(switches.entries.count) quick switches at \(Format.time(switches.start)): \(names(apps))")
            .accessibilityHint(expanded ? "Hides them" : "Shows each switch")

            if expanded {
                VStack(alignment: .leading, spacing: 6) {
                    ForEach(Array(switches.entries.reversed().enumerated()), id: \.offset) { _, entry in
                        EntryLine(entry: entry, showsApp: true)
                            .contextMenu {
                                if let domain = entry.domain, entry.context == nil { CategoryMenu(subject: .site(domain)) }
                                CategoryMenu(subject: .app(bundleID: entry.bundleID, name: entry.appName))
                            }
                    }
                }
                .padding(.leading, 64 + 12 + 3 + 12 + 26 + 12)
                .padding(.trailing, 34)
                .padding(.bottom, 10)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .background(hovering || expanded ? Color.primary.opacity(0.035) : .clear,
                    in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .onHover { hovering = $0 }
    }

    private func names(_ apps: [(bundleID: String, name: String)]) -> String {
        let shown = apps.prefix(3).map(\.name)
        let rest = apps.count - shown.count
        return shown.joined(separator: ", ") + (rest > 0 ? " and \(rest) more" : "")
    }
}
