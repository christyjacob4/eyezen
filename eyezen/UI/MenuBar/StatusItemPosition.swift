import Foundation

/// Keeps Eyezen's menu bar item beside the system icons (Control Center, Wi-Fi, battery and the
/// rest), where macOS doesn't hide it when the menu bar fills up. macOS reads an item's spot, as a
/// distance from the right edge of the screen, from this key in the app's defaults; the items
/// furthest left are the first to go behind the notch or the « button.
nonisolated enum StatusItemPosition {
    static let key = "NSStatusItem Preferred Position Item-0"
    /// Among the system icons. macOS 27 puts anything past about 400 at the far left, however
    /// few items there are, so this stays well inside that.
    static let preferred: Double = 300
    /// Where earlier versions put it: beside the icons on macOS 26, at the far left on 27.
    static let outdated: Double = 440
    /// Any other spot this close to the right edge counts as one the person chose, and stays.
    static let keepWithin: Double = 520

    /// The position to store, or nil to leave the stored one alone.
    static func adjusted(_ stored: Double?) -> Double? {
        guard let stored, stored <= keepWithin, stored != outdated else { return preferred }
        return nil
    }

    /// Run before the menu bar item exists: macOS reads the spot when it creates it.
    static func apply(to defaults: UserDefaults = .standard) {
        if let value = adjusted(defaults.object(forKey: key) as? Double) {
            defaults.set(value, forKey: key)
        }
    }
}
