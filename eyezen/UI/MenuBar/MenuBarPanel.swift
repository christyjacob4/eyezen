import SwiftUI

/// The popover shown from the menu bar.
struct MenuBarPanel: View {
    @Environment(AppModel.self) private var model
    @State private var summary: ActivitySummary = .empty
    @State private var records: [SegmentRecord] = []
    @State private var breakTimes: [Date] = []

    private var engine: FocusEngine { model.engine }
    private var prefs: Preferences { model.prefs }

    var body: some View {
        VStack(spacing: 16) {
            header
            timer
            controls
            stats
            topApps
            footer
        }
        .padding(16)
        .frame(width: 340)
        .task(id: "\(model.tracker.revision)-\(model.stats.revision)") {
            // Reload on segment changes, and every 30 s for the segment in progress.
            while !Task.isCancelled {
                reloadSummary()
                try? await Task.sleep(for: .seconds(30))
            }
        }
    }

    private func reloadSummary() {
        records = model.tracker.records(on: .now)
        summary = ActivitySummary.make(from: records)
        breakTimes = model.stats.sessions(on: .now)
            .filter { $0.type != "focus" && ($0.outcome == "completed" || $0.outcome == "natural") }
            .map(\.startTime)
    }

    // MARK: Header

    private var header: some View {
        HStack(spacing: 8) {
            Menu {
                Picker("Mode", selection: Binding(get: { prefs.mode }, set: { model.setMode($0) })) {
                    ForEach(FocusMode.allCases) { mode in
                        Label(mode.title, systemImage: mode.symbol).tag(mode)
                    }
                }
                .pickerStyle(.inline)
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: prefs.mode.symbol)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Theme.accent)
                    Text("\(prefs.mode.title) · \(prefs.timerConfig.shortLabel)")
                        .font(.system(size: 12, weight: .medium))
                    Image(systemName: "chevron.down")
                        .font(.system(size: 8, weight: .bold))
                        .foregroundStyle(.secondary)
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 6)
                .contentShape(Capsule())
                .glassEffect(.regular.interactive(), in: .capsule)
            }
            .menuStyle(.button)
            .buttonStyle(.plain)
            .menuIndicator(.hidden)
            .fixedSize()

            Spacer()

            iconButton("chart.bar.xaxis", help: "Dashboard (\(HotKey.modifierSymbols)D)") { model.openDashboard() }
            iconButton("gearshape", help: "Settings") { model.openSettings() }
            Menu {
                Button("Exercises…") { model.openDashboard() }
                Button("Welcome tour…") { model.openOnboarding() }
                Divider()
                Button("Quit Eyezen") { NSApp.terminate(nil) }
                    .keyboardShortcut("q")
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 13, weight: .medium))
                    .frame(width: 28, height: 28)
                    .contentShape(Circle())
            }
            .menuStyle(.button)
            .buttonStyle(.plain)
            .menuIndicator(.hidden)
            .fixedSize()
            .foregroundStyle(.secondary)
        }
    }

    private func iconButton(_ symbol: String, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 13, weight: .medium))
                .frame(width: 28, height: 28)
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .foregroundStyle(.secondary)
        .help(help)
    }

    // MARK: Timer

    private var timer: some View {
        ZStack {
            ProgressRing(progress: engine.progress, lineWidth: 9, tint: ringTint)
            VStack(spacing: 4) {
                Label(statusTitle, systemImage: statusSymbol)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(engine.isPaused ? Theme.warning : .secondary)
                    .labelStyle(.titleAndIcon)
                Text(engine.phase == .idle ? Format.clock(prefs.timerConfig.focus) : Format.clock(engine.remaining))
                    .font(Theme.countdown(40))
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.smooth, value: Int(engine.remaining))
                Text(caption)
                    .font(.system(size: 11))
                    .foregroundStyle(.tertiary)
                    .lineLimit(1)
            }
            .frame(width: 140)
        }
        .frame(width: 168, height: 168)
        .padding(.top, 2)
    }

    private var ringTint: Color {
        if engine.isPaused { return Theme.warning }
        if engine.isOnBreak { return Theme.calm }
        return Theme.accent
    }

    private var statusTitle: String {
        switch engine.phase {
        case .idle: "Ready"
        case .rest(let kind): kind.title
        case .focus: engine.isPaused ? (engine.primaryPauseReason?.label ?? "Paused") : "Focusing"
        }
    }

    private var statusSymbol: String {
        switch engine.phase {
        case .idle: "circle.dashed"
        case .rest: "leaf"
        case .focus: engine.isPaused ? (engine.primaryPauseReason?.symbol ?? "pause.fill") : "eye"
        }
    }

    private var caption: String {
        switch engine.phase {
        case .idle:
            return "until your first break"
        case .rest:
            let step = model.breakPlan?.step(at: engine.phaseDuration - engine.remaining)?.step
            return step?.exercise.title ?? "Rest your eyes"
        case .focus:
            if engine.isPaused { return "Timer is on hold" }
            let at = Format.time(engine.clock.addingTimeInterval(engine.remaining))
            return engine.upcomingBreak == .long ? "long break at \(at)" : "break at \(at)"
        }
    }

    // MARK: Controls

    private var controls: some View {
        GlassEffectContainer(spacing: 8) {
            HStack(spacing: 8) {
                switch engine.phase {
                case .idle:
                    Button { engine.start() } label: {
                        Label("Start focusing", systemImage: "play.fill").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(Theme.accent)

                case .rest:
                    Button { engine.snooze() } label: {
                        Label("Snooze", systemImage: "clock.arrow.circlepath").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glass)
                    .disabled(engine.snoozesLeft == 0)
                    if !prefs.strictMode {
                        Button { engine.skipBreak() } label: {
                            Label("Skip", systemImage: "forward.end.fill").frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.glass)
                    }

                case .focus:
                    let manual = engine.pauseReasons.contains(.manual)
                    Button { model.togglePause() } label: {
                        Label(manual ? "Resume" : "Pause", systemImage: manual ? "play.fill" : "pause.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glass)
                    .disabled(engine.isPaused && !manual)
                    .help("\(HotKey.modifierSymbols)P")

                    Button { engine.startBreak() } label: {
                        Label("Break now", systemImage: "leaf.fill").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glassProminent)
                    .tint(Theme.accent)
                    .help("\(HotKey.modifierSymbols)B")

                    Button { engine.snooze() } label: {
                        Text("+\(prefs.snoozeMinutes)m").frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.glass)
                    .disabled(engine.snoozesLeft == 0)
                    .help(engine.snoozesLeft > 0 ? "Postpone the next break (\(engine.snoozesLeft) left)" : "No snoozes left this cycle")
                }
            }
            .controlSize(.large)
            .labelStyle(.titleAndIcon)
            .font(.system(size: 12, weight: .medium))
        }
    }

    // MARK: Stats

    private var stats: some View {
        let _ = model.stats.revision
        let today = model.stats.today
        let focus = (today?.totalFocusTime ?? 0) + (engine.isFocusing ? engine.focusedSeconds : 0)
        let rested = (today?.breaksCompleted ?? 0) + (today?.naturalBreaks ?? 0)
        let streak = model.stats.currentStreak()
        return HStack(spacing: 8) {
            StatTile(title: "Focus", value: Format.duration(focus), symbol: "scope", tint: Theme.accent)
            StatTile(title: "Breaks", value: "\(rested)/\(prefs.dailyBreakGoal)", symbol: "leaf", tint: Theme.calm)
            StatTile(title: "Streak", value: streak == 1 ? "1 day" : "\(streak) days", symbol: "flame", tint: .orange)
        }
    }

    // MARK: Top apps

    @ViewBuilder
    private var topApps: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Top apps today", trailing: summary.total > 0 ? Format.duration(summary.total) : nil)
            if !prefs.trackingEnabled {
                Button("Turn on activity insights") { prefs.trackingEnabled = true }
                    .buttonStyle(.link)
                    .font(.system(size: 12))
            } else if summary.apps.isEmpty {
                EmptyHint(symbol: "chart.bar", title: "Nothing yet", message: "Your apps and sites will show up here.")
            } else {
                RhythmRibbon(records: records, breaks: breakTimes,
                             range: RhythmRibbon.dayRange(for: .now, records: records, breaks: breakTimes),
                             stripHeight: 12, showsHours: false)
                    .padding(.bottom, 2)
                let top = summary.apps.prefix(4)
                let maxDuration = top.first?.duration ?? 1
                ForEach(top) { app in
                    UsageRow(
                        title: app.appName,
                        subtitle: app.subtitle,
                        duration: app.duration,
                        fraction: app.duration / maxDuration,
                        tint: app.category.color
                    ) {
                        AppIcon(bundleID: app.bundleID, size: 22)
                    }
                }
            }
        }
    }

    // MARK: Footer

    private var footer: some View {
        HStack {
            let reasons = model.smartPause.active.filter { $0 != .schedule }.sorted { $0.priority < $1.priority }
            if let reason = reasons.first {
                Label(reason.label, systemImage: reason.symbol)
                    .foregroundStyle(Theme.warning)
            } else {
                Label("Smart pause on", systemImage: "checkmark.shield")
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button {
                model.openDashboard()
            } label: {
                HStack(spacing: 3) {
                    Text("Dashboard")
                    Image(systemName: "arrow.right").font(.system(size: 9, weight: .semibold))
                }
            }
            .buttonStyle(.plain)
            .foregroundStyle(Theme.accent)
        }
        .font(.system(size: 11, weight: .medium))
    }
}

extension String {
    var nilIfEmpty: String? { isEmpty ? nil : self }
}
