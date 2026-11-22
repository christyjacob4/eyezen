import Charts
import SwiftUI

struct TodayView: View {
    let day: Date

    @Environment(AppModel.self) private var model
    @State private var summary: ActivitySummary = .empty
    @State private var claudeSessions: [ClaudeSession] = []
    @State private var breakTimes: [Date] = []

    private var isToday: Bool { Calendar.current.isDateInToday(day) }

    var body: some View {
        let _ = model.stats.revision
        let snapshot = model.stats.snapshot(for: day)
        let liveFocus = isToday && model.engine.isFocusing ? model.engine.focusedSeconds : 0
        let focus = (snapshot?.totalFocusTime ?? 0) + liveFocus
        let rested = (snapshot?.breaksCompleted ?? 0) + (snapshot?.naturalBreaks ?? 0)

        DashboardPage(title: isToday ? "Today" : day.formatted(.dateTime.weekday(.wide).month().day()),
                      subtitle: headline(focus: focus, rested: rested)) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 4), spacing: 12) {
                BigStat(title: "Focus time", value: Format.duration(focus), symbol: "scope", tint: Theme.accent,
                        caption: snapshot.map { "Longest \(Format.duration($0.longestFocusStreak))" })
                BigStat(title: "Screen time", value: Format.duration(summary.total), symbol: "macbook", tint: .blue,
                        caption: summary.firstActivity.map { "Since \(Format.time($0))" })
                BigStat(title: "Breaks", value: "\(rested) of \(model.prefs.dailyBreakGoal)", symbol: "leaf", tint: Theme.calm,
                        caption: snapshot.map { "\($0.breaksSkipped) skipped · \($0.naturalBreaks) away" })
                BigStat(title: "Eye-care score", value: snapshot?.eyeCareScore.map(Format.percent) ?? "–",
                        symbol: "eye", tint: .purple, caption: "Breaks rested vs. due")
            }

            dayChart

            HStack(alignment: .top, spacing: 12) {
                appsCard
                sitesCard
            }

            claudeCard
        }
        .task(id: "\(day.timeIntervalSince1970)-\(model.tracker.revision)-\(model.stats.revision)") {
            // Refresh on changes, and every 30 s so the segment in progress keeps growing.
            while !Task.isCancelled {
                summary = ActivitySummary.make(from: model.tracker.records(on: day))
                breakTimes = model.stats.sessions(on: day)
                    .filter { $0.type != "focus" && $0.outcome != "skipped" && $0.outcome != "snoozed" }
                    .map(\.startTime)
                claudeSessions = model.prefs.trackClaudeCode ? await model.claude.sessions(for: day) : []
                try? await Task.sleep(for: .seconds(30))
            }
        }
    }

    private func headline(focus: TimeInterval, rested: Int) -> String {
        guard focus > 0 || summary.total > 0 else {
            return isToday ? "Your day will take shape here as you work." : "No activity recorded on this day."
        }
        let breaks = rested == 1 ? "1 break" : "\(rested) breaks"
        return "\(Format.duration(focus)) focused, \(breaks) taken\(summary.apps.first.map { ", mostly in \($0.appName)" } ?? "")."
    }

    // MARK: Chart

    private var dayChart: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Your day", trailing: summary.total > 0 ? "by category" : nil)
            if summary.hours.isEmpty {
                EmptyHint(symbol: "chart.bar.xaxis", title: "No activity yet",
                          message: model.prefs.trackingEnabled ? "Keep working; Eyezen records which apps have your attention."
                                                                : "Activity insights are off. Turn them on in Settings › Activity.")
                    .frame(height: 180)
            } else {
                DayChart(hours: summary.hours, breakHours: breakTimes.map(Self.fractionalHour), range: hourRange)
                    .frame(height: 210)
                if !breakTimes.isEmpty {
                    Label("Dots mark your breaks", systemImage: "circle.fill")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.tertiary)
                        .symbolRenderingMode(.monochrome)
                        .imageScale(.small)
                }
            }
        }
        .card(padding: 16)
    }

    private var hourRange: ClosedRange<Int> {
        let hours = summary.hours.map(\.hour)
        let low = min(hours.min() ?? 9, 9)
        let high = max(hours.max() ?? 18, isToday ? Calendar.current.component(.hour, from: .now) : 17, low + 8)
        return low...min(23, high)
    }

    private static func fractionalHour(_ date: Date) -> Double {
        let calendar = Calendar.current
        return Double(calendar.component(.hour, from: date)) + Double(calendar.component(.minute, from: date)) / 60
    }

    // MARK: Apps & sites

    private var appsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Apps", trailing: summary.apps.isEmpty ? nil : "\(summary.apps.count) used")
            if summary.apps.isEmpty {
                EmptyHint(symbol: "square.grid.2x2", title: "No apps yet")
            } else {
                let top = summary.apps.prefix(7)
                let longest = top.first?.duration ?? 1
                ForEach(top) { app in
                    UsageRow(title: app.appName,
                             subtitle: app.subtitle,
                             duration: app.duration, fraction: app.duration / longest, tint: app.category.color) {
                        AppIcon(bundleID: app.bundleID, size: 24)
                    }
                }
            }
        }
        .card(padding: 16)
        .frame(maxHeight: .infinity, alignment: .top)
    }

    private var sitesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Sites", trailing: summary.domains.isEmpty ? nil : "\(summary.domains.count) visited")
            if summary.domains.isEmpty {
                EmptyHint(symbol: "globe", title: "No sites yet",
                          message: "Browse in Chrome, Safari, Arc, Brave, Edge or Dia. Eyezen asks each browser once for permission.")
            } else {
                let top = summary.domains.prefix(7)
                let longest = top.first?.duration ?? 1
                ForEach(top) { site in
                    UsageRow(title: site.domain, subtitle: site.topTitle, duration: site.duration,
                             fraction: site.duration / longest, tint: site.category.color) {
                        Image(systemName: site.category.symbol)
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(site.category.color)
                            .frame(width: 24, height: 24)
                            .background(site.category.color.opacity(0.14), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                    }
                }
            }
        }
        .card(padding: 16)
        .frame(maxHeight: .infinity, alignment: .top)
    }

    // MARK: Claude Code

    private var claudeCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Claude Code sessions",
                          trailing: claudeSessions.isEmpty ? nil
                              : Format.duration(claudeSessions.reduce(0) { $0 + $1.activeDuration }) + " active")
            if !model.prefs.trackClaudeCode {
                EmptyHint(symbol: "terminal", title: "Claude Code insights are off", message: "Turn them on in Settings › Activity.")
            } else if !model.claude.isAvailable {
                EmptyHint(symbol: "terminal", title: "Claude Code not found",
                          message: "Sessions appear here once ~/.claude/projects exists on this Mac.")
            } else if claudeSessions.isEmpty {
                EmptyHint(symbol: "terminal", title: "No sessions on this day")
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(claudeSessions.prefix(12).enumerated()), id: \.element.id) { index, session in
                        if index > 0 { Divider().padding(.leading, 38) }
                        ClaudeSessionRow(session: session)
                    }
                }
            }
        }
        .card(padding: 16)
    }
}

/// Hourly stacked bars by category, with dots marking breaks.
private struct DayChart: View {
    let hours: [ActivitySummary.HourSlice]
    let breakHours: [Double]
    let range: ClosedRange<Int>

    private static let categoryNames = ActivityCategory.allCases.map(\.title)
    private static let categoryColors = ActivityCategory.allCases.map(\.color)

    var body: some View {
        Chart {
            ForEach(hours) { slice in
                BarMark(x: .value("Hour", slice.hour), y: .value("Minutes", slice.duration / 60),
                        width: .fixed(max(8, min(30, 380 / CGFloat(range.count)))))
                    .foregroundStyle(by: .value("Category", slice.category.title))
                    .cornerRadius(3)
            }
            ForEach(breakHours, id: \.self) { hour in
                PointMark(x: .value("Hour", hour - 0.5), y: .value("Minutes", 62.0))
                    .symbolSize(18)
                    .foregroundStyle(Theme.calm)
            }
        }
        .chartForegroundStyleScale(domain: Self.categoryNames, range: Self.categoryColors)
        .chartXScale(domain: Double(range.lowerBound) - 0.5...Double(range.upperBound) + 0.5)
        .chartYScale(domain: 0...66)
        .chartXAxis {
            AxisMarks(values: Array(stride(from: range.lowerBound, through: range.upperBound, by: range.count > 12 ? 2 : 1))) { value in
                AxisValueLabel {
                    if let hour = value.as(Int.self) { Text(Self.label(hour)) }
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: [0, 30, 60]) { value in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [2, 3]))
                AxisValueLabel { if let minutes = value.as(Int.self) { Text("\(minutes)m") } }
            }
        }
        .chartLegend(position: .bottom, alignment: .leading, spacing: 12)
    }

    private static func label(_ hour: Int) -> String {
        var components = DateComponents()
        components.hour = hour
        return (Calendar.current.date(from: components) ?? .now).formatted(.dateTime.hour())
    }
}

struct ClaudeSessionRow: View {
    let session: ClaudeSession

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "sparkle")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Color(hex: 0xD97757))
                .frame(width: 26, height: 26)
                .background(Color(hex: 0xD97757).opacity(0.14), in: RoundedRectangle(cornerRadius: 7, style: .continuous))
            VStack(alignment: .leading, spacing: 4) {
                Text(session.title)
                    .font(.system(size: 12.5, weight: .medium))
                    .lineLimit(2)
                HStack(spacing: 8) {
                    Label(session.projectName, systemImage: "folder")
                    if let branch = session.gitBranch {
                        Label(branch, systemImage: "arrow.triangle.branch")
                    }
                    Text("\(session.promptCount) prompt\(session.promptCount == 1 ? "" : "s")")
                }
                .font(.system(size: 10.5))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }
            Spacer(minLength: 12)
            VStack(alignment: .trailing, spacing: 4) {
                Text(Format.duration(max(60, session.activeDuration)))
                    .font(.system(size: 12, weight: .medium))
                    .monospacedDigit()
                Text(Format.timeRange(session.firstActivity, session.lastActivity))
                    .font(.system(size: 10.5))
                    .foregroundStyle(.tertiary)
                    .monospacedDigit()
            }
        }
        .padding(.vertical, 8)
    }
}

struct BigStat: View {
    let title: String
    let value: String
    let symbol: String
    let tint: Color
    var caption: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 22, height: 22)
                    .background(tint.opacity(0.13), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                Text(title)
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            Text(value)
                .font(.system(size: 24, weight: .medium, design: .rounded))
                .monospacedDigit()
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            Text(caption ?? " ")
                .font(.system(size: 11))
                .foregroundStyle(.tertiary)
                .lineLimit(1)
        }
        .card(padding: 14)
    }
}
