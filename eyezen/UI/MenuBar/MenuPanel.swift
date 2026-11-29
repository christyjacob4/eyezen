import Observation
import SwiftUI

/// What the panel draws. The controller owns it and the view observes it.
@Observable
final class MenuPanelState {
    enum Presentation: Equatable { case closed, open, celebrating }

    var layout: MenuPanelLayout = .none
    var presentation: Presentation = .closed
    /// What the panel shows while it's out: everything, or the celebration. It stays put while
    /// the panel closes, so the content doesn't swap as it fades.
    var content: Presentation = .open
    /// Fade without the spring, for Reduce Motion.
    var reduceMotion = false
    /// The panel's height, as last laid out.
    var contentHeight: CGFloat = 480 {
        didSet { if abs(contentHeight - oldValue) > 0.5 { onContentHeight(contentHeight) } }
    }

    // Today's apps, loaded when the panel opens and as they change while it's open.
    var summary: ActivitySummary = .empty
    var records: [SegmentRecord] = []
    var breakTimes: [Date] = []

    @ObservationIgnored var close: () -> Void = {}
    /// From the celebration to the full panel, when it's clicked.
    @ObservationIgnored var expand: () -> Void = {}
    /// The window follows the panel's height.
    @ObservationIgnored var onContentHeight: (CGFloat) -> Void = { _ in }

    var isOut: Bool { presentation != .closed }

    func reloadToday(_ model: AppModel) {
        records = model.tracker.records(on: .now)
        summary = ActivitySummary.make(from: records)
        breakTimes = model.stats.sessions(on: .now)
            .filter { $0.type != "focus" && ($0.outcome == "completed" || $0.outcome == "natural") }
            .map(\.startTime)
    }
}

/// The hosting view's root.
struct MenuPanelRoot: View {
    let state: MenuPanelState
    let model: AppModel

    var body: some View {
        MenuPanelView(state: state)
            .environment(model)
            // The panel takes the keyboard but never activates Eyezen; its controls should
            // still look ready to use.
            .environment(\.controlActiveState, .key)
    }
}

/// A glass panel that drops down from the menu bar item, in the system's light or dark look.
/// It grows out from under the item with a little spring, and fades back into it on closing.
struct MenuPanelView: View {
    let state: MenuPanelState

    var body: some View {
        let layout = state.layout
        let out = state.isOut
        let still = state.reduceMotion
        let shape = RoundedRectangle(cornerRadius: MenuPanelLayout.cornerRadius, style: .continuous)

        ZStack(alignment: .topLeading) {
            // A click beside the panel, on its shadow, closes it like a click anywhere else.
            Color.clear
                .contentShape(Rectangle())
                .onTapGesture { state.close() }

            MenuPanelContent(state: state)
                .frame(width: MenuPanelLayout.width)
                .fixedSize(horizontal: false, vertical: true)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { state.contentHeight = $0 }
                .glassEffect(.regular, in: shape)
                .shadow(color: .black.opacity(0.16), radius: 20, y: 10)
                .allowsHitTesting(out)
                .scaleEffect(out || still ? 1 : 0.9, anchor: UnitPoint(x: layout.anchorX, y: 0))
                .offset(y: out || still ? 0 : -6)
                .opacity(out ? 1 : 0)
                .offset(x: MenuPanelLayout.margin, y: MenuPanelLayout.topMargin)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
    }
}

// MARK: - Content

/// The timer up top on a card tinted by what it's doing, then today's rings and apps, and
/// smart pause.
private struct MenuPanelContent: View {
    @Environment(AppModel.self) private var model
    let state: MenuPanelState

    private var engine: FocusEngine { model.engine }
    private var prefs: Preferences { model.prefs }

    var body: some View {
        Group {
            if state.content == .celebrating {
                celebration
                    .padding(16)
                    .contentShape(Rectangle())
                    .onTapGesture { state.expand() }
            } else {
                VStack(spacing: 14) {
                    header
                    hero
                    stats
                    topApps
                    footer
                }
                .padding(16)
            }
        }
        .task(id: "\(state.isOut)-\(model.tracker.revision)-\(model.stats.revision)") {
            // Only while it's out: the panel stays laid out, hidden, the rest of the time.
            guard state.isOut else { return }
            while !Task.isCancelled {
                state.reloadToday(model)
                try? await Task.sleep(for: .seconds(30))
            }
        }
    }

    // MARK: Header

    private var header: some View {
        HStack(spacing: 6) {
            modeMenu
            Spacer(minLength: 8)
            iconButton("chart.bar.xaxis", help: "Dashboard (\(HotKey.modifierSymbols)D)") {
                model.openDashboard()
                state.close()
            }
            iconButton("gearshape", help: "Settings") {
                model.openSettings()
                state.close()
            }
            Menu {
                Button("Exercises…") { model.openDashboard(.exercises); state.close() }
                Button("Welcome tour…") { model.openOnboarding(); state.close() }
                if model.license.access != .licensed {
                    Button("Unlock Eyezen Pro…") { model.openSettings(.pro); state.close() }
                }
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
            .help("More")
        }
    }

    private var modeMenu: some View {
        Menu {
            // Custom needs Pro once the free week is over; choosing it then opens Eyezen Pro.
            Picker("Rhythm", selection: Binding(get: { prefs.activeMode }, set: { mode in
                if mode == .custom && !prefs.proUnlocked {
                    model.openSettings(.pro)
                    state.close()
                } else {
                    model.setMode(mode)
                }
            })) {
                ForEach(FocusMode.allCases) { mode in
                    let locked = mode == .custom && !prefs.proUnlocked
                    Label(locked ? "\(mode.title) (Pro)" : mode.title, systemImage: locked ? "lock.fill" : mode.symbol).tag(mode)
                }
            }
            .pickerStyle(.inline)
        } label: {
            HStack(spacing: 6) {
                Image(systemName: prefs.activeMode.symbol)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Theme.accent)
                Text("\(prefs.activeMode.title) · \(prefs.timerConfig.shortLabel)")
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
        .help("Change the rhythm")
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
        .accessibilityLabel(help)
    }

    // MARK: Timer

    /// The countdown in its ring, what it's doing and what's next, and the controls, on a card
    /// tinted green while you focus, teal on a break and amber while paused.
    private var hero: some View {
        let status = TimerStatus(model: model)
        let card = RoundedRectangle(cornerRadius: 16, style: .continuous)
        return VStack(spacing: 14) {
            HStack(spacing: 14) {
                ZStack {
                    ProgressRing(progress: engine.phase == .idle ? 0 : engine.progress, lineWidth: 6, tint: status.tint)
                    Text(status.clock)
                        .font(Theme.countdown(17))
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                        .padding(.horizontal, 8)
                        .contentTransition(.numericText(countsDown: true))
                        .animation(.smooth, value: Int(engine.remaining))
                }
                .frame(width: 72, height: 72)

                VStack(alignment: .leading, spacing: 4) {
                    Label(status.title, systemImage: status.symbol)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(status.tint)
                    Text(status.caption.prefix(1).uppercased() + status.caption.dropFirst())
                        .font(.system(size: 15, weight: .semibold))
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Spacer(minLength: 0)
            }
            TimerControls()
        }
        .padding(14)
        .background(status.tint.opacity(0.09), in: card)
        .overlay(card.strokeBorder(status.tint.opacity(0.18), lineWidth: 1))
        .animation(.easeInOut(duration: 0.4), value: status.title)
    }

    // MARK: Today

    @ViewBuilder
    private var stats: some View {
        // With Pro (or in the free week), today's rings; otherwise today's numbers.
        if prefs.proUnlocked {
            RingsCard()
        } else {
            let _ = model.stats.revision
            let today = model.stats.today
            let focus = (today?.totalFocusTime ?? 0) + (engine.isFocusing ? engine.focusedSeconds : 0)
            let rested = (today?.breaksCompleted ?? 0) + (today?.naturalBreaks ?? 0)
            let streak = model.stats.currentStreak()
            HStack(spacing: 8) {
                StatTile(title: "Focus", value: Format.duration(focus), symbol: "scope", tint: Theme.accent)
                StatTile(title: "Breaks", value: "\(rested)/\(prefs.dailyBreakGoal)", symbol: "leaf", tint: Theme.calm)
                StatTile(title: "Streak", value: streak == 1 ? "1 day" : "\(streak) days", symbol: "flame", tint: .orange)
            }
        }
    }

    @ViewBuilder
    private var topApps: some View {
        let summary = state.summary
        VStack(alignment: .leading, spacing: 10) {
            SectionHeader(title: "Top apps today",
                          trailing: summary.total > 0 && prefs.proUnlocked ? Format.duration(summary.total) : nil)
            if !prefs.proUnlocked {
                // Activity insights are part of Pro: a way in instead of the list.
                Button {
                    model.openSettings(.pro)
                    state.close()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: ProFeature.activityInsights.symbol)
                            .foregroundStyle(Theme.accent)
                            .frame(width: 22, height: 22)
                            .background(Theme.accent.opacity(0.12), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                        VStack(alignment: .leading, spacing: 1) {
                            Text("See where your time goes").font(.system(size: 12, weight: .medium))
                            Text("Apps, sites and focus, with Eyezen Pro").font(.system(size: 11)).foregroundStyle(.secondary)
                        }
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.right").font(.system(size: 10, weight: .semibold)).foregroundStyle(.tertiary)
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            } else if !prefs.trackingEnabled {
                Button("Turn on activity insights") { prefs.trackingEnabled = true }
                    .buttonStyle(.link)
                    .font(.system(size: 12))
            } else if summary.apps.isEmpty {
                EmptyHint(symbol: "chart.bar", title: "Nothing yet", message: "Your apps and sites will show up here.")
            } else {
                RhythmRibbon(records: state.records, breaks: state.breakTimes,
                             range: RhythmRibbon.dayRange(for: .now, records: state.records, breaks: state.breakTimes),
                             stripHeight: 10, showsHours: false)
                    .padding(.bottom, 2)
                let top = summary.apps.prefix(3)
                let longest = top.first?.duration ?? 1
                ForEach(top) { app in
                    UsageRow(title: app.appName, subtitle: app.subtitle, duration: app.duration,
                             fraction: app.duration / longest, tint: app.category.color) {
                        AppIcon(bundleID: app.bundleID, size: 22)
                    }
                }
            }
        }
    }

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
                state.close()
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

    // MARK: Celebration

    /// Every ring closed: the three rings, full, and the streak.
    private var celebration: some View {
        let streak = model.rings.closedStreak
        return HStack(spacing: 14) {
            RingsView(rings: DayRings(focus: 1, rest: 1, eyes: 1), lineWidth: 5.5)
                .frame(width: 52, height: 52)
            VStack(alignment: .leading, spacing: 3) {
                Text("Every ring closed")
                    .font(.system(size: 15, weight: .semibold))
                Text(streak > 1 ? "\(streak) days in a row. Your eyes thank you." : "Your eyes thank you.")
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            .lineLimit(1)
            .minimumScaleFactor(0.85)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Controls

/// Start, pause, break and snooze buttons for whatever the timer is doing.
struct TimerControls: View {
    @Environment(AppModel.self) private var model
    var controlSize: ControlSize = .large

    private var engine: FocusEngine { model.engine }
    private var prefs: Preferences { model.prefs }

    var body: some View {
        GlassEffectContainer(spacing: 8) {
            HStack(spacing: 8) {
                switch engine.phase {
                case .idle:
                    Button { engine.start() } label: {
                        Label("Start focusing", systemImage: "play.fill").frame(maxWidth: .infinity)
                    }
                    .timerButton(prominent: true)
                    .help("Start focusing")

                case .rest:
                    Button { engine.snooze() } label: {
                        Label("Snooze", systemImage: "clock.arrow.circlepath").frame(maxWidth: .infinity)
                    }
                    .timerButton(prominent: false)
                    .disabled(engine.snoozesLeft == 0)
                    .help("Snooze")
                    if !prefs.strictModeActive {
                        Button { engine.skipBreak() } label: {
                            Label("Skip", systemImage: "forward.end.fill").frame(maxWidth: .infinity)
                        }
                        .timerButton(prominent: false)
                        .help("Skip the break")
                    }

                case .focus:
                    let manual = engine.pauseReasons.contains(.manual)
                    Button { model.togglePause() } label: {
                        Label(manual ? "Resume" : "Pause", systemImage: manual ? "play.fill" : "pause.fill")
                            .frame(maxWidth: .infinity)
                    }
                    .timerButton(prominent: false)
                    .disabled(engine.isPaused && !manual)
                    .help("\(manual ? "Resume" : "Pause") (\(HotKey.modifierSymbols)P)")

                    Button { engine.startBreak() } label: {
                        Label("Break now", systemImage: "leaf.fill").frame(maxWidth: .infinity)
                    }
                    .timerButton(prominent: true)
                    .help("Break now (\(HotKey.modifierSymbols)B)")

                    Button { engine.snooze() } label: {
                        Text("+\(prefs.snoozeMinutes)m").frame(maxWidth: .infinity)
                    }
                    .timerButton(prominent: false)
                    .frame(width: 64)
                    .disabled(engine.snoozesLeft == 0)
                    .help(engine.snoozesLeft > 0 ? "Postpone the next break (\(engine.snoozesLeft) left)" : "No snoozes left this cycle")
                }
            }
            .controlSize(controlSize)
            .labelStyle(.titleAndIcon)
            .font(.system(size: controlSize == .large ? 12 : 11, weight: .medium))
        }
    }
}

private extension View {
    @ViewBuilder
    func timerButton(prominent: Bool) -> some View {
        if prominent {
            buttonStyle(.glassProminent).tint(Theme.accent)
        } else {
            buttonStyle(.glass)
        }
    }
}

// MARK: - Timer status

/// What the timer is doing, in words and colour.
struct TimerStatus {
    let model: AppModel

    private var engine: FocusEngine { model.engine }

    var title: String {
        switch engine.phase {
        case .idle: "Ready"
        case .rest(let kind): kind.title
        case .focus: engine.isPaused ? (engine.primaryPauseReason?.label ?? "Paused") : "Focusing"
        }
    }

    var symbol: String {
        switch engine.phase {
        case .idle: "circle.dashed"
        case .rest: "leaf"
        case .focus: engine.isPaused ? (engine.primaryPauseReason?.symbol ?? "pause.fill") : "eye"
        }
    }

    var caption: String {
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

    var tint: Color {
        if engine.isPaused { return Theme.warning }
        if engine.isOnBreak { return Theme.calm }
        return Theme.accent
    }

    /// The countdown, or the length of a focus session before the first start.
    var clock: String {
        engine.phase == .idle ? Format.clock(model.prefs.timerConfig.focus) : Format.clock(engine.remaining)
    }
}
