import CoreGraphics
import Foundation

/// Where the island that grows out of the menu bar item sits, in global screen coordinates
/// (origin at the bottom left, like `NSScreen.frame`), and where its parts sit inside its
/// window (origin at the top left, like SwiftUI). Pure, so it's unit-tested.
///
/// Closed, the island is a pill exactly over the menu bar item. Open, it hangs from the top of
/// the screen, centred under the item and kept on the screen, with the item in its top row
/// just where it was in the menu bar.
nonisolated struct StatusIslandLayout: Equatable, Sendable {
    /// The menu bar item's button.
    var item: CGRect
    /// The screen the item is on.
    var screen: CGRect
    /// The menu bar's height on that screen: the island's top row is as tall.
    var menuBarHeight: CGFloat

    static let width: CGFloat = 360
    /// The open island's top corners curve out into the menu bar by this much, like the notch's.
    static let shoulder: CGFloat = 10
    static let bottomCorner: CGFloat = 26
    /// The island never comes closer than this to the screen's sides.
    static let screenMargin: CGFloat = 8
    /// Room around the island for its shadow.
    static let shadowPadding: CGFloat = 32
    /// The tallest the island gets, top row included. Its window is this tall and never
    /// resizes: the island grows inside it, and clicks pass through the clear part.
    static let maxHeight: CGFloat = 700
    /// The closed pill's height: like the highlight macOS draws behind a clicked item.
    static let pillHeight: CGFloat = 22

    static let none = StatusIslandLayout(item: .zero, screen: .zero, menuBarHeight: 24)

    /// The island's left edge on screen: centred under the item, kept clear of the screen's
    /// sides (its shoulders included).
    var islandMinX: CGFloat {
        let lowest = screen.minX + Self.screenMargin + Self.shoulder
        let highest = screen.maxX - Self.screenMargin - Self.shoulder - Self.width
        return min(max(item.midX - Self.width / 2, lowest), max(lowest, highest))
    }

    /// The island's window: as wide as the island plus its shadow, hanging from the top of the screen.
    var windowFrame: CGRect {
        CGRect(x: islandMinX - Self.shadowPadding, y: screen.maxY - Self.maxHeight - Self.shadowPadding,
               width: Self.width + 2 * Self.shadowPadding, height: Self.maxHeight + Self.shadowPadding)
    }

    // MARK: Inside the window (origin top left)

    /// The open island, its top flush with the top of the screen.
    func island(height: CGFloat) -> CGRect {
        CGRect(x: Self.shadowPadding, y: 0, width: Self.width, height: min(height, Self.maxHeight))
    }

    /// The menu bar item, where it is on screen.
    var itemInWindow: CGRect {
        let window = windowFrame
        return CGRect(x: item.minX - window.minX, y: window.maxY - item.maxY, width: item.width, height: item.height)
    }

    /// The closed island: a pill over the item, centred on it.
    var pill: CGRect {
        let frame = itemInWindow
        let height = min(Self.pillHeight, max(frame.height, 1))
        return CGRect(x: frame.minX, y: frame.midY - height / 2, width: frame.width, height: height)
    }

    /// The item's place in the island's top row, measured from the island's left edge.
    var itemInIsland: CGRect {
        itemInWindow.offsetBy(dx: -Self.shadowPadding, dy: 0)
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
