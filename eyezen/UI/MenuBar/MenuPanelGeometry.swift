import CoreGraphics
import Foundation

/// Where the panel under the menu bar item sits, in global screen coordinates (origin at
/// the bottom left, like `NSScreen.frame`), and where the panel sits inside its window (origin
/// at the top left, like SwiftUI). Pure, so it's unit-tested.
///
/// The panel drops down just below the menu bar, centred under the item and kept on the
/// screen. Its window is a little larger than the panel, for the shadow, and never covers the
/// menu bar, so the item underneath still takes its own clicks.
nonisolated struct MenuPanelLayout: Equatable, Sendable {
    /// The menu bar item's button.
    var item: CGRect
    /// The screen the item is on.
    var screen: CGRect
    /// The menu bar's height on that screen.
    var menuBarHeight: CGFloat

    static let width: CGFloat = 340
    /// Between the bottom of the menu bar and the top of the panel, as macOS leaves under its menus.
    static let gap: CGFloat = 5
    static let cornerRadius: CGFloat = 22
    /// The panel never comes closer than this to the screen's sides.
    static let screenMargin: CGFloat = 8
    /// Room for the shadow beside and below the panel, and a sliver above it.
    static let margin: CGFloat = 30
    static let topMargin: CGFloat = 4

    static let none = MenuPanelLayout(item: .zero, screen: .zero, menuBarHeight: 24)

    /// The panel's left edge on screen.
    var panelMinX: CGFloat {
        let lowest = screen.minX + Self.screenMargin
        let highest = screen.maxX - Self.screenMargin - Self.width
        return min(max(item.midX - Self.width / 2, lowest), max(lowest, highest))
    }

    /// The panel's top edge on screen.
    var panelTop: CGFloat { screen.maxY - menuBarHeight - Self.gap }

    /// The window for a panel this tall.
    func windowFrame(height: CGFloat) -> CGRect {
        CGRect(x: panelMinX - Self.margin, y: panelTop - height - Self.margin,
               width: Self.width + 2 * Self.margin, height: height + Self.margin + Self.topMargin)
    }

    /// The panel inside its window (origin top left).
    func panel(height: CGFloat) -> CGRect {
        CGRect(x: Self.margin, y: Self.topMargin, width: Self.width, height: height)
    }

    /// Where along its top edge the panel grows from: under the middle of the item, from 0
    /// (its left end) to 1 (its right end).
    var anchorX: CGFloat {
        min(1, max(0, (item.midX - panelMinX) / Self.width))
    }
}

/// How the eye in the menu bar looks. Pure, so it's unit-tested.
///
/// Open while focusing, its iris a ring of the time left. It warms to amber over the last
/// minute before a break, closes (lashes and all) for the break, and droops half shut while
/// the timer is paused.
nonisolated struct EyePose: Equatable, Sendable {
    enum Tint: Equatable, Sendable {
        /// The menu bar's own colour.
        case plain
        /// The last minute before a break.
        case warning
        /// Every ring closed today.
        case rings
    }

    /// 1 is wide open, 0 shut.
    var openness: Double
    /// How much of the iris ring is drawn: the time left, from 0 to 1.
    var remaining: Double
    var tint: Tint
    /// Paused: the eye and the time are drawn fainter.
    var dimmed: Bool

    static let warningSeconds: TimeInterval = 60
    static let pausedOpenness = 0.45

    static func make(phase: Phase, paused: Bool, remaining: TimeInterval, duration: TimeInterval,
                     ringsClosed: Bool = false) -> EyePose {
        let left = duration > 0 ? min(1, max(0, remaining / duration)) : 1
        switch phase {
        case .idle:
            return EyePose(openness: 1, remaining: 1, tint: ringsClosed ? .rings : .plain, dimmed: false)
        case .rest:
            return EyePose(openness: 0, remaining: left, tint: .plain, dimmed: false)
        case .focus:
            if paused {
                return EyePose(openness: pausedOpenness, remaining: left, tint: .plain, dimmed: true)
            }
            let tint: Tint = remaining <= warningSeconds ? .warning : ringsClosed ? .rings : .plain
            return EyePose(openness: 1, remaining: left, tint: tint, dimmed: false)
        }
    }

    /// Mid-blink: the same eye, shut for a moment.
    var blinking: EyePose {
        var pose = self
        pose.openness = min(openness, 0.04)
        return pose
    }
}
