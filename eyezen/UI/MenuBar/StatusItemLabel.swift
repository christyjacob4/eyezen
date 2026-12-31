import SwiftUI

/// The menu bar item: Eyezen's mark, whose lines turn to dots as a break gets closer, and the
/// time left in dots beside it. It's on a dark pill while the timer is on.
struct MenuBarLabel: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        let engine = model.engine
        let mark = TimerMark.make(phase: engine.phase, paused: engine.isPaused, remaining: engine.remaining,
                                  duration: engine.phaseDuration)
        let image = StatusItemImage.make(mark, time: time)
        Image(nsImage: image)
            .accessibilityLabel(accessibilityText)
            .task(id: image.size.width) { await fit(to: image.size.width) }
            .task {
                // The label is the one view that's always there, so it hands the model SwiftUI's
                // window opener.
                model.openWindowAction = openWindow
                if !SharedModelContainer.isRunningTests { model.presentFirstRun() }
            }
    }

    /// The item may not exist yet when its label first appears, so this tries for a while.
    private func fit(to width: CGFloat) async {
        for _ in 0..<40 {
            guard !Task.isCancelled, !StatusItemFit.apply(width: width) else { return }
            try? await Task.sleep(for: .milliseconds(250))
        }
    }

    /// The time left, unless it's switched off or the timer hasn't started.
    private var time: String? {
        let engine = model.engine
        guard model.prefs.menuBarShowsTime, engine.phase != .idle else { return nil }
        return Format.clock(engine.remaining)
    }

    private var accessibilityText: String {
        let engine = model.engine
        let time = Format.clock(engine.remaining)
        return switch engine.phase {
        case .idle: "Eyezen"
        case .rest: "Eyezen, on a break, \(time) left"
        case .focus: engine.isPaused ? "Eyezen, paused, \(time) left" : "Eyezen, \(time) until your break"
        }
    }
}

/// The menu bar item as an image, drawn as shapes so it's sharp on every display. On its pill it
/// has its own colours; without one it's a template, so it takes the menu bar's.
enum StatusItemImage {
    static func make(_ mark: TimerMark, time: String?) -> NSImage {
        let isOn = mark.power == .on
        let path = StatusItemArt.path(mark, time: time).cgPath
        let pill = isOn ? StatusItemArt.pill(time: time).cgPath : nil
        let ink = isOn ? NSColor(Paint.cream).cgColor : CGColor(gray: 0, alpha: mark.power == .paused ? StatusItemLabel.pausedOpacity : 1)
        let ground = NSColor(Paint.ink).cgColor
        let image = NSImage(size: StatusItemArt.size(time: time), flipped: true) { _ in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            if let pill {
                context.addPath(pill)
                context.setFillColor(ground)
                context.fillPath()
            }
            context.addPath(path)
            context.setFillColor(ink)
            context.fillPath()
            return true
        }
        image.isTemplate = !isOn
        return image
    }
}

/// The same item as a view, for pictures of a menu bar.
struct StatusItemLabel: View {
    var mark: TimerMark
    var time: String?

    static let pausedOpacity = 0.55

    var body: some View {
        let size = StatusItemArt.size(time: time)
        let isOn = mark.power == .on
        ZStack {
            if isOn { StatusItemArt.pill(time: time).fill(Paint.ink) }
            StatusItemArt.path(mark, time: time)
                .fill(isOn ? AnyShapeStyle(Paint.cream) : AnyShapeStyle(.primary))
                .opacity(mark.power == .paused ? Self.pausedOpacity : 1)
        }
        .frame(width: size.width, height: size.height)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(time.map { "Eyezen, \($0) left" } ?? "Eyezen")
    }
}
