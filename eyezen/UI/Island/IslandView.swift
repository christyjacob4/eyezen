import SwiftUI

/// The hosting view's root: the island in dark appearance, since it's always black.
struct IslandRoot: View {
    let state: IslandState
    let model: AppModel

    var body: some View {
        IslandView(state: state)
            .environment(model)
            .environment(\.colorScheme, .dark)
            // The panel is never key, but its controls should look ready to use.
            .environment(\.controlActiveState, .key)
    }
}

/// The notch island. Collapsed, it's the notch itself with an optional badge to its left:
/// the time left, faint, warming in colour as the break nears. The badge lights up under the
/// pointer, and a click grows the notch into a small panel with the timer, the controls,
/// today's numbers and a way into the dashboard and settings.
struct IslandView: View {
    @Environment(AppModel.self) private var model
    let state: IslandState

    private var layout: IslandLayout { state.layout }

    private var showsEars: Bool { IslandState.earsVisible(setting: state.showsEars, phase: model.engine.phase) }

    var body: some View {
        Group {
            if state.reduceMotion {
                // Reduce Motion: swap the two states with a cross-fade instead of growing.
                ZStack(alignment: .top) {
                    if state.expanded {
                        pill(expanded: true).transition(.opacity)
                    } else {
                        pill(expanded: false).transition(.opacity)
                    }
                }
            } else {
                pill(expanded: state.expanded)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }

    private func pill(expanded: Bool) -> some View {
        // With no badge to light up, the bare notch peeks out a little under the pointer.
        let peeking = !expanded && !showsEars && state.hovering
        let base = expanded ? layout.expandedSize : layout.collapsedSize(ears: showsEars)
        let size = peeking ? CGSize(width: base.width + IslandLayout.peek.width,
                                    height: base.height + IslandLayout.peek.height) : base
        let shape = IslandShape(shoulder: expanded ? IslandLayout.openShoulder : 6,
                                corner: expanded ? IslandLayout.openCorner : 10)
        return shape
            .fill(.black)
            .frame(width: size.width, height: size.height)
            .overlay(alignment: .top) {
                ZStack(alignment: .top) {
                    // The badge melts away as the pill starts to grow, and settles back in
                    // once it has shrunk.
                    ears
                        .allowsHitTesting(!expanded)
                        .opacity(expanded ? 0 : 1)
                        .blur(radius: expanded ? 3 : 0)
                        .scaleEffect(expanded ? 0.9 : 1)
                        .animation(expanded ? .easeOut(duration: 0.12) : .easeOut(duration: 0.24).delay(0.12), value: expanded)
                    // The panel comes into focus just behind the growing edge.
                    IslandPanelContent(notch: layout.notch.size, celebrating: state.celebrating, dismiss: state.dismiss)
                        .frame(width: layout.expandedSize.width, height: layout.expandedSize.height)
                        .allowsHitTesting(expanded)
                        .opacity(expanded ? 1 : 0)
                        .blur(radius: expanded ? 0 : 6)
                        .scaleEffect(expanded ? 1 : 0.96, anchor: .top)
                        .animation(expanded ? .easeOut(duration: 0.26).delay(0.07) : .easeOut(duration: 0.1), value: expanded)
                    // With no badge, the whole closed notch is the button.
                    if !expanded && !showsEars {
                        Button { state.open() } label: {
                            Color.clear.contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Open Eyezen")
                    }
                }
                .frame(width: size.width, height: size.height, alignment: .top)
                .clipShape(shape)
            }
            .shadow(color: .black.opacity(expanded ? 0.4 : 0), radius: 16, y: 8)
            // Closed, the pill's right edge meets the notch's and the badge sits to the left.
            .offset(x: expanded ? 0 : layout.collapsedOffset(ears: showsEars))
            // Without a notch there's nothing to blend into, so the strip stays invisible until
            // the pointer finds it.
            .opacity(layout.hasNotch || expanded || peeking ? 1 : 0)
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Eyezen")
    }

    // MARK: Badge

    /// Left of the notch: the badge. The right side, where the status items are, stays clear.
    @ViewBuilder
    private var ears: some View {
        if showsEars {
            let engine = model.engine
            // Clear of the pill's curved shoulder on its outer edge.
            let shoulder: CGFloat = 6
            HStack(spacing: 0) {
                Button { state.open() } label: {
                    IslandBadge(time: Format.clock(engine.remaining),
                                tone: .make(phase: engine.phase, paused: engine.isPaused,
                                            remaining: engine.remaining, duration: engine.phaseDuration),
                                highlighted: state.hovering,
                                ringsClosed: model.license.isUnlocked && model.rings.today.allClosed)
                        .frame(width: IslandLayout.earWidth - shoulder)
                        .padding(.leading, shoulder)
                        .frame(maxHeight: .infinity)
                        // The shoulder counts too, so a click anywhere the badge lights up lands.
                        .contentShape(Rectangle())
                }
                .buttonStyle(IslandPressStyle())
                Spacer(minLength: layout.notch.width)
            }
            // Pinned to the pill's width: the hidden panel content beside it is wider.
            .frame(width: layout.collapsedSize(ears: true).width, height: layout.notch.height)
        }
    }
}

/// The closed island's badge: just the time left, with seconds, in the colour `BadgeTone` picks.
/// Under the pointer it sits on a soft capsule at full strength, like a menu bar item, to say
/// a click opens the island.
struct IslandBadge: View {
    var time: String
    var tone: BadgeTone
    var highlighted = false
    /// Every ring closed today: a small lit pupil sits beside the time.
    var ringsClosed = false

    private static let green = Color(hex: 0x4ADE80)
    private static let yellow = Color(hex: 0xFACC15)
    private static let amber = Color(hex: 0xFBBF24)

    private var color: Color {
        switch tone.hue {
        case .paused: .white
        case .rest: Theme.calm
        case .focus(let warmth):
            warmth < 0.5 ? Self.green.mix(with: Self.yellow, by: warmth * 2)
                : Self.yellow.mix(with: Self.amber, by: (warmth - 0.5) * 2)
        }
    }

    var body: some View {
        HStack(spacing: 4) {
            if ringsClosed {
                Circle()
                    .fill(.white)
                    .frame(width: 5, height: 5)
                    .shadow(color: .white.opacity(0.8), radius: 3)
                    .accessibilityHidden(true)
            }
            if tone.hue == .paused {
                Image(systemName: "pause.fill").font(.system(size: 8, weight: .bold))
            }
            Text(time)
                .font(.system(size: 12.5, weight: .medium, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                // Room for "1:05:00" on sessions over an hour.
                .minimumScaleFactor(0.75)
        }
        .foregroundStyle(color.opacity(highlighted ? 1 : tone.opacity))
        .animation(.easeInOut(duration: 0.5), value: tone)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            Capsule()
                .fill(.white.opacity(highlighted ? 0.14 : 0))
                .frame(height: 22)
                .padding(.horizontal, 2)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel((tone.hue == .paused ? "Paused, \(time) left" : "\(time) left")
                            + (ringsClosed ? ", every ring closed" : ""))
        .accessibilityHint("Opens Eyezen")
    }
}

/// The closed island's buttons give a little under the click.
private struct IslandPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.94 : 1)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// The open island: status and the way into the dashboard and settings beside the camera,
/// then one row with the ring, what's next and today's numbers, and the controls.
private struct IslandPanelContent: View {
    @Environment(AppModel.self) private var model
    let notch: CGSize
    /// Open because the last ring just closed: the celebration takes the main row.
    let celebrating: Bool
    /// Closes the island once a button has opened a window.
    let dismiss: () -> Void

    /// From the frame's edge to the content: the curved-in shoulder, then the inset.
    private static let padding = IslandLayout.openShoulder + IslandLayout.contentInset

    var body: some View {
        let engine = model.engine
        let status = TimerStatus(model: model)
        VStack(spacing: 0) {
            // Either side of the camera housing.
            HStack(spacing: 0) {
                HStack(spacing: 7) {
                    Circle().fill(status.tint).frame(width: 6, height: 6)
                    Text(status.title).foregroundStyle(.white.opacity(0.85)).minimumScaleFactor(0.8)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                Color.clear.frame(width: notch.width + 16)
                HStack(spacing: 8) {
                    IslandIconButton(symbol: "chart.bar.xaxis", label: "Open the dashboard (\(HotKey.modifierSymbols)D)") {
                        model.openDashboard()
                        dismiss()
                    }
                    IslandIconButton(symbol: "gearshape", label: "Settings") {
                        model.openSettings()
                        dismiss()
                    }
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .font(.system(size: 12, weight: .medium))
            .lineLimit(1)
            .frame(height: notch.height)
            .padding(.horizontal, Self.padding)

            Group {
                if celebrating {
                    celebration
                        .transition(.opacity.combined(with: .scale(scale: 0.96)))
                } else {
                    timerRow(engine: engine, status: status)
                        .transition(.opacity)
                }
            }
            .padding(.horizontal, Self.padding)
            // A little more room below than above: the bottom corners curve in.
            .padding(.top, 10)
            .padding(.bottom, 24)
            .frame(maxHeight: .infinity, alignment: .top)
        }
    }

    /// The countdown, what comes next, today's rings and the controls.
    private func timerRow(engine: FocusEngine, status: TimerStatus) -> some View {
        HStack(spacing: 14) {
            ZStack {
                ProgressRing(progress: engine.progress, lineWidth: 4, tint: status.tint, track: .white.opacity(0.12))
                Text(status.clock)
                    .font(Theme.countdown(12.5))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                    .padding(.horizontal, 6)
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.smooth, value: Int(engine.remaining))
            }
            .frame(width: 46, height: 46)

            VStack(alignment: .leading, spacing: 4) {
                Text(status.caption.prefix(1).uppercased() + status.caption.dropFirst())
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(.white)
                today
            }
            .lineLimit(1)
            .minimumScaleFactor(0.85)
            .frame(maxWidth: .infinity, alignment: .leading)

            IslandControls()
                .fixedSize()
        }
    }

    /// Every ring closed: the three rings, full, with the lit pupil, and the streak.
    private var celebration: some View {
        let streak = model.rings.closedStreak
        return HStack(spacing: 16) {
            RingsView(rings: DayRings(focus: 1, rest: 1, eyes: 1), lineWidth: 5)
                .frame(width: 50, height: 50)
            VStack(alignment: .leading, spacing: 4) {
                Text("Every ring closed")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundStyle(.white)
                Text(streak > 1 ? "\(streak) days in a row. Your eyes thank you." : "Your eyes thank you.")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(.white.opacity(0.65))
            }
            .lineLimit(1)
            .minimumScaleFactor(0.85)
            Spacer(minLength: 0)
        }
        .frame(height: 46)
        .accessibilityElement(children: .combine)
    }

    /// Today in one line, opening the dashboard: tiny rings and what's left to close with
    /// Pro, focus time and breaks without it.
    @ViewBuilder
    private var today: some View {
        if model.license.isUnlocked {
            ringsLine
        } else {
            summaryLine
        }
    }

    private var ringsLine: some View {
        let rings = model.rings.today
        let open = rings.openCount
        let words = open == 0 ? "Every ring closed" : open == 1 ? "1 ring to close today" : "\(open) rings to close today"
        return Button {
            model.openDashboard()
            dismiss()
        } label: {
            HStack(spacing: 6) {
                RingsView(rings: rings, lineWidth: 1.8, trackOpacity: 0.25)
                    .frame(width: 15, height: 15)
                Text(words)
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .font(.system(size: 11, weight: .medium))
        .foregroundStyle(.white.opacity(0.6))
        .help("Open the dashboard")
        .accessibilityLabel("\(words). Open the dashboard.")
    }

    private var summaryLine: some View {
        let _ = model.stats.revision
        let engine = model.engine
        let today = model.stats.today
        let focus = (today?.totalFocusTime ?? 0) + (engine.isFocusing ? engine.focusedSeconds : 0)
        let rested = (today?.breaksCompleted ?? 0) + (today?.naturalBreaks ?? 0)
        // Past the goal, "21 of 12" reads like an error, so it gets a tick instead, as Today does.
        let goal = model.prefs.dailyBreakGoal
        let breaks: Text = rested >= goal
            ? Text("\(rested) breaks \(Image(systemName: "checkmark"))")
            : Text("\(rested) of \(goal) breaks")
        // The line opens the dashboard, where these numbers come from.
        return Button {
            model.openDashboard()
            dismiss()
        } label: {
            Text("\(Format.duration(focus)) focused · \(breaks)")
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .font(.system(size: 11, weight: .medium))
        .foregroundStyle(.white.opacity(0.55))
        .help("Open the dashboard")
        .accessibilityLabel(rested >= goal
            ? "\(Format.duration(focus)) focused today, \(rested) breaks, goal met. Open the dashboard."
            : "\(Format.duration(focus)) focused today, \(rested) of \(goal) breaks. Open the dashboard.")
    }
}

/// A small round button in the open island's top row.
private struct IslandIconButton: View {
    let symbol: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(.white.opacity(0.75))
                .frame(width: 24, height: 24)
                .background(.white.opacity(0.1), in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(IslandPressStyle())
        .help(label)
        .accessibilityLabel(label)
    }
}

/// The open island's controls, kept to what's worth a glance: pause and a break now while
/// focusing, with the snooze only in the last minute before a break, when it's wanted;
/// snooze and skip during a break; start when the timer is off. Each keeps its name for
/// VoiceOver and as a tooltip.
private struct IslandControls: View {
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
                    control("Skip the break", symbol: "forward.end.fill") { engine.skipBreak() }
                }
            case .focus:
                let manual = engine.pauseReasons.contains(.manual)
                control(manual ? "Resume" : "Pause", symbol: manual ? "play.fill" : "pause.fill") { model.togglePause() }
                    .disabled(engine.isPaused && !manual)
                    .help("\(manual ? "Resume" : "Pause") (\(HotKey.modifierSymbols)P)")
                if !engine.isPaused, engine.snoozesLeft > 0,
                   engine.remaining <= TimeInterval(max(60, prefs.preBreakWarningSeconds)) {
                    Button { engine.snooze() } label: {
                        Text("+\(prefs.snoozeMinutes)m").font(.system(size: 12, weight: .semibold))
                    }
                    .buttonStyle(IslandRoundButtonStyle(wide: true))
                    .help("Postpone the break (\(engine.snoozesLeft) left)")
                    .transition(.scale(scale: 0.6).combined(with: .opacity))
                }
                control("Break now", symbol: "leaf.fill", prominent: true) { engine.startBreak() }
                    .help("Break now (\(HotKey.modifierSymbols)B)")
            }
        }
        .animation(.spring(duration: 0.3, bounce: 0.2), value: engine.remaining <= TimeInterval(max(60, prefs.preBreakWarningSeconds)))
    }

    private func control(_ title: String, symbol: String, prominent: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol).font(.system(size: 12.5, weight: .semibold))
        }
        .buttonStyle(IslandRoundButtonStyle(prominent: prominent))
        .help(title)
        .accessibilityLabel(title)
    }
}

/// Round 32-point buttons on black (a capsule for "+5m"), the main action in the accent colour.
private struct IslandRoundButtonStyle: ButtonStyle {
    var prominent = false
    var wide = false
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(prominent ? Color.black : Color.white)
            .frame(width: wide ? 44 : 32, height: 32)
            .background(prominent ? Theme.accent : Color.white.opacity(0.13), in: Capsule())
            .contentShape(Capsule())
            .scaleEffect(configuration.isPressed ? 0.92 : 1)
            .opacity(isEnabled ? 1 : 0.4)
            .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// The notch's outline: a flat top flush with the screen edge, small inward-curving
/// shoulders where it meets the menu bar, and rounded bottom corners. Both radii
/// animate, so the shape stays a notch as it grows.
nonisolated struct IslandShape: Shape {
    var shoulder: CGFloat
    var corner: CGFloat

    var animatableData: AnimatablePair<CGFloat, CGFloat> {
        get { AnimatablePair(shoulder, corner) }
        set { shoulder = newValue.first; corner = newValue.second }
    }

    func path(in rect: CGRect) -> Path {
        let s = max(0, min(shoulder, rect.width / 4, rect.height / 2))
        let c = max(0, min(corner, (rect.width - 2 * s) / 2, rect.height - s))
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.minY))
        path.addQuadCurve(to: CGPoint(x: rect.minX + s, y: rect.minY + s), control: CGPoint(x: rect.minX + s, y: rect.minY))
        path.addLine(to: CGPoint(x: rect.minX + s, y: rect.maxY - c))
        path.addQuadCurve(to: CGPoint(x: rect.minX + s + c, y: rect.maxY), control: CGPoint(x: rect.minX + s, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX - s - c, y: rect.maxY))
        path.addQuadCurve(to: CGPoint(x: rect.maxX - s, y: rect.maxY - c), control: CGPoint(x: rect.maxX - s, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX - s, y: rect.minY + s))
        path.addQuadCurve(to: CGPoint(x: rect.maxX, y: rect.minY), control: CGPoint(x: rect.maxX - s, y: rect.minY))
        path.closeSubpath()
        return path
    }
}
