import SwiftUI

/// What Eyezen's mark in the menu bar shows. Pure, so it's unit-tested.
///
/// The mark is a round of five lines, like text on a screen, and it's also the timer: the lines
/// let go into dots as a break gets closer. By the break it's all dots, and they gather back into
/// lines while you rest.
nonisolated struct TimerMark: Equatable, Sendable {
    enum Power: Equatable, Sendable {
        /// Counting down, to a break or through one: on a dark pill, like macOS's own live items.
        case on
        /// Held: no pill, and drawn fainter.
        case paused
        /// No timer: no pill.
        case off
    }

    /// How much of the mark is still lines: 1 is all lines, 0 all dots.
    var solid: Double
    var power: Power

    /// The mark as it is in Eyezen's logo, for when there's no timer to show.
    static let logo = TimerMark(solid: 0.55, power: .off)

    static func make(phase: Phase, paused: Bool, remaining: TimeInterval, duration: TimeInterval) -> TimerMark {
        let left = duration > 0 ? min(1, max(0, remaining / duration)) : 1
        return switch phase {
        case .idle: .logo
        case .rest: TimerMark(solid: 1 - left, power: .on)
        case .focus: TimerMark(solid: left, power: paused ? .paused : .on)
        }
    }
}

/// The drawing itself. The mark's five lines and the digits' five rows of dots sit on one grid,
/// two and a half points apart, so every dot lands on whole pixels on a Retina display.
nonisolated enum StatusItemArt {
    static let pitch: CGFloat = 2.5
    static let dot: CGFloat = 2
    /// The mark and the digits are both five rows tall.
    static let rowsHeight = pitch * 4 + dot
    static let markWidth = pitch * 5 + dot
    static let gap: CGFloat = 5
    /// The space around them, which the pill fills. It's kept without the pill too, so pausing
    /// doesn't move the icons next door.
    static let inset = CGSize(width: 8, height: 5)

    /// Dots across each line of the mark, and the order the lines let go in.
    private static let across = [4, 6, 6, 6, 4]
    private static let order: [Double] = [2, 0, 4, 1, 3]

    /// Three dots by five, the most a menu bar has room for.
    private static let digits: [Character: [String]] = [
        "0": ["111", "101", "101", "101", "111"],
        "1": ["010", "110", "010", "010", "111"],
        "2": ["111", "001", "111", "100", "111"],
        "3": ["111", "001", "011", "001", "111"],
        "4": ["101", "101", "111", "001", "001"],
        "5": ["111", "100", "111", "001", "111"],
        "6": ["111", "100", "111", "101", "111"],
        "7": ["111", "001", "001", "010", "010"],
        "8": ["111", "101", "111", "101", "111"],
        "9": ["111", "101", "111", "001", "111"],
        ":": ["0", "1", "0", "1", "0"],
    ]

    static func size(time: String?) -> CGSize {
        let content = time.map { markWidth + gap + CGFloat(columns($0)) * pitch - (pitch - dot) } ?? markWidth
        return CGSize(width: content + inset.width * 2, height: rowsHeight + inset.height * 2)
    }

    static func pill(time: String?) -> Path {
        Path(roundedRect: CGRect(origin: .zero, size: size(time: time)), cornerRadius: size(time: time).height / 2)
    }

    /// The mark and, beside it, the time, as one shape in one colour.
    static func path(_ mark: TimerMark, time: String?) -> Path {
        var path = Path()
        addMark(solid: mark.solid, to: &path)
        if let time { addDigits(time, at: markWidth + gap, to: &path) }
        return path.offsetBy(dx: inset.width, dy: inset.height)
    }

    private static func addMark(solid: Double, to path: inout Path) {
        for (row, count) in across.enumerated() {
            let y = CGFloat(row) * pitch
            let left = CGFloat(across.max()! - count) / 2 * pitch
            let full = CGFloat(count - 1) * pitch
            let gone = min(1, max(0, (1 - solid) * 1.6 - order[row] * 0.15))
            // The line lets go of its right-hand end, and leaves a dot behind at each step.
            let line = full * (1 - gone)
            if gone < 0.98 {
                path.addRoundedRect(in: CGRect(x: left, y: y, width: line + dot, height: dot),
                                    cornerSize: CGSize(width: dot / 2, height: dot / 2), style: .circular)
            }
            for index in 0..<count {
                let x = CGFloat(index) * pitch
                guard gone >= 0.98 || x >= line + dot else { continue }
                path.addEllipse(in: CGRect(x: left + x, y: y, width: dot, height: dot))
            }
        }
    }

    private static func addDigits(_ time: String, at x: CGFloat, to path: inout Path) {
        var x = x
        for character in time {
            guard let rows = digits[character] else { continue }
            for (y, row) in rows.enumerated() {
                for (column, bit) in row.enumerated() where bit == "1" {
                    path.addEllipse(in: CGRect(x: x + CGFloat(column) * pitch, y: CGFloat(y) * pitch, width: dot, height: dot))
                }
            }
            x += CGFloat(rows[0].count + 1) * pitch
        }
    }

    private static func columns(_ time: String) -> Int {
        max(0, time.reduce(0) { $0 + (digits[$1].map { $0[0].count + 1 } ?? 0) } - 1)
    }
}
