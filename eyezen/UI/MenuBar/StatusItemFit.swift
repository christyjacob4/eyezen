import Foundation

/// Makes the menu bar item as wide as its dark pill. Left to itself macOS adds 8 points a side,
/// and fills that wider box with grey while the pointer is on the item or its panel is open. The
/// pill has room of its own at the ends, so the extra isn't needed.
nonisolated enum StatusItemFit {
    /// How much macOS adds between items, and round the highlight. If someone has set their own
    /// for the whole Mac, theirs wins.
    static let padding = ["NSStatusItemSpacing": 0, "NSStatusItemSelectionPadding": 0]

    /// Run before the menu bar item exists: macOS reads these when it creates it.
    static func apply(to defaults: UserDefaults = .standard) {
        defaults.register(defaults: padding)
    }
}
