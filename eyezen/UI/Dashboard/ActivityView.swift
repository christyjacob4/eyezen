import Charts
import SwiftUI

struct ActivityView: View {
    let day: Date

    @Environment(AppModel.self) private var model
    @State private var records: [SegmentRecord] = []
    @State private var summary: ActivitySummary = .empty
    @State private var search = ""
    @State private var category: ActivityCategory?

    var body: some View {
        DashboardPage(title: "Activity", subtitle: subtitle) {
            ProLocked(feature: .activityInsights) {
                HStack(alignment: .top, spacing: 12) {
                    categoriesCard
                        .frame(width: 300)
                    timelineCard
                }
            }
        }
        .searchable(text: $search, placement: .toolbar, prompt: "Search apps, sites, titles")
        .task(id: "\(day.timeIntervalSince1970)-\(model.tracker.revision)") {
            while !Task.isCancelled {
                records = model.tracker.records(on: day)
                summary = ActivitySummary.make(from: records)
                try? await Task.sleep(for: .seconds(30))
            }
        }
    }

    private var subtitle: String {
        let date = day.formatted(.dateTime.weekday(.wide).month().day())
        guard summary.total > 0, let first = summary.firstActivity, let last = summary.lastActivity else {
            return "\(date) · nothing recorded"
        }
        return "\(date) · \(Format.duration(summary.total)) between \(Format.time(first)) and \(Format.time(last))"
    }

    // MARK: Categories

    private var categoriesCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Where your time went")
            if summary.categories.isEmpty {
                EmptyHint(symbol: "chart.pie", title: "No activity")
            } else {
                Chart(summary.categories) { usage in
                    SectorMark(angle: .value("Time", usage.duration), innerRadius: .ratio(0.68), angularInset: 1.5)
                        .cornerRadius(3)
                        .foregroundStyle(usage.category.color)
                        .opacity(category == nil || category == usage.category ? 1 : 0.25)
                }
                .chartBackground { _ in
                    VStack(spacing: 2) {
                        Text(Format.duration(summary.total))
                            .font(.system(size: 18, weight: .medium, design: .rounded))
                        Text("active").font(.system(size: 11)).foregroundStyle(.secondary)
                    }
                }
                .frame(height: 170)

                VStack(spacing: 2) {
                    ForEach(summary.categories) { usage in
                        Button {
                            withAnimation(.smooth) { category = category == usage.category ? nil : usage.category }
                        } label: {
                            HStack(spacing: 8) {
                                Circle().fill(usage.category.color).frame(width: 8, height: 8)
                                Text(usage.category.title).font(.system(size: 12))
                                Spacer()
                                Text(Format.percent(usage.duration / max(1, summary.total)))
                                    .font(.system(size: 11)).foregroundStyle(.tertiary).monospacedDigit()
                                Text(Format.duration(usage.duration))
                                    .font(.system(size: 12)).monospacedDigit()
                                    .frame(width: 58, alignment: .trailing)
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(category == usage.category ? usage.category.color.opacity(0.12) : .clear,
                                        in: RoundedRectangle(cornerRadius: 7, style: .continuous))
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                    }
                }
                if category != nil {
                    Button("Show all categories") { withAnimation(.smooth) { category = nil } }
                        .buttonStyle(.link)
                        .font(.system(size: 11))
                }
                Text("Something in the wrong place? Right-click it in the timeline to choose its category.")
                    .font(.system(size: 11))
                    .foregroundStyle(.tertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .card(padding: 16)
    }

    // MARK: Timeline

    private var filtered: [SegmentRecord] {
        records.filter { record in
            (category == nil || record.category == category)
                && (search.isEmpty || [record.appName, record.title, record.domain, record.context]
                    .compactMap { $0 }.contains { $0.localizedCaseInsensitiveContains(search) })
        }
        .reversed()
    }

    private var timelineCard: some View {
        let items = filtered
        return VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Timeline", trailing: items.isEmpty ? nil : "\(items.count) entries")
            if items.isEmpty {
                EmptyHint(symbol: "list.bullet.rectangle", title: search.isEmpty ? "No activity" : "No matches")
            } else {
                LazyVStack(spacing: 0) {
                    ForEach(Array(items.prefix(400).enumerated()), id: \.offset) { index, record in
                        if index > 0 { Divider().padding(.leading, 104) }
                        TimelineRow(record: record)
                    }
                }
            }
        }
        .card(padding: 16)
    }
}

private struct TimelineRow: View {
    let record: SegmentRecord

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .trailing, spacing: 1) {
                Text(Format.time(record.start))
                    .font(.system(size: 11, weight: .medium))
                Text(Format.duration(record.duration))
                    .font(.system(size: 10))
                    .foregroundStyle(.tertiary)
            }
            .monospacedDigit()
            .frame(width: 58, alignment: .trailing)

            Capsule()
                .fill(record.category.color)
                .frame(width: 3, height: 28)

            AppIcon(bundleID: record.bundleID, size: 20)

            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Text(record.appName).font(.system(size: 12, weight: .medium))
                    if let context = record.context {
                        Text(context)
                            .font(.system(size: 10, weight: .medium))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 1)
                            .background(Color(hex: 0xD97757).opacity(0.15), in: Capsule())
                            .foregroundStyle(Color(hex: 0xD97757))
                    } else if let domain = record.domain {
                        Text(domain).font(.system(size: 11)).foregroundStyle(.secondary)
                    }
                }
                if let title = record.title {
                    Text(title)
                        .font(.system(size: 11))
                        .foregroundStyle(.tertiary)
                        .lineLimit(1)
                        .truncationMode(.tail)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.vertical, 7)
        .contentShape(Rectangle())
        .contextMenu {
            // A Claude Code session counts as coding whatever the terminal is filed under.
            if let domain = record.domain, record.context == nil {
                CategoryMenu(subject: .site(domain))
            }
            CategoryMenu(subject: .app(bundleID: record.bundleID, name: record.appName))
        }
    }
}
