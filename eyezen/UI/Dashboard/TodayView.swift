import Charts
import SwiftUI

struct TodayView: View {
    @Binding var day: Date

    @Environment(AppModel.self) private var model
    @State private var report: DayReport = .empty
    @State private var claudeSessions: [ClaudeSession] = []
    /// The day `claudeSessions` belong to; until they've loaded for this one, the card waits.
    @State private var claudeDay: Date?
    @State private var sharing = false

    private var isToday: Bool { Calendar.current.isDateInToday(day) }
    private var summary: ActivitySummary { report.summary }
    private var breakTimes: [Date] { report.breakTimes }

    var body: some View {
        DashboardPage(title: isToday ? "Today" : day.formatted(.dateTime.weekday(.wide).month().day()),
                      subtitle: headline) {
            // With Pro, the day's rings lead the page; without it, the free hero.
            if model.license.isUnlocked {
                RingsHero(day: day) { sharing = true }
                WeekRingsStrip(day: $day)
            } else {
                hero
            }
            // Where the time went is Pro; the day's focus, breaks and streak above stay free.
            ProLocked(feature: .activityInsights) {
                VStack(alignment: .leading, spacing: 18) {
                    if !report.insights.isEmpty { insights }
                    dayChart

                    // Both cards as tall as the taller one.
                    HStack(alignment: .top, spacing: 12) {
                        appsCard
                        sitesCard
                    }
                    .fixedSize(horizontal: false, vertical: true)

                    claudeCard
                }
            }
        }
        .sheet(isPresented: $sharing) { ShareCardSheet(report: report) }
        .task(id: "\(day.timeIntervalSince1970)-\(model.tracker.revision)-\(model.stats.revision)") {
            // Refresh on changes, and every 30 s so the segment in progress keeps growing.
            // Nothing here waits: activity changes every few seconds while you work.
            while !Task.isCancelled {
                report = DayReport.make(model: model, day: day, claude: claudeDay == day ? claudeSessions : [])
                try? await Task.sleep(for: .seconds(30))
            }
        }
        .task(id: day) {
            // Claude Code transcripts can run to gigabytes, so they load on their own and
            // never hold up the page. Keyed by the day alone, so activity can't restart it.
            while !Task.isCancelled {
                let sessions = model.prefs.trackClaudeCode ? await model.claude.sessions(for: day) : []
                guard !Task.isCancelled else { return }
                claudeSessions = sessions
                claudeDay = day
                report = DayReport.make(model: model, day: day, claude: sessions)
                try? await Task.sleep(for: .seconds(60))
            }
        }
        #if DEBUG
        .onAppear { if DemoMode.target == "share" { sharing = true } }
        #endif
    }

    private var headline: String {
        if model.license.isUnlocked, isToday {
            let date = day.formatted(.dateTime.weekday(.wide).day().month(.wide))
            return model.rings.today.allClosed ? "\(date). Every ring closed." : "\(date). Close all three rings to light up the eye."
        }
        guard report.focus > 0 || summary.total > 0 else {
            return isToday ? "Your day will take shape here as you work." : "No activity recorded on this day."
        }
        let breaks = report.rested == 1 ? "1 break" : "\(report.rested) breaks"
        return "\(Format.duration(report.focus)) focused, \(breaks) taken\(summary.apps.first.map { ", mostly in \($0.appName)" } ?? "")."
    }

    // MARK: Hero

    private var hero: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .center, spacing: 28) {
                VStack(alignment: .leading, spacing: 6) {
                    Text(isToday ? "Focused today" : "Focused")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.secondary)
                    BigDuration(seconds: report.focus, size: 44)
                    HStack(spacing: 8) {
                        if let trend = report.trend {
                            TrendChip(change: trend)
                        }
                        if summary.total > 0 {
                            Text("\(Format.duration(summary.total)) on screen")
                                .font(.system(size: 11.5))
                                .foregroundStyle(.secondary)
                                .lineLimit(1)
                                .help(summary.firstActivity.map { "First activity at \(Format.time($0))" } ?? "")
                        }
                    }
                }
                Spacer(minLength: 12)
                HeroMetric(symbol: "leaf.fill", value: "\(report.rested)",
                           label: report.rested >= report.goal ? "breaks, goal met" : "of \(report.goal) breaks", tint: Theme.calm)
                HeroMetric(symbol: "flame.fill", value: "\(report.streak)", label: report.streak == 1 ? "day streak" : "day streak",
                           tint: Color(hex: 0xFB923C))
                ScoreRing(value: report.eyeScore ?? 0, label: "eye score", lineWidth: 7, numberSize: 20)
                    .frame(width: 68, height: 68)
                    .opacity(report.eyeScore == nil ? 0.45 : 1)
                    .help("Breaks you rested for, out of the breaks that came up")
                // The Focus Card is part of Pro.
                let canShare = model.license.isUnlocked
                Button {
                    if canShare { sharing = true } else { model.openSettings(.pro) }
                } label: {
                    Label("Share", systemImage: canShare ? "square.and.arrow.up" : "lock.fill")
                }
                .buttonStyle(BrandButtonStyle())
                .disabled(report.focus == 0 && summary.total == 0)
                .help(canShare ? "Make a picture of your day to share" : "Sharing your day is part of Eyezen Pro")
            }

            if model.license.isUnlocked, summary.total > 0 || !breakTimes.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    RhythmRibbon(records: report.records, breaks: breakTimes, range: report.range, stripHeight: 30)
                    HStack(spacing: 16) {
                        CategoryLegend(categories: CategoryLegend.categories(in: report.records, limit: 5))
                        Spacer(minLength: 8)
                        if !breakTimes.isEmpty {
                            HStack(spacing: 5) {
                                Capsule().fill(Theme.calm).frame(width: 3.5, height: 9)
                                Text(breakTimes.count == 1 ? "1 break" : "\(breakTimes.count) breaks")
                                    .font(.system(size: 11))
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
        }
        .card(padding: 18)
    }

    // MARK: Insights

    private var insights: some View {
        let shown = report.insights.count >= 6 ? 6 : (report.insights.count >= 3 ? 3 : report.insights.count)
        return LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
            ForEach(report.insights.prefix(shown)) { insight in
                InsightCard(insight: insight)
                    .frame(maxHeight: .infinity, alignment: .top)
            }
        }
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
                    .contentShape(Rectangle())
                    .contextMenu { CategoryMenu(subject: .app(bundleID: app.bundleID, name: app.appName)) }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .card(padding: 16)
    }

    private var sitesCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Sites", trailing: summary.domains.isEmpty ? nil : "\(summary.domains.count) visited")
            if summary.domains.isEmpty {
                EmptyHint(symbol: "globe", title: "No sites yet",
                          message: "Sites you visit show up here, from any browser. Some browsers ask once before Eyezen can see the tab.")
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
                    .contentShape(Rectangle())
                    .contextMenu { CategoryMenu(subject: .site(site.domain)) }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .card(padding: 16)
    }

    // MARK: Claude Code

    private var claudeCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: "Claude Code sessions",
                          trailing: claudeSessions.isEmpty || claudeDay != day ? nil
                              : Format.duration(claudeSessions.reduce(0) { $0 + $1.activeDuration }) + " active")
            if !model.prefs.trackClaudeCode {
                EmptyHint(symbol: "terminal", title: "Claude Code insights are off", message: "Turn them on in Settings › Activity.")
            } else if !model.claude.isAvailable {
                EmptyHint(symbol: "terminal", title: "Claude Code not found",
                          message: "Sessions appear here once ~/.claude/projects exists on this Mac.")
            } else if claudeDay != day {
                HStack(spacing: 8) {
                    ProgressView().controlSize(.small)
                    Text("Reading your Claude Code sessions…").font(.system(size: 12)).foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, minHeight: 60)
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

    /// The top of the scale: just over an hour, or more if an hour somehow holds more, so a
    /// bar never draws outside the card.
    private var top: Double {
        let peak = Dictionary(grouping: hours, by: \.hour).values.map { $0.reduce(0) { $0 + $1.duration } }.max() ?? 0
        return max(66, peak / 60 * 1.08)
    }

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
                PointMark(x: .value("Hour", hour - 0.5), y: .value("Minutes", top - 4))
                    .symbolSize(18)
                    .foregroundStyle(Theme.calm)
            }
        }
        .chartForegroundStyleScale(domain: Self.categoryNames, range: Self.categoryColors)
        .chartXScale(domain: Double(range.lowerBound) - 0.5...Double(range.upperBound) + 0.5)
        .chartYScale(domain: 0...top)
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

/// A small number with a label, for the Today hero.
struct HeroMetric: View {
    let symbol: String
    let value: String
    let label: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Image(systemName: symbol)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(tint)
                Text(value)
                    .font(.system(size: 24, weight: .semibold, design: .rounded))
                    .monospacedDigit()
            }
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        }
    }
}

/// "+18% vs. average", green when up and orange when down.
struct TrendChip: View {
    let change: Double

    var body: some View {
        let up = change >= 0
        let tint = up ? Theme.accent : Color(hex: 0xF97316)
        Label("\(up ? "+" : "−")\(Int((abs(change) * 100).rounded()))% vs. avg",
              systemImage: up ? "arrow.up.right" : "arrow.down.right")
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(tint)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(tint.opacity(0.14), in: Capsule())
    }
}
