import Observation
import SwiftUI

/// What the island draws. The controller owns it and the view observes it.
@Observable
final class StatusIslandState {
    enum Presentation: Equatable { case closed, open, celebrating }

    var layout: StatusIslandLayout = .none
    var presentation: Presentation = .closed
    /// What the island shows while it's out: the panel, or the celebration. It stays put while
    /// the island closes, so the content doesn't swap as it shrinks away.
    var content: Presentation = .open
    /// The black pill is on screen (it fades in over the item at the start, and out at the end).
    var visible = false
    /// Cross-fade instead of growing, for Reduce Motion.
    var reduceMotion = false
    /// The content's height, top row included, as last laid out.
    var contentHeight: CGFloat = 420

    // Today's apps, loaded when the island opens and as they change while it's open.
    var summary: ActivitySummary = .empty
    var records: [SegmentRecord] = []
    var breakTimes: [Date] = []

    @ObservationIgnored var close: () -> Void = {}
    /// From the celebration to the full panel, when it's clicked.
    @ObservationIgnored var expand: () -> Void = {}

    var expanded: Bool { presentation != .closed }

    func reloadToday(_ model: AppModel) {
        records = model.tracker.records(on: .now)
        summary = ActivitySummary.make(from: records)
        breakTimes = model.stats.sessions(on: .now)
            .filter { $0.type != "focus" && ($0.outcome == "completed" || $0.outcome == "natural") }
            .map(\.startTime)
    }
}

/// The hosting view's root: always dark, since the island is black.
struct StatusIslandRoot: View {
    let state: StatusIslandState
    let model: AppModel

    var body: some View {
        StatusIslandView(state: state)
            .environment(model)
            .environment(\.colorScheme, .dark)
            // The panel isn't always key, but its controls should look ready to use.
            .environment(\.controlActiveState, .key)
    }
}

/// The island. Closed, it's a black pill exactly over the menu bar item, holding a white copy
/// of the item. Opening, the pill grows down and out into a panel that hangs from the top of
/// the screen, curving into the menu bar at its shoulders like the notch does, while the
/// content comes into focus behind the growing edge. The item stays where it was, in the
/// top row, so the menu bar item seems to become the island.
struct StatusIslandView: View {
    let state: StatusIslandState

    var body: some View {
        let layout = state.layout
        let expanded = state.expanded
        let island = layout.island(height: max(layout.menuBarHeight + 60, state.contentHeight))
        let frame = expanded ? island : layout.pill
        let top = expanded ? 0 : frame.height / 2
        let bottom = expanded ? StatusIslandLayout.bottomCorner : frame.height / 2
        let outline = UnevenRoundedRectangle(topLeadingRadius: top, bottomLeadingRadius: bottom,
                                             bottomTrailingRadius: bottom, topTrailingRadius: top,
                                             style: .continuous)

        ZStack(alignment: .topLeading) {
            shoulders(island: island, expanded: expanded)

            ZStack(alignment: .topLeading) {
                Color.black
                StatusIslandContent(state: state)
                    .frame(width: island.width)
                    .fixedSize(horizontal: false, vertical: true)
                    .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { state.contentHeight = $0 }
                    .allowsHitTesting(expanded)
                    .opacity(expanded ? 1 : 0)
                    .blur(radius: expanded && !state.reduceMotion ? 0 : 8)
                    .scaleEffect(expanded || state.reduceMotion ? 1 : 0.97, anchor: .top)
                    .animation(expanded ? .easeOut(duration: 0.3).delay(0.08) : .easeOut(duration: 0.1), value: expanded)
                    // Held still on screen while the outline grows around it.
                    .offset(x: island.minX - frame.minX, y: island.minY - frame.minY)
            }
            .frame(width: frame.width, height: frame.height, alignment: .topLeading)
            .clipShape(outline)
            .contentShape(outline)
            .shadow(color: .black.opacity(expanded ? 0.35 : 0), radius: 18, y: 10)
            .offset(x: frame.minX, y: frame.minY)

            // The item, in white, exactly where it sits in the menu bar. A click on it closes
            // the island, as a click on the item would.
            LiveStatusLabel(blinks: false)
                .frame(width: layout.itemInWindow.width, height: layout.itemInWindow.height)
                .contentShape(Rectangle())
                .onTapGesture { state.close() }
                .offset(x: layout.itemInWindow.minX, y: layout.itemInWindow.minY)
        }
        .opacity(state.visible ? 1 : 0)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Eyezen")
    }

    /// Where the open island meets the top of the screen, it curves out into the menu bar.
    private func shoulders(island: CGRect, expanded: Bool) -> some View {
        let size = StatusIslandLayout.shoulder
        return ZStack(alignment: .topLeading) {
            ShoulderShape(side: .leading).fill(.black)
                .frame(width: size, height: size)
                .offset(x: island.minX - size, y: island.minY)
            ShoulderShape(side: .trailing).fill(.black)
                .frame(width: size, height: size)
                .offset(x: island.maxX, y: island.minY)
        }
        .opacity(expanded ? 1 : 0)
        .animation(expanded ? .easeOut(duration: 0.14).delay(0.2) : .easeOut(duration: 0.05), value: expanded)
    }
}

/// The sliver between the top of the screen, the island's side and an inward curve.
nonisolated private struct ShoulderShape: Shape {
    enum Side { case leading, trailing }
    var side: Side

    func path(in rect: CGRect) -> Path {
        var path = Path()
        switch side {
        case .leading:
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
            path.addQuadCurve(to: CGPoint(x: rect.minX, y: rect.minY), control: CGPoint(x: rect.maxX, y: rect.minY))
        case .trailing:
            path.move(to: CGPoint(x: rect.minX, y: rect.minY))
            path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
            path.addQuadCurve(to: CGPoint(x: rect.minX, y: rect.maxY), control: CGPoint(x: rect.minX, y: rect.minY))
        }
        path.closeSubpath()
        return path
    }
}

// MARK: - Content

/// Everything in the open island: status and buttons either side of the item, the timer, its
/// controls, today's rings and apps, and smart pause.
private struct StatusIslandContent: View {
    @Environment(AppModel.self) private var model
    let state: StatusIslandState

    static let padding: CGFloat = 18

    private var engine: FocusEngine { model.engine }
    private var prefs: Preferences { model.prefs }

    var body: some View {
        VStack(spacing: 0) {
            topRow
                .frame(height: state.layout.menuBarHeight)
            if state.content == .celebrating {
                celebration
                    .padding(.horizontal, Self.padding)
                    .padding(.top, 10)
                    .padding(.bottom, 22)
                    .contentShape(Rectangle())
                    .onTapGesture { state.expand() }
            } else {
                panel
            }
        }
        .task(id: "\(state.expanded)-\(model.tracker.revision)-\(model.stats.revision)") {
            // Only while open: the island stays laid out (hidden) the rest of the time.
            guard state.expanded else { return }
            while !Task.isCancelled {
                state.reloadToday(model)
                try? await Task.sleep(for: .seconds(30))
            }
        }
    }

    // MARK: Top row

    /// Either side of the item: what the timer is doing, and the way to the dashboard,
    /// settings and the rest. The buttons take the roomier side when the island is pushed
    /// off-centre by the edge of the screen.
    private var topRow: some View {
        let item = state.layout.itemInIsland
        let left = max(0, item.minX - Self.padding - 10)
        let right = max(0, StatusIslandLayout.width - item.maxX - Self.padding - 10)
        let buttonsLeft = left > right
        return HStack(spacing: 0) {
            Group {
                if buttonsLeft { buttons } else { status }
            }
            .frame(width: left, alignment: .leading)
            Spacer(minLength: 0)
            Group {
                if buttonsLeft { status } else { buttons }
            }
            .frame(width: right, alignment: .trailing)
        }
        .padding(.horizontal, Self.padding)
    }

    @ViewBuilder
    private var status: some View {
        let status = TimerStatus(model: model)
        HStack(spacing: 7) {
            Circle().fill(status.tint).frame(width: 6, height: 6)
            Text(status.title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.white.opacity(0.85))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .accessibilityElement(children: .combine)
    }

    private var buttons: some View {
        HStack(spacing: 6) {
            IslandIconButton(symbol: "chart.bar.xaxis", label: "Dashboard (\(HotKey.modifierSymbols)D)") {
                model.openDashboard()
                state.close()
            }
            IslandIconButton(symbol: "gearshape", label: "Settings") {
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
                IslandIconLabel(symbol: "ellipsis")
            }
            .menuStyle(.button)
            .buttonStyle(.plain)
            .menuIndicator(.hidden)
            .fixedSize()
            .help("More")
        }
    }

    // MARK: Panel

    private var panel: some View {
        VStack(spacing: 16) {
            hero
            StatusIslandControls()
            stats
            topApps
            footer
        }
        .padding(.horizontal, Self.padding)
        .padding(.top, 12)
        .padding(.bottom, 20)
    }

    /// The countdown in its ring, what happens next, and the rhythm.
    private var hero: some View {
        let status = TimerStatus(model: model)
        return HStack(spacing: 14) {
            ZStack {
                ProgressRing(progress: engine.phase == .idle ? 0 : engine.progress, lineWidth: 5,
                             tint: status.tint, track: .white.opacity(0.12))
                Text(status.clock)
                    .font(Theme.countdown(16))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.horizontal, 8)
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.smooth, value: Int(engine.remaining))
            }
            .frame(width: 64, height: 64)

            VStack(alignment: .leading, spacing: 8) {
                Text(status.caption.prefix(1).uppercased() + status.caption.dropFirst())
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                modeMenu
            }
            Spacer(minLength: 0)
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
                    .font(.system(size: 10, weight: .semibold))
                    .foregroundStyle(Theme.accent)
                Text("\(prefs.activeMode.title) · \(prefs.timerConfig.shortLabel)")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(.white.opacity(0.8))
                Image(systemName: "chevron.down")
                    .font(.system(size: 7.5, weight: .bold))
                    .foregroundStyle(.white.opacity(0.45))
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(.white.opacity(0.1), in: Capsule())
            .contentShape(Capsule())
        }
        .menuStyle(.button)
        .buttonStyle(.plain)
        .menuIndicator(.hidden)
        .fixedSize()
        .help("Change the rhythm")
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
                            .background(Theme.accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 6, style: .continuous))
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
                    .foregroundStyle(.white.opacity(0.5))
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
        return HStack(spacing: 16) {
            RingsView(rings: DayRings(focus: 1, rest: 1, eyes: 1), lineWidth: 5.5)
                .frame(width: 54, height: 54)
            VStack(alignment: .leading, spacing: 4) {
                Text("Every ring closed")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                Text(streak > 1 ? "\(streak) days in a row. Your eyes thank you." : "Your eyes thank you.")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.white.opacity(0.65))
            }
            .lineLimit(1)
            .minimumScaleFactor(0.85)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Controls

/// The timer's controls, as capsules on black: pause, break now and snooze while focusing;
/// snooze and skip on a break; start when the timer is off.
private struct StatusIslandControls: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let engine = model.engine
        let prefs = model.prefs
        HStack(spacing: 8) {
            switch engine.phase {
            case .idle:
                control("Start focusing", symbol: "play.fill", prominent: true) { engine.start() }
            case .rest:
                control("Snooze", symbol: "clock.arrow.circlepath") { engine.snooze() }
                    .disabled(engine.snoozesLeft == 0)
                if !prefs.strictModeActive {
                    control("Skip", symbol: "forward.end.fill") { engine.skipBreak() }
                }
            case .focus:
                let manual = engine.pauseReasons.contains(.manual)
                control(manual ? "Resume" : "Pause", symbol: manual ? "play.fill" : "pause.fill") { model.togglePause() }
                    .disabled(engine.isPaused && !manual)
                    .help("\(manual ? "Resume" : "Pause") (\(HotKey.modifierSymbols)P)")
                control("Break now", symbol: "leaf.fill", prominent: true) { engine.startBreak() }
                    .help("Break now (\(HotKey.modifierSymbols)B)")
                Button { engine.snooze() } label: {
                    Text("+\(prefs.snoozeMinutes)m")
                }
                .buttonStyle(IslandButtonStyle())
                .frame(width: 64)
                .disabled(engine.snoozesLeft == 0)
                .help(engine.snoozesLeft > 0 ? "Postpone the next break (\(engine.snoozesLeft) left)" : "No snoozes left this cycle")
            }
        }
    }

    private func control(_ title: String, symbol: String, prominent: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: symbol)
        }
        .buttonStyle(IslandButtonStyle(prominent: prominent))
    }
}

/// A capsule on black, the main action in the accent colour.
private struct IslandButtonStyle: ButtonStyle {
    var prominent = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .labelStyle(.titleAndIcon)
            .font(.system(size: 12.5, weight: .semibold))
            .lineLimit(1)
            .foregroundStyle(prominent ? Color.black : Color.white)
            .frame(maxWidth: .infinity)
            .frame(height: 34)
            .background(prominent ? AnyShapeStyle(Theme.accent) : AnyShapeStyle(.white.opacity(configuration.isPressed ? 0.2 : 0.12)),
                        in: Capsule())
            .contentShape(Capsule())
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .opacity(isEnabled ? 1 : 0.4)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// A small round button in the island's top row.
private struct IslandIconButton: View {
    let symbol: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            IslandIconLabel(symbol: symbol)
        }
        .buttonStyle(.plain)
        .help(label)
        .accessibilityLabel(label)
    }
}

private struct IslandIconLabel: View {
    let symbol: String

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 10.5, weight: .semibold))
            .foregroundStyle(.white.opacity(0.75))
            .frame(width: 24, height: 24)
            .background(.white.opacity(0.1), in: Circle())
            .contentShape(Circle())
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
