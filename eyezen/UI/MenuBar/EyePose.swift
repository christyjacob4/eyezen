import Foundation

/// How the eye in the menu bar looks. Pure, so it's unit-tested.
///
/// Open while focusing, its iris a ring of the time left. It closes (lashes and all) for a
/// break and droops half shut while the timer is paused.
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
    /// Used where the eye is drawn in colour (onboarding, renders); the menu bar's template
    /// image is one colour.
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
