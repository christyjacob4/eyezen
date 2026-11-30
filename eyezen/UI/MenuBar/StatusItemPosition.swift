import Foundation

/// Keeps Eyezen's menu bar item just left of the system icons (Control Center, Wi-Fi,
/// battery and the rest), where macOS doesn't hide it when the menu bar fills up. macOS
/// remembers each item's spot as its distance in points from the right edge of the screen,
/// under this key in the app's defaults; items further left are the first to disappear
/// behind the notch.
nonisolated enum StatusItemPosition {
    static let key = "NSStatusItem Preferred Position Item-0"
    /// Just past the system icons, which sit within about 430 points of the right edge.
    static let preferred: Double = 440
    /// A spot this close to the right edge counts as one the person chose, and stays.
    static let keepWithin: Double = 520

    /// The position to store, or nil to leave the stored one alone.
    static func adjusted(_ stored: Double?) -> Double? {
        guard let stored, stored <= keepWithin else { return preferred }
        return nil
    }

    /// Run before the menu bar item exists: macOS reads the spot when it creates it.
    static func apply(to defaults: UserDefaults = .standard) {
        if let value = adjusted(defaults.object(forKey: key) as? Double) {
            defaults.set(value, forKey: key)
        }
    }
}
