import Foundation

/// What a break looks and sounds like. You choose which ones come round, and each break shows the next.
nonisolated enum BreakTheme: String, CaseIterable, Identifiable, Sendable {
    case pond, sunset, rain, hills, fireflies, aurora, snow, breath, embers, deep, petals, night
    /// Your own desktop, blurred, and your own photo. Neither is drawn, so neither has a sound.
    case frosted, photo

    var id: String { rawValue }

    /// The one everyone has. The rest come with Pro.
    static let free = BreakTheme.pond

    /// The drawn ones, in the order they come round when they aren't shuffled.
    static let scenes = allCases.filter { $0 != .frosted && $0 != .photo }

    var title: String {
        switch self {
        case .pond: "Still water"
        case .sunset: "Last light"
        case .rain: "Rain"
        case .hills: "Far hills"
        case .fireflies: "Fireflies"
        case .aurora: "Northern lights"
        case .snow: "First snow"
        case .breath: "Two breaths"
        case .embers: "Embers"
        case .deep: "Deep water"
        case .petals: "Falling petals"
        case .night: "Lights out"
        case .frosted: "Your desktop"
        case .photo: "Your photo"
        }
    }

    /// The themes that stand for what someone had picked before scenes took turns, or nil if they hadn't.
    static func carriedOver(from backdrop: String) -> [BreakTheme]? {
        switch backdrop {
        case "frosted": [.frosted]
        case "photo": [.photo]
        default: nil
        }
    }
}

/// Picks the next break's theme. Shuffled, every theme comes round once before any comes back, and
/// the same one never shows twice in a row.
nonisolated struct ThemeRotation: Sendable {
    private var bag: [BreakTheme] = []
    private var last: BreakTheme?

    init(last: BreakTheme? = nil) {
        self.last = last
    }

    mutating func next(from chosen: [BreakTheme], shuffled: Bool, using generator: inout some RandomNumberGenerator) -> BreakTheme {
        let chosen = chosen.isEmpty ? BreakTheme.scenes : chosen
        let pick: BreakTheme
        if shuffled {
            bag.removeAll { !chosen.contains($0) }
            if bag.isEmpty {
                bag = chosen.shuffled(using: &generator)
                if bag.count > 1, bag.last == last { bag.swapAt(0, bag.count - 1) }
            }
            pick = bag.removeLast()
        } else {
            bag = []
            let at = last.flatMap { chosen.firstIndex(of: $0) }
            pick = at.map { chosen[($0 + 1) % chosen.count] } ?? chosen[0]
        }
        last = pick
        return pick
    }
}
