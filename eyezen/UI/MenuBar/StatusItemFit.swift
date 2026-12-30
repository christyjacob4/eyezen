import AppKit

/// Makes the menu bar item as wide as its dark pill. Left to itself macOS pads the image by 8
/// points a side, and draws its hover and open highlight on that wider box, past the pill's ends.
@MainActor
enum StatusItemFit {
    /// Gives Eyezen's item a width of its own. SwiftUI's `MenuBarExtra` makes the item but doesn't
    /// hand it over, so it's found through its window, with the one private call that needs. If
    /// macOS has no such item or call, nothing changes and the item keeps its usual width.
    /// Returns whether the item was found.
    static func apply(width: CGFloat) -> Bool {
        guard let item = statusItem() else { return false }
        if item.length != width { item.length = width }
        return true
    }

    private static func statusItem() -> NSStatusItem? {
        let selector = Selector(("statusItem"))
        for window in NSApp.windows where window.responds(to: selector) {
            guard let item = window.perform(selector)?.takeUnretainedValue() as? NSStatusItem,
                  item.button?.window === window else { continue }
            return item
        }
        return nil
    }
}
