import CoreGraphics
import Foundation

/// Finds the notch from what `NSScreen` reports. Pure, so it's unit-tested.
nonisolated enum NotchGeometry {
    /// The camera housing: the gap between the two usable areas at the top of the screen,
    /// as tall as the safe area. Nil when the screen has no notch.
    ///
    /// `topLeft` and `topRight` are `NSScreen.auxiliaryTopLeftArea` and `auxiliaryTopRightArea`.
    /// They come in global screen coordinates; if they look screen-relative (they don't
    /// fall inside the screen), they're shifted by the screen's origin.
    static func notch(screenFrame: CGRect, safeAreaTop: CGFloat, topLeft: CGRect?, topRight: CGRect?) -> CGRect? {
        guard safeAreaTop > 0, let topLeft, let topRight else { return nil }
        let isRelative = topLeft.minX < screenFrame.minX - 0.5 || topLeft.minX > screenFrame.maxX
        let offset = isRelative ? screenFrame.minX : 0
        let left = topLeft.maxX + offset
        let right = topRight.minX + offset
        guard right > left else { return nil }
        return CGRect(x: left, y: screenFrame.maxY - safeAreaTop, width: right - left, height: safeAreaTop)
    }

    /// For displays without a notch: an invisible strip at the top centre, as tall as the menu bar.
    static func strip(screenFrame: CGRect, menuBarHeight: CGFloat, width: CGFloat = 200) -> CGRect {
        let height = max(menuBarHeight, 24)
        return CGRect(x: screenFrame.midX - width / 2, y: screenFrame.maxY - height, width: width, height: height)
    }
}

/// Where the notch island sits and how big it is, in global screen coordinates
/// (origin at the bottom left, like `NSScreen.frame`). Pure, so it's unit-tested.
nonisolated struct IslandLayout: Equatable, Sendable {
    /// The notch, or on a display without one, the strip that stands in for it.
    var notch: CGRect
    /// False for the stand-in strip: then the island is invisible until it opens.
    var hasNotch: Bool

    /// The expanded panel's width and its height below the notch: one row with the ring,
    /// the caption and today's numbers, and the controls.
    static let expandedWidth: CGFloat = 420
    /// Room either side of the notch in the open panel's top row, for the status and the
    /// dashboard and settings buttons.
    static let expandedSideWidth: CGFloat = 116
    static let expandedBodyHeight: CGFloat = 80
    /// The open pill's outline: its top corners curve in by `openShoulder`, so its visible
    /// edge sits that far inside the frame, and content keeps `contentInset` from that edge.
    static let openShoulder: CGFloat = 12
    static let openCorner: CGFloat = 28
    static let contentInset: CGFloat = 20
    /// Room left of the notch for the badge (the time left), from the pill's outer shoulder
    /// to the notch. The right of the notch is where the menu bar's status items crowd, so
    /// the island stays out of it.
    static let earWidth: CGFloat = 62
    /// How much the bare notch grows under the pointer, to say a click opens it.
    static let peek = CGSize(width: 12, height: 3)
    /// Space around the pill for its shadow.
    static let shadowPadding: CGFloat = 28

    static let none = IslandLayout(notch: .zero, hasNotch: false)

    var screenTop: CGFloat { notch.maxY }

    var expandedSize: CGSize {
        CGSize(width: max(Self.expandedWidth, notch.width + 2 * Self.expandedSideWidth),
               height: notch.height + Self.expandedBodyHeight)
    }

    func collapsedSize(ears: Bool) -> CGSize {
        CGSize(width: notch.width + (ears ? Self.earWidth : 0), height: notch.height)
    }

    /// How far the closed pill's centre sits left of the notch's, to make room for the badge.
    func collapsedOffset(ears: Bool) -> CGFloat {
        ears ? -Self.earWidth / 2 : 0
    }

    /// The pill on screen, its top flush with the top of the screen. Open, it's centred on
    /// the notch; closed, its right edge lines up with the notch's and the badge sits to the left.
    func pillRect(expanded: Bool, ears: Bool) -> CGRect {
        if expanded {
            let size = expandedSize
            return CGRect(x: notch.midX - size.width / 2, y: screenTop - size.height,
                          width: size.width, height: size.height)
        }
        let size = collapsedSize(ears: ears)
        return CGRect(x: notch.maxX - size.width, y: screenTop - size.height,
                      width: size.width, height: size.height)
    }

    /// The window: the expanded pill plus room for its shadow, hanging from the top of the screen.
    /// It never resizes; the pill grows inside it.
    var panelFrame: CGRect {
        let size = expandedSize
        let width = size.width + 2 * Self.shadowPadding
        let height = size.height + Self.shadowPadding
        return CGRect(x: notch.midX - width / 2, y: screenTop - height, width: width, height: height)
    }

    /// The badge left of the notch, while it's showing.
    var badgeRect: CGRect {
        CGRect(x: notch.minX - Self.earWidth, y: notch.minY, width: Self.earWidth, height: notch.height)
    }

    /// Where a click opens the island (collapsed) or the pointer keeps it open (expanded),
    /// with a little slack. Collapsed, it's the badge; with no badge showing it falls back
    /// to the notch. Both zones reach a couple of points above the screen so the very top
    /// row counts.
    func hotZone(expanded: Bool, ears: Bool) -> CGRect {
        let base: CGRect
        if expanded {
            base = pillRect(expanded: true, ears: ears).insetBy(dx: -4, dy: 0)
        } else {
            base = (ears ? badgeRect : notch).insetBy(dx: -2, dy: 0)
        }
        return CGRect(x: base.minX, y: base.minY - (expanded ? 4 : 0), width: base.width,
                      height: base.height + (expanded ? 4 : 0) + 2)
    }
}

/// Decides what the island does as the pointer moves. Pure, so it's unit-tested.
nonisolated enum IslandHover {
    struct Decision: Equatable {
        /// The pointer is on the island: over the badge while closed (it lights up and a click
        /// opens it), or where the open island should stay open.
        var inside: Bool
        /// The window should take clicks: on the badge while closed, on the pill while open.
        /// Everywhere else, the open pill's shadow included, clicks fall through.
        var acceptsMouse: Bool
    }

    /// `ears` is whether the closed island is showing its badge.
    static func decide(pointer: CGPoint, layout: IslandLayout, expanded: Bool, ears: Bool) -> Decision {
        let inside = layout.hotZone(expanded: expanded, ears: ears).contains(pointer)
        let pill = layout.pillRect(expanded: true, ears: false)
        let overPill = expanded && CGRect(x: pill.minX, y: pill.minY, width: pill.width, height: pill.height + 2).contains(pointer)
        return Decision(inside: inside, acceptsMouse: expanded ? overPill : inside)
    }
}

/// How the closed island's time looks. It sits quietly in a faint green, warms through
/// yellow to amber over the second half of a focus session, and brightens over the last
/// minute. Paused it's a dim grey; on a break, teal. Pure, so it's unit-tested.
nonisolated struct BadgeTone: Equatable, Sendable {
    enum Hue: Equatable, Sendable {
        /// 0 is plenty of time left (green), 1 is the break about to start (amber).
        case focus(warmth: Double)
        case paused
        case rest
    }

    var hue: Hue
    var opacity: Double

    /// How faint the time is most of the time, and how bright it gets as the break arrives.
    static let quiet = 0.5
    static let bright = 0.9

    static func make(phase: Phase, paused: Bool, remaining: TimeInterval, duration: TimeInterval) -> BadgeTone {
        if paused { return BadgeTone(hue: .paused, opacity: 0.4) }
        switch phase {
        case .rest: return BadgeTone(hue: .rest, opacity: 0.7)
        case .idle: return BadgeTone(hue: .focus(warmth: 0), opacity: quiet)
        case .focus:
            let progress = duration > 0 ? 1 - remaining / duration : 0
            let warmth = smoothstep(0.5, 1, progress)
            // Warm colours turn muddy when faint, so they get a little more strength.
            let base = quiet + 0.15 * warmth
            let lastMinute = 1 - min(1, max(0, remaining / 60))
            return BadgeTone(hue: .focus(warmth: warmth), opacity: base + (bright - base) * lastMinute)
        }
    }

    private static func smoothstep(_ edge0: Double, _ edge1: Double, _ x: Double) -> Double {
        let t = min(1, max(0, (x - edge0) / (edge1 - edge0)))
        return t * t * (3 - 2 * t)
    }
}
