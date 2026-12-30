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
            HStack(alignment: .top, spacing: 12) {
                BigStat(title: "Breaks this week", value: "\(rested)", paint: Paint.sun, caption: "\(skipped) skipped")
                BigStat(title: "Taken vs. due", value: rested + skipped > 0 ? Format.percent(Double(rested) / Double(rested + skipped)) : "–",
                        paint: Paint.sky, caption: "Completed or away")
                BigStat(title: "Streak", value: "\(model.stats.currentStreak()) days", paint: Paint.leaf, caption: "Days with at least one break")
                BigStat(title: "Avg. focus / day", value: Format.duration(focus / Double(activeDays)), paint: Paint.pale,
                        caption: "Across active days")
            }
            .fixedSize(horizontal: false, vertical: true)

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
                Text("Best day: \(best.date.formatted(.dateTime.weekday(.wide).month().day())), \(Format.duration(best.totalFocusTime)) focused")
                    .font(.system(size: 12))
                    .foregroundStyle(.soft)
            }
        }
        .display(padding: 20)
    }

    private func weekChart(_ days: [StatsStore.DayStat]) -> some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(weekTitle(days)).title(17)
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
            HStack(alignment: .top, spacing: 14) {
                ForEach(days) { day in
                    BreakTally(day: day, goal: model.prefs.dailyBreakGoal)
                        .frame(maxWidth: .infinity)
                }
            }
            HStack(spacing: 14) {
                key("Taken", Paint.leaf)
                key("Away", Color(hex: 0x7FA8F2))
                key("Skipped", Theme.unlit)
                Spacer()
                Text("A dot is a break, up to your goal of \(model.prefs.dailyBreakGoal)").lineLimit(1)
            }
            .font(.system(size: 11.5))
            .foregroundStyle(.soft)
        }
        .card(padding: 16)
    }

    private func key(_ title: String, _ color: Color) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 9, height: 9)
            Text(title)
        }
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
                        if index > 0 { Hairline() }
                        BreakHistoryRow(session: session)
                    }
                }
            }
        }
        .card(padding: 16)
    }
}

/// A day's breaks, five to a row and a dot each: the ones you took, the ones you were away for,
/// the ones you skipped, then what's left of the goal.
private struct BreakTally: View {
    let day: StatsStore.DayStat
    let goal: Int

    var body: some View {
        let total = day.completed + day.natural + day.skipped
        let count = max(goal, total)
        let rows = max(3, Int((Double(max(count, 1)) / 5).rounded(.up)))
        let future = day.date > .now
        VStack(alignment: .leading, spacing: 8) {
            Canvas { context, size in
                let pitch = size.width / 5
                var taken = Path(), away = Path(), skipped = Path(), left = Path()
                for index in 0..<count {
                    // From the bottom row up, like a jar filling.
                    let centre = CGPoint(x: (CGFloat(index % 5) + 0.5) * pitch, y: size.height - (CGFloat(index / 5) + 0.5) * pitch)
                    if index < day.completed { taken.addDot(centre, pitch * 0.84) }
                    else if index < day.completed + day.natural { away.addDot(centre, pitch * 0.84) }
                    else if index < total { skipped.addDot(centre, pitch * 0.84) }
                    else { left.addDot(centre, pitch * 0.26) }
                }
                context.fill(taken, with: .color(Paint.leaf))
                context.fill(away, with: .color(Color(hex: 0x7FA8F2)))
                context.fill(skipped, with: .color(Theme.unlit))
                context.fill(left, with: .color(Theme.unlit.opacity(future ? 0.6 : 1)))
            }
            .aspectRatio(5 / CGFloat(rows), contentMode: .fit)
            .frame(maxWidth: 110)
            HStack(alignment: .firstTextBaseline, spacing: 5) {
                Text(day.date.formatted(.dateTime.weekday(.abbreviated))).font(.system(size: 12))
                if !future { Text("\(day.rested)").font(.system(size: 12)).monospacedDigit().foregroundStyle(.soft) }
            }
        }
        .frame(maxHeight: .infinity, alignment: .bottom)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(day.date.formatted(.dateTime.weekday(.wide))): \(day.completed) breaks taken, \(day.natural) away, \(day.skipped) skipped")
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
                .background(tint.opacity(0.15), in: Circle())
            VStack(alignment: .leading, spacing: 2) {
                Text(title).font(.system(size: 12, weight: .medium))
                Text(exercises)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.faint)
                    .lineLimit(1)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 2) {
                Text(session.startTime.formatted(.dateTime.weekday(.abbreviated).hour().minute()))
                    .font(.system(size: 11))
                    .foregroundStyle(.soft)
                Text(Format.duration(session.duration, showSeconds: true))
                    .font(.system(size: 10.5))
                    .foregroundStyle(.faint)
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
        case "skipped", "snoozed": Theme.quiet
        case "natural": Theme.calm
        default: Theme.accent
        }
    }
}
