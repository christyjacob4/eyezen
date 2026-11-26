import CoreGraphics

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

    /// The expanded panel's width and its height below the notch.
    static let expandedWidth: CGFloat = 440
    static let expandedBodyHeight: CGFloat = 124
    /// Room on each side of the notch for the ring and the countdown.
    static let earWidth: CGFloat = 48
    /// Space around the pill for its shadow.
    static let shadowPadding: CGFloat = 28

    static let none = IslandLayout(notch: .zero, hasNotch: false)

    var screenTop: CGFloat { notch.maxY }

    var expandedSize: CGSize {
        CGSize(width: max(Self.expandedWidth, notch.width + 2 * Self.earWidth + 60),
               height: notch.height + Self.expandedBodyHeight)
    }

    func collapsedSize(ears: Bool) -> CGSize {
        CGSize(width: notch.width + (ears ? 2 * Self.earWidth : 0), height: notch.height)
    }

    /// The pill on screen: centred on the notch, its top flush with the top of the screen.
    func pillRect(expanded: Bool, ears: Bool) -> CGRect {
        let size = expanded ? expandedSize : collapsedSize(ears: ears)
        return CGRect(x: notch.midX - size.width / 2, y: screenTop - size.height,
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

    /// Where the pointer opens the island (collapsed) or keeps it open (expanded).
    /// Collapsed, only the notch itself counts, so menu bar items under the ears stay clickable.
    /// Both zones reach a couple of points above the screen so the very top row counts.
    func hotZone(expanded: Bool) -> CGRect {
        let base = expanded ? pillRect(expanded: true, ears: false).insetBy(dx: -4, dy: 0) : notch.insetBy(dx: -2, dy: 0)
        return CGRect(x: base.minX, y: base.minY - (expanded ? 4 : 0), width: base.width,
                      height: base.height + (expanded ? 4 : 0) + 2)
    }
}

/// Decides what the island does as the pointer moves. Pure, so it's unit-tested.
nonisolated enum IslandHover {
    struct Decision: Equatable {
        /// The pointer is where the island should be (or stay) open.
        var inside: Bool
        /// The window should take clicks. Only the open pill does; everywhere else,
        /// including the ears and the shadow, clicks fall through to what's underneath.
        var acceptsMouse: Bool
    }

    static func decide(pointer: CGPoint, layout: IslandLayout, expanded: Bool) -> Decision {
        let inside = layout.hotZone(expanded: expanded).contains(pointer)
        let pill = layout.pillRect(expanded: true, ears: false)
        let overPill = expanded && CGRect(x: pill.minX, y: pill.minY, width: pill.width, height: pill.height + 2).contains(pointer)
        return Decision(inside: inside, acceptsMouse: overPill)
    }
}
