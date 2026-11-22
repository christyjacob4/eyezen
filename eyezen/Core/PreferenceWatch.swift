import Observation

/// Calls `onChange` on the main actor whenever the value built by `read` changes.
///
/// A small stand-in for Swift's `Observations` sequence, which crashes the
/// Swift 6.3 compiler that ships with Xcode 26 when used with main-actor closures.
final class PreferenceWatch<Value: Equatable> {
    private let read: () -> Value
    private let onChange: (_ old: Value, _ new: Value) -> Void
    private var last: Value

    init(_ read: @escaping () -> Value, onChange: @escaping (_ old: Value, _ new: Value) -> Void) {
        self.read = read
        self.onChange = onChange
        self.last = read()
        arm()
    }

    private func arm() {
        withObservationTracking {
            _ = read()
        } onChange: { [weak self] in
            // Fires before the property changes; read the new value on the next turn.
            Task { @MainActor in self?.fire() }
        }
    }

    private func fire() {
        let value = read()
        if value != last {
            let old = last
            last = value
            onChange(old, value)
        }
        arm()
    }
}
