import Charts
import SwiftUI

struct BreaksView: View {
    @Environment(AppModel.self) private var model
    @State private var weekOffset = 0

    private var calendar: Calendar { .current }

    private var weekAnchor: Date {
        calendar.date(byAdding: .weekOfYear, value: -weekOffset, to: .now) ?? .now
    }

    var body: some View {
        let _ = model.stats.revision
        let days = model.stats.week(containing: weekAnchor)
        let rested = days.reduce(0) { $0 + $1.rested }
        let skipped = days.reduce(0) { $0 + $1.skipped }
        let focus = days.reduce(0) { $0 + $1.focus }
        let activeDays = max(1, days.filter { $0.focus > 0 || $0.rested > 0 }.count)

        DashboardPage(title: "Breaks", subtitle: "Rest is part of the work. Here's how you've been doing.") {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 4), spacing: 12) {
                BigStat(title: "Breaks this week", value: "\(rested)", symbol: "leaf", tint: Theme.calm,
                        caption: "\(skipped) skipped")
                BigStat(title: "Taken vs. due", value: rested + skipped > 0 ? Format.percent(Double(rested) / Double(rested + skipped)) : "–",
                        symbol: "checkmark.circle", tint: Theme.accent, caption: "Completed or away")
                BigStat(title: "Streak", value: "\(model.stats.currentStreak()) days", symbol: "flame", tint: .orange,
                        caption: "Days with at least one break")
                BigStat(title: "Avg. focus / day", value: Format.duration(focus / Double(activeDays)), symbol: "scope",
                        tint: .blue, caption: "Across active days")
            }

            // Earlier weeks and the year's heatmap are part of Pro; this week stays free.
            ProLocked(feature: .history) { heatmapCard }
            weekChart(days)
            ProLocked(feature: .history) { history }
        }
        .task(id: model.license.isUnlocked) { if !model.license.isUnlocked { weekOffset = 0 } }
    }

    private var heatmapCard: some View {
        let snapshots = model.stats.allSnapshots()
        let byDay = Dictionary(snapshots.map { ($0.date, $0.totalFocusTime) }, uniquingKeysWith: +)
        let yearAgo = calendar.date(byAdding: .day, value: -364, to: calendar.startOfDay(for: .now)) ?? .now
        let recent = snapshots.filter { $0.date >= yearAgo && $0.totalFocusTime >= 60 }
        let total = recent.reduce(0) { $0 + $1.totalFocusTime }
        let best = recent.max { $0.totalFocusTime < $1.totalFocusTime }
        return VStack(alignment: .leading, spacing: 14) {
            SectionHeader(title: "Focus over time",
                          trailing: recent.isEmpty ? nil : "\(Int(total / 3600))h across \(recent.count) days")
            FocusHeatmap(focusByDay: byDay)
            if let best {
                Label("Best day: \(best.date.formatted(.dateTime.weekday(.wide).month().day())), \(Format.duration(best.totalFocusTime)) focused",
                      systemImage: "trophy.fill")
                    .font(.system(size: 11.5))
                    .foregroundStyle(.secondary)
            }
        }
        .card(padding: 16)
    }

    private func weekChart(_ days: [StatsStore.DayStat]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(weekTitle(days)).font(.system(size: 12, weight: .semibold))
                Spacer()
                ControlGroup {
                    let locked = !model.license.isUnlocked
                    Button { locked ? model.openSettings(.pro) : (weekOffset += 1) } label: {
                        Image(systemName: locked ? "lock.fill" : "chevron.left")
                    }
                    .help(locked ? "Earlier weeks are part of Eyezen Pro" : "Previous week")
                    Button { weekOffset -= 1 } label: { Image(systemName: "chevron.right") }
                        .disabled(weekOffset == 0)
                }
                .controlSize(.small)
                .fixedSize()
            }
            Chart {
                ForEach(days) { day in
                    BarMark(x: .value("Day", day.date, unit: .day), y: .value("Breaks", day.completed))
                        .foregroundStyle(by: .value("Type", "Taken"))
                    BarMark(x: .value("Day", day.date, unit: .day), y: .value("Breaks", day.natural))
                        .foregroundStyle(by: .value("Type", "Away"))
                    BarMark(x: .value("Day", day.date, unit: .day), y: .value("Breaks", day.skipped))
                        .foregroundStyle(by: .value("Type", "Skipped"))
                }
                RuleMark(y: .value("Goal", model.prefs.dailyBreakGoal))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                    .foregroundStyle(.secondary)
                    .annotation(position: .top, alignment: .trailing) {
                        Text("Goal").font(.system(size: 10)).foregroundStyle(.secondary)
                    }
            }
            .chartForegroundStyleScale(["Taken": Theme.accent, "Away": Theme.calm, "Skipped": Color.primary.opacity(0.18)])
            .chartXAxis {
                AxisMarks(values: .stride(by: .day)) { _ in
                    AxisValueLabel(format: .dateTime.weekday(.abbreviated), centered: true)
                }
            }
            .chartLegend(position: .bottom, alignment: .leading)
            .frame(height: 220)
        }
        .card(padding: 16)
    }

    private func weekTitle(_ days: [StatsStore.DayStat]) -> String {
        if weekOffset == 0 { return "This week" }
        if weekOffset == 1 { return "Last week" }
        guard let first = days.first?.date else { return "" }
        return "Week of \(first.formatted(.dateTime.month().day()))"
    }

    private var history: some View {
        let sessions = model.stats.recentBreaks(limit: 40)
        return VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Recent breaks")
            if sessions.isEmpty {
                EmptyHint(symbol: "leaf", title: "No breaks yet", message: "Your first one is on its way.")
            } else {
                VStack(spacing: 0) {
                    ForEach(Array(sessions.enumerated()), id: \.offset) { index, session in
                        if index > 0 { Divider() }
                        BreakHistoryRow(session: session)
                    }
                }
            }
        }
        .card(padding: 16)
    }
}

private struct BreakHistoryRow: View {
    let session: Session

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(tint)
                .frame(width: 24, height: 24)
                .background(tint.opacity(0.13), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 12, weight: .medium))
                Text(exercises)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(session.startTime.formatted(.dateTime.weekday(.abbreviated).hour().minute()))
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                Text(Format.duration(session.duration, showSeconds: true))
                    .font(.system(size: 10.5))
                    .foregroundStyle(.tertiary)
            }
            .monospacedDigit()
        }
        .padding(.vertical, 7)
    }

    private var title: String {
        let kind = session.type == "micro_break" ? "Practice" : (session.breakKind == "long" ? "Long break" : "Eye break")
        switch session.outcome {
        case "skipped": return "\(kind) · skipped"
        case "snoozed": return "\(kind) · snoozed"
        case "natural": return "Stepped away"
        default: return kind
        }
    }

    private var exercises: String {
        if session.outcome == "natural" { return "Counted as a break" }
        let names = session.exerciseIDs.split(separator: ",").compactMap { ExerciseLibrary.exercise(id: String($0))?.title }
        return names.isEmpty ? "Rested" : names.joined(separator: " · ")
    }

    private var icon: String {
        switch session.outcome {
        case "skipped": "forward.end"
        case "snoozed": "clock.arrow.circlepath"
        case "natural": "figure.walk"
        default: "leaf"
        }
    }

    private var tint: Color {
        switch session.outcome {
        case "skipped", "snoozed": .secondary
        case "natural": Theme.calm
        default: Theme.accent
        }
    }
}
