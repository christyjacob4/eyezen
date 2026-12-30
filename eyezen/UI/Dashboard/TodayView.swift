import SwiftUI

struct TodayView: View {
    @Binding var day: Date

    @Environment(AppModel.self) private var model
    @State private var report: DayReport = .empty
    @State private var claudeSessions: [ClaudeSession] = []
    /// The day `claudeSessions` belong to; until they've loaded for this one, the card waits.
    @State private var claudeDay: Date?
    @State private var sharing = false
    @State private var dayPrint: DayPrint?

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
                VStack(alignment: .leading, spacing: 14) {
                    if !report.insights.isEmpty { insights }
                    printCard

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
                dayPrint = model.dayPrint(for: day)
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
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .center, spacing: 28) {
                    focusTotal
                    Spacer(minLength: 12)
                    metrics
                    shareButton
                }
                VStack(alignment: .leading, spacing: 20) {
                    HStack(alignment: .top) {
                        focusTotal
                        Spacer(minLength: 12)
                        shareButton
                    }
                    HStack(alignment: .center, spacing: 32) { metrics }
                }
            }

            if model.license.isUnlocked, summary.total > 0 || !breakTimes.isEmpty {
                VStack(alignment: .leading, spacing: 10) {
                    RhythmRibbon(records: report.records, breaks: breakTimes, range: report.range, stripHeight: 30)
                    HStack(spacing: 16) {
                        CategoryLegend(categories: CategoryLegend.categories(in: report.records, limit: 5))
                        Spacer(minLength: 8)
                        if !breakTimes.isEmpty {
                            HStack(spacing: 5) {
                                Circle().fill(Theme.calm).frame(width: 7, height: 7)
                                Text(breakTimes.count == 1 ? "1 break" : "\(breakTimes.count) breaks")
                                    .font(.system(size: 11))
                                    .foregroundStyle(.soft)
                            }
                        }
                    }
                }
            }
        }
        .display(padding: 22)
    }

    private var focusTotal: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(isToday ? "Focused today" : "Focused")
                .font(.system(size: 13))
                .foregroundStyle(.soft)
            BigDuration(seconds: report.focus, size: 58)
            HStack(spacing: 8) {
                if let trend = report.trend {
                    TrendChip(change: trend)
                }
                if summary.total > 0 {
                    Text("\(Format.duration(summary.total)) on screen")
                        .font(.system(size: 12))
                        .foregroundStyle(.soft)
                        .help(summary.firstActivity.map { "First activity at \(Format.time($0))" } ?? "")
                }
            }
        }
        .fixedSize()
    }

    @ViewBuilder private var metrics: some View {
        HeroMetric(symbol: "leaf.fill", value: "\(report.rested)",
                   label: report.rested >= report.goal ? "breaks, goal met" : "of \(report.goal) breaks", tint: Paint.sun)
        HeroMetric(symbol: "flame.fill", value: "\(report.streak)", label: "day streak", tint: Paint.sun)
        ScoreRing(value: report.eyeScore ?? 0, label: "eye score", lineWidth: 6, numberSize: 24)
            .frame(width: 82, height: 82)
            .opacity(report.eyeScore == nil ? 0.45 : 1)
            .help("Breaks you rested for, out of the breaks that came up")
    }

    /// The Focus Card is part of Pro.
    private var shareButton: some View {
        let canShare = model.license.isUnlocked
        return Button {
            if canShare { sharing = true } else { model.openSettings(.pro) }
        } label: {
            Label("Share", systemImage: canShare ? "square.and.arrow.up" : "lock.fill")
        }
        .buttonStyle(FlatButtonStyle(kind: .paint(Paint.sky)))
        .fixedSize()
        .disabled(report.focus == 0 && summary.total == 0)
        .help(canShare ? "Make a picture of your day to share" : "Sharing your day is part of Eyezen Pro")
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

    // MARK: Day print

    private var printCard: some View {
        VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Your day", trailing: "hour by hour")
            if let dayPrint, dayPrint.isCollected {
                DayPrintStats(print: dayPrint, valueSize: 18, labelSize: 11, spacing: 28)
                FittedDayPrint(print: dayPrint)
                DayPrintLegend()
            } else {
                EmptyHint(symbol: "square.grid.3x3", title: isToday ? "No activity yet" : "No activity recorded",
                          message: !model.prefs.trackingEnabled ? "Activity insights are off. Turn them on in Settings › Activity."
                              : isToday ? "Keep working; your day print fills in hour by hour." : nil)
                    .frame(height: 180)
            }
        }
        .card(padding: 16)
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
                        SiteIcon(domain: site.domain, category: site.category)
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
                    Text("Reading your Claude Code sessions…").font(.system(size: 12)).foregroundStyle(.soft)
                }
                .frame(maxWidth: .infinity, minHeight: 60)
            } else if claudeSessions.isEmpty {
                EmptyHint(symbol: "terminal", title: "No sessions on this day")
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(claudeSessions.prefix(12).enumerated()), id: \.element.id) { index, session in
                        if index > 0 { Hairline().padding(.leading, 38) }
                        ClaudeSessionRow(session: session)
                    }
                }
            }
        }
        .card(padding: 16)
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
                .background(Color(hex: 0xD97757).opacity(0.16), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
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
                .foregroundStyle(.soft)
                .lineLimit(1)
            }
            Spacer(minLength: 12)
            VStack(alignment: .trailing, spacing: 4) {
                Text(Format.duration(max(60, session.activeDuration)))
                    .font(.system(size: 12, weight: .medium))
                    .monospacedDigit()
                Text(Format.timeRange(session.firstActivity, session.lastActivity))
                    .font(.system(size: 10.5))
                    .foregroundStyle(.faint)
                    .monospacedDigit()
            }
        }
        .padding(.vertical, 8)
    }
}

struct BigStat: View {
    let title: String
    let value: String
    let paint: Color
    var caption: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.system(size: 12.5))
                .foregroundStyle(.soft)
                .lineLimit(1)
            Text(value)
                .title(34)
                .monospacedDigit()
                .contentTransition(.numericText())
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                // The same height whatever the value, so a row of these lines up.
                .frame(height: 42)
            Text(caption ?? " ")
                .font(.system(size: 12))
                .foregroundStyle(.soft)
                .lineLimit(2, reservesSpace: true)
        }
        .frame(maxHeight: .infinity, alignment: .top)
        .block(paint, padding: 14)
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
                    .font(.display(30))
                    .monospacedDigit()
            }
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(.soft)
        }
        .fixedSize()
    }
}

/// "+18% vs. average", green when up and orange when down.
struct TrendChip: View {
    let change: Double

    var body: some View {
        let up = change >= 0
        let tint = up ? RingPalette.focusText(.dark) : Paint.sun
        Label("\(up ? "+" : "−")\(Int((abs(change) * 100).rounded()))% vs. avg",
              systemImage: up ? "arrow.up.right" : "arrow.down.right")
            .font(.system(size: 11.5, weight: .medium))
            .foregroundStyle(tint)
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(tint.opacity(0.16), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
    }
}
