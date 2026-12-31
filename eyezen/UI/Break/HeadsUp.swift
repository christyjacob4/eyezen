import AppKit
import SwiftUI

/// The colours of the heads-up: one of Eyezen's own, or the scene that's about to show.
nonisolated enum HeadsUpLook: String, CaseIterable, Identifiable, Sendable {
    case cream, ink, sky, leaf, sun, scene

    var id: String { rawValue }

    var title: String {
        switch self {
        case .cream: "Cream"
        case .ink: "Ink"
        case .sky: "Sky"
        case .leaf: "Leaf"
        case .sun: "Sun"
        case .scene: "Match the scene"
        }
    }

    struct Colors: Equatable, Sendable {
        let ground: UInt32
        let text: UInt32
        /// The row of dots that goes out as the time does.
        let dots: UInt32
        /// How strongly the text's colour tints the buttons.
        let wash: Double
        var isDark: Bool { text == Ink.cream }
    }

    func colors(for theme: BreakTheme) -> Colors {
        switch self {
        case .cream: Colors(ground: Ink.cream, text: Ink.ink, dots: Ink.deep, wash: 0.09)
        case .ink: Colors(ground: Ink.ink, text: Ink.cream, dots: Ink.sun, wash: 0.14)
        case .sky: Colors(ground: Ink.sky, text: Ink.ink, dots: Ink.ink, wash: 0.1)
        case .leaf: Colors(ground: Ink.leaf, text: Ink.ink, dots: Ink.ink, wash: 0.13)
        case .sun: Colors(ground: Ink.sun, text: Ink.ink, dots: Ink.ink, wash: 0.1)
        case .scene:
            if let scene = BreakScene.scene(theme) {
                Colors(ground: scene.ground, text: scene.text, dots: scene.text, wash: 0.13)
            } else {
                HeadsUpLook.ink.colors(for: theme)
            }
        }
    }
}

/// What a heads-up says.
struct HeadsUp {
    let breakTitle: String
    /// "look into the distance"
    let next: String
    let deadline: Date
    /// How long it's up for, all told.
    let length: TimeInterval
    /// Nil when there are no snoozes left.
    let snoozeMinutes: Int?
    let colors: HeadsUpLook.Colors
    var start: () -> Void = {}
    var snooze: () -> Void = {}

    /// "1 minute", "30 seconds"
    var wait: String {
        let seconds = Int(length.rounded())
        let (count, unit) = seconds >= 60 && seconds % 60 == 0 ? (seconds / 60, "minute") : (seconds, "second")
        return "\(count) \(unit)\(count == 1 ? "" : "s")"
    }
}

/// A small card of Eyezen's own before each break, under the menu bar at the right. It needs no
/// permission, and never takes the keyboard from the app you're in.
struct HeadsUpView: View {
    let card: HeadsUp

    static let width: CGFloat = 360

    var body: some View {
        let text = Color(hex: UInt(card.colors.text))
        VStack(spacing: 14) {
            HStack(alignment: .top, spacing: 12) {
                tile
                VStack(alignment: .leading, spacing: 3) {
                    HStack(alignment: .firstTextBaseline) {
                        Text("\(card.breakTitle) in \(card.wait)").font(.system(size: 15, weight: .semibold))
                        Spacer(minLength: 8)
                        TimelineView(.periodic(from: card.deadline, by: 1)) { context in
                            Text(Format.clock(max(0, card.deadline.timeIntervalSince(context.date).rounded())))
                                .font(.system(size: 13))
                                .monospacedDigit()
                                .opacity(0.72)
                        }
                    }
                    Text("Next: \(card.next).").font(.system(size: 13)).opacity(0.8)
                }
                .padding(.top, 3)
            }
            HStack(spacing: 8) {
                HeadsUpButton(title: "Start now", text: text, wash: card.colors.wash, action: card.start)
                if let minutes = card.snoozeMinutes {
                    HeadsUpButton(title: "Snooze \(minutes) min", text: text, wash: card.colors.wash, action: card.snooze)
                }
            }
            TimelineView(.periodic(from: card.deadline, by: 0.5)) { context in
                timeRow(left: max(0, card.deadline.timeIntervalSince(context.date)) / max(card.length, 1))
            }
        }
        .foregroundStyle(text)
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 12)
        .frame(width: Self.width)
        .background(Color(hex: UInt(card.colors.ground)), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .accessibilityElement(children: .contain)
        .accessibilityLabel("Eyezen: \(card.breakTitle.lowercased()) soon")
    }

    /// The app icon, the other way round on dark grounds.
    private var tile: some View {
        let (ground, mark) = card.colors.isDark ? (Paint.cream, Paint.ink) : (Paint.ink, Paint.cream)
        return RoundedRectangle(cornerRadius: 10, style: .continuous)
            .fill(ground)
            .overlay {
                StatusItemArt.path(.logo, time: nil)
                    .offsetBy(dx: -StatusItemArt.inset.width, dy: -StatusItemArt.inset.height)
                    .applying(CGAffineTransform(scaleX: 1.95, y: 1.95))
                    .fill(mark)
                    .frame(width: StatusItemArt.markWidth * 1.95, height: StatusItemArt.rowsHeight * 1.95)
            }
            .frame(width: 44, height: 44)
            .accessibilityHidden(true)
    }

    private func timeRow(left: Double) -> some View {
        Canvas { context, size in
            let count = 30, pitch = size.width / CGFloat(count)
            for i in 0..<count {
                // They go out from the right, each shrinking as its moment passes.
                let share = min(1, max(0, left * Double(count) - Double(i)))
                var dot = Path()
                dot.addDot(CGPoint(x: (CGFloat(i) + 0.5) * pitch, y: size.height / 2), 1.8 + 2.2 * share)
                context.fill(dot, with: .color(Color(hex: UInt(card.colors.dots)).opacity(0.35 + 0.65 * share)))
            }
        }
        .frame(height: 4)
        .accessibilityHidden(true)
    }
}

private struct HeadsUpButton: View {
    let title: String
    let text: Color
    let wash: Double
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .medium))
                .frame(maxWidth: .infinity)
                .frame(height: 36)
                .background(text.opacity(hovering ? wash * 1.7 : wash), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.15), value: hovering)
    }
}

extension String {
    /// "Look into the distance" in the middle of a sentence.
    var lowercasedFirst: String { prefix(1).lowercased() + dropFirst() }
}

// MARK: - Its window

final class HeadsUpController {
    private final class Panel: NSPanel {
        // It takes clicks without taking the keyboard.
        override var canBecomeKey: Bool { false }
    }

    private final class Host: NSHostingView<HeadsUpView> {
        // The first click lands on the button, though the panel is never the key window.
        override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
    }

    private var panel: Panel?
    private var timer: Task<Void, Never>?

    var isVisible: Bool { panel != nil }

    func show(_ card: HeadsUp) {
        hide(animated: false)
        guard let screen = NSScreen.main ?? NSScreen.screens.first else { return }
        let host = Host(rootView: HeadsUpView(card: card))
        let size = host.fittingSize
        let place = NSRect(x: screen.visibleFrame.maxX - size.width - 12, y: screen.visibleFrame.maxY - size.height - 12, width: size.width, height: size.height)
        let still = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion

        let panel = Panel(contentRect: still ? place : place.offsetBy(dx: 0, dy: 12), styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.animationBehavior = .none
        panel.contentView = host
        panel.alphaValue = 0
        panel.orderFrontRegardless()
        self.panel = panel
        NSAnimationContext.runAnimationGroup { context in
            context.duration = still ? 0.2 : 0.5
            context.timingFunction = CAMediaTimingFunction(controlPoints: 0.22, 1, 0.36, 1)
            panel.animator().alphaValue = 1
            panel.animator().setFrame(place, display: true)
        }
        NSAccessibility.post(element: panel, notification: .announcementRequested,
                             userInfo: [.announcement: "\(card.breakTitle) in \(card.wait)", .priority: NSAccessibilityPriorityLevel.medium.rawValue])
        // The break takes it away. If the timer was held in the meantime, its own end does.
        timer = Task { [weak self] in
            try? await Task.sleep(for: .seconds(max(0, card.deadline.timeIntervalSinceNow) + 1))
            if !Task.isCancelled { self?.hide() }
        }
    }

    func hide(animated: Bool = true) {
        timer?.cancel()
        timer = nil
        guard let panel else { return }
        self.panel = nil
        guard animated else { return panel.close() }
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.35
            panel.animator().alphaValue = 0
        }, completionHandler: { MainActor.assumeIsolated { panel.close() } })
    }
}
