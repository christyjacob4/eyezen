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

/// The notch island. Collapsed, it's the notch itself, with an optional ring and countdown
/// on either side. Open, it grows out of the notch into a small panel with the timer,
/// the controls and today's numbers.
struct IslandView: View {
    @Environment(AppModel.self) private var model
    let state: IslandState

    private var layout: IslandLayout { state.layout }

    /// The ears only appear while the timer is running or paused.
    private var showsEars: Bool { state.showsEars && model.engine.phase != .idle }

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
        let size = expanded ? layout.expandedSize : layout.collapsedSize(ears: showsEars)
        let shape = IslandShape(shoulder: expanded ? 14 : 6, corner: expanded ? 30 : 10)
        return shape
            .fill(.black)
            .frame(width: size.width, height: size.height)
            .overlay(alignment: .top) {
                ZStack(alignment: .top) {
                    ears
                        .opacity(expanded ? 0 : 1)
                    IslandPanelContent(notch: layout.notch.size)
                        .frame(width: layout.expandedSize.width, height: layout.expandedSize.height)
                        .opacity(expanded ? 1 : 0)
                        .blur(radius: expanded ? 0 : 8)
                        .animation(expanded ? .easeOut(duration: 0.22).delay(0.08) : .easeOut(duration: 0.1), value: expanded)
                }
                .frame(width: size.width, height: size.height, alignment: .top)
                .clipShape(shape)
            }
            .shadow(color: .black.opacity(expanded ? 0.4 : 0), radius: 16, y: 8)
            // Without a notch there's nothing to blend into, so the strip stays invisible until it opens.
            .opacity(layout.hasNotch || expanded ? 1 : 0)
            .accessibilityElement(children: .contain)
            .accessibilityLabel("Eyezen")
    }

    // MARK: Ears

    @ViewBuilder
    private var ears: some View {
        if showsEars {
            let engine = model.engine
            let status = TimerStatus(model: model)
            // Each ear's content sits clear of the pill's curved shoulder on its outer edge.
            let shoulder: CGFloat = 6
            HStack(spacing: 0) {
                ProgressRing(progress: engine.progress, lineWidth: 2.4, tint: status.tint, track: .white.opacity(0.2))
                    .frame(width: 14, height: 14)
                    .frame(width: IslandLayout.earWidth - shoulder)
                    .padding(.leading, shoulder)
                Spacer(minLength: layout.notch.width)
                Group {
                    if engine.isPaused {
                        Image(systemName: "pause.fill").font(.system(size: 10, weight: .bold))
                            .foregroundStyle(Theme.warning)
                    } else {
                        Text(status.clock)
                            .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(.white)
                    }
                }
                .frame(width: IslandLayout.earWidth - shoulder)
                .padding(.trailing, shoulder)
            }
            // Pinned to the pill's width: the hidden panel content beside it is wider.
            .frame(width: layout.collapsedSize(ears: true).width, height: layout.notch.height)
        }
    }
}

/// The open island: mode and status beside the camera, the timer with its controls,
/// and today's focus and breaks.
private struct IslandPanelContent: View {
    @Environment(AppModel.self) private var model
    let notch: CGSize

    var body: some View {
        let engine = model.engine
        let prefs = model.prefs
        let status = TimerStatus(model: model)
        VStack(spacing: 0) {
            // Either side of the camera housing.
            HStack(spacing: 0) {
                Label(prefs.mode.title, systemImage: prefs.mode.symbol)
                    .labelStyle(.titleAndIcon)
                    .foregroundStyle(.white.opacity(0.9))
                    .frame(maxWidth: .infinity, alignment: .leading)
                Color.clear.frame(width: notch.width + 12)
                HStack(spacing: 5) {
                    Circle().fill(status.tint).frame(width: 6, height: 6)
                    Text(status.title).foregroundStyle(.white.opacity(0.9))
                }
                .frame(maxWidth: .infinity, alignment: .trailing)
            }
            .font(.system(size: 12, weight: .medium))
            .lineLimit(1)
            .frame(height: notch.height)
            .padding(.horizontal, 22)

            HStack(spacing: 16) {
                ZStack {
                    ProgressRing(progress: engine.progress, lineWidth: 5, tint: status.tint, track: .white.opacity(0.12))
                    Text(status.clock)
                        .font(Theme.countdown(16))
                        .foregroundStyle(.white)
                        .contentTransition(.numericText(countsDown: true))
                        .animation(.smooth, value: Int(engine.remaining))
                }
                .frame(width: 66, height: 66)

                VStack(alignment: .leading, spacing: 9) {
                    Text(status.caption.prefix(1).uppercased() + status.caption.dropFirst())
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white)
                        .lineLimit(1)
                    TimerControls(controlSize: .small, islandStyle: true)
                }
            }
            .padding(.horizontal, 22)
            .padding(.top, 10)

            Spacer(minLength: 0)

            today
                .padding(.horizontal, 24)
                .padding(.bottom, 13)
        }
    }

    private var today: some View {
        let _ = model.stats.revision
        let engine = model.engine
        let today = model.stats.today
        let focus = (today?.totalFocusTime ?? 0) + (engine.isFocusing ? engine.focusedSeconds : 0)
        let rested = (today?.breaksCompleted ?? 0) + (today?.naturalBreaks ?? 0)
        return HStack {
            Label("\(Format.duration(focus)) focused today", systemImage: "scope")
            Spacer()
            // Past the goal, "21 of 12" reads like an error; say the goal is met, as Today does.
            let goal = model.prefs.dailyBreakGoal
            Label(rested >= goal ? "\(rested) breaks, goal met" : "\(rested) of \(goal) breaks", systemImage: "leaf")
        }
        .font(.system(size: 11, weight: .medium))
        .foregroundStyle(.white.opacity(0.6))
        .labelStyle(.titleAndIcon)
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
