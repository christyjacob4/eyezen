import SwiftUI

/// The Today page's hero with Eyezen Pro: the day's rings, each ring's numbers and what's left
/// to close it, the streak of days with every ring closed, and the next award to go for.
struct RingsHero: View {
    let day: Date
    var canShare = true
    let share: () -> Void

    @Environment(AppModel.self) private var model
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let rings = model.rings
        let goals = rings.goals
        let record = rings.record(on: day) ?? RingDay(date: day)
        let dayRings = record.rings(goals)
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .center, spacing: 28) {
                RingsView(rings: dayRings, lineWidth: 17)
                    .frame(width: 196, height: 196)
                metrics(record, rings: dayRings, goals: goals)
                    .frame(minWidth: 210)
                Divider()
                side(compact: false).frame(width: 176)
            }
            // Narrow windows: the streak, next award and Share go in a row underneath.
            VStack(alignment: .leading, spacing: 20) {
                HStack(alignment: .center, spacing: 28) {
                    RingsView(rings: dayRings, lineWidth: 16)
                        .frame(width: 176, height: 176)
                    metrics(record, rings: dayRings, goals: goals)
                }
                Divider()
                side(compact: true)
            }
        }
        .card(padding: 24)
    }

    // MARK: Rings' numbers

    private func metrics(_ record: RingDay, rings: DayRings, goals: RingGoals) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            MetricRow(label: "Focus", color: RingPalette.focus, text: RingPalette.focusText(scheme),
                      value: Format.duration(record.focus), goal: "of \(Format.duration(goals.focus))",
                      note: rings.focus >= 1 ? "Closed" : "\(Format.duration(goals.focus - record.focus)) to go")
            Divider().padding(.vertical, 14)
            MetricRow(label: "Rest", color: RingPalette.rest, text: RingPalette.restText(scheme),
                      value: "\(record.rested)", goal: "of \(goals.rest) breaks",
                      note: rings.rest >= 1 ? "Closed" : "\(goals.rest - record.rested) to go")
            Divider().padding(.vertical, 14)
            MetricRow(label: "Eyes", color: RingPalette.eyes, text: RingPalette.eyesText(scheme),
                      value: "\(record.eyeExercises)", goal: goals.eyes == 1 ? "of 1 exercise" : "of \(goals.eyes) exercises",
                      note: rings.eyes >= 1 ? "Closed" : "\(goals.eyes - record.eyeExercises) to go")
        }
    }

    // MARK: Streak, next award, share

    @ViewBuilder
    private func side(compact: Bool) -> some View {
        if compact {
            HStack(alignment: .center, spacing: 20) { sideContent }
        } else {
            VStack(alignment: .leading, spacing: 16) { sideContent }
        }
    }

    @ViewBuilder
    private var sideContent: some View {
        let streak = model.rings.closedStreak
        Group {
            VStack(alignment: .leading, spacing: 2) {
                Text(streak == 1 ? "1 day" : "\(streak) days")
                    .font(.system(size: 30, weight: .semibold, design: .rounded))
                    .monospacedDigit()
                Text(streak == 0 ? "Close every ring today to start a streak" : "in a row with every ring closed")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            if let next = model.rings.nextAward {
                Button { model.openDashboard(.awards) } label: {
                    HStack(spacing: 10) {
                        PremiumMedal(award: next.award, reservesCountSpace: false)
                            .frame(width: 36, height: 36)
                        VStack(alignment: .leading, spacing: 1) {
                            Text(next.award.title).font(.system(size: 12, weight: .semibold))
                            Text(next.remaining).font(.system(size: 11)).foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 12)
                    .padding(.vertical, 9)
                    .background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
                .buttonStyle(.plain)
                .help("See your awards")
            }
            Button(action: share) {
                Label("Share", systemImage: canShare ? "square.and.arrow.up" : "lock.fill")
            }
            .buttonStyle(BrandButtonStyle())
            .help("Make a picture of your day to share")
        }
    }
}

/// One ring's line in the hero: its colour, name, number against the goal, and what's left.
private struct MetricRow: View {
    let label: String
    let color: Color
    let text: Color
    let value: String
    let goal: String
    let note: String

    var body: some View {
        HStack(alignment: .center, spacing: 14) {
            Circle().fill(color).frame(width: 11, height: 11)
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary)
                HStack(alignment: .firstTextBaseline, spacing: 5) {
                    Text(value)
                        .font(.system(size: 23, weight: .semibold, design: .rounded))
                        .monospacedDigit()
                    Text(goal)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 8)
            Text(note)
                .font(.system(size: 12.5, weight: .medium))
                .foregroundStyle(text)
        }
    }
}

/// "This week": a small set of rings for each day. Clicking a day opens it.
struct WeekRingsStrip: View {
    @Binding var day: Date

    @Environment(AppModel.self) private var model
    private let calendar = Calendar.current

    var body: some View {
        let rings = model.rings
        let goals = rings.goals
        let week = rings.week(containing: day)
        let today = calendar.startOfDay(for: .now)
        let sofar = week.filter { $0.date <= today }
        let closed = sofar.filter { $0.rings(goals).allClosed }.count
        VStack(alignment: .leading, spacing: 12) {
            SectionHeader(title: calendar.isDate(day, equalTo: today, toGranularity: .weekOfYear) ? "This week" : "That week",
                          trailing: sofar.isEmpty ? nil : "\(closed) of \(sofar.count) days with every ring closed")
            HStack(spacing: 8) {
                ForEach(week, id: \.date) { record in
                    let future = record.date > today
                    let selected = calendar.isDate(record.date, inSameDayAs: day)
                    let dayRings = record.rings(goals)
                    Button { day = record.date } label: {
                        VStack(spacing: 5) {
                            Text(record.date.formatted(.dateTime.weekday(.abbreviated)))
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(.secondary)
                            RingsView(rings: dayRings, lineWidth: 5.5)
                                .frame(width: 50, height: 50)
                            Text(record.date.formatted(.dateTime.day()))
                                .font(.system(size: 11))
                                .foregroundStyle(.tertiary)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                        .background(selected ? Theme.accent.opacity(0.08) : .clear,
                                    in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 12, style: .continuous)
                                .strokeBorder(selected ? Theme.accent.opacity(0.45) : .clear, lineWidth: 1)
                        )
                        .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .buttonStyle(.plain)
                    .disabled(future)
                    .opacity(future ? 0.5 : 1)
                    .accessibilityLabel(record.date.formatted(.dateTime.weekday(.wide).day().month(.wide))
                                        + (dayRings.allClosed ? ", every ring closed" : ""))
                    .accessibilityAddTraits(selected ? .isSelected : [])
                }
            }
        }
        .card(padding: 16)
    }
}

/// The menu bar panel's rings card, in place of today's three stat tiles.
struct RingsCard: View {
    let open: () -> Void

    @Environment(AppModel.self) private var model
    @Environment(\.colorScheme) private var scheme

    var body: some View {
        let rings = model.rings
        let goals = rings.goals
        let record = rings.record(on: .now) ?? RingDay(date: Calendar.current.startOfDay(for: .now))
        Button(action: open) {
            HStack(spacing: 16) {
                RingsView(rings: rings.today, lineWidth: 9)
                    .frame(width: 84, height: 84)
                VStack(alignment: .leading, spacing: 7) {
                    row("Focus", RingPalette.focusText(scheme), Format.duration(record.focus), "/ \(Format.duration(goals.focus))")
                    row("Rest", RingPalette.restText(scheme), "\(record.rested)", "/ \(goals.rest) breaks")
                    row("Eyes", RingPalette.eyesText(scheme), "\(record.eyeExercises)", "/ \(goals.eyes) exercises")
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Theme.cardFill, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 16, style: .continuous).strokeBorder(Theme.cardStroke))
            .contentShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        }
        .buttonStyle(.plain)
        .help("Open today in the dashboard")
    }

    private func row(_ label: String, _ color: Color, _ value: String, _ goal: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label).font(.system(size: 12.5, weight: .semibold)).foregroundStyle(color)
            Spacer(minLength: 6)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value).font(.system(size: 12.5, weight: .semibold)).monospacedDigit()
                Text(goal).font(.system(size: 12.5)).foregroundStyle(.secondary)
            }
        }
    }
}
