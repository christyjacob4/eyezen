import AppKit
import SwiftUI

/// The status item: a tiny progress ring plus an optional countdown.
struct MenuBarLabel: View {
    @Environment(AppModel.self) private var model
    @Environment(\.openWindow) private var openWindow
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        let engine = model.engine
        HStack(spacing: 4) {
            Image(nsImage: MenuBarIcon.image(for: iconState, progress: engine.progress))
            if model.prefs.showTimeInMenuBar, let text = timeText {
                Text(text).monospacedDigit()
            }
        }
        .task {
            model.openWindowAction = openWindow
            model.openSettingsAction = openSettings
            if !SharedModelContainer.isRunningTests { model.presentFirstRun() }
        }
    }

    private var iconState: MenuBarIcon.State {
        let engine = model.engine
        switch engine.phase {
        case .idle: return .idle
        case .rest: return .resting
        case .focus: return engine.isPaused ? .paused : .focusing
        }
    }

    private var timeText: String? {
        let engine = model.engine
        switch engine.phase {
        case .idle: return nil
        case .rest: return Format.menuBar(engine.remaining)
        case .focus: return engine.isPaused ? nil : Format.menuBar(engine.remaining)
        }
    }
}

/// Draws the status item glyph as a template image so it matches the menu bar.
enum MenuBarIcon {
    enum State: Hashable { case idle, focusing, paused, resting }

    private static var cache: [String: NSImage] = [:]
    private static let steps = 48.0

    static func image(for state: State, progress: Double) -> NSImage {
        let quantized = (min(1, max(0, progress)) * steps).rounded() / steps
        let key = "\(state)-\(quantized)"
        if let cached = cache[key] { return cached }

        let size = NSSize(width: 18, height: 18)
        let image = NSImage(size: size, flipped: false) { rect in
            let lineWidth: CGFloat = 1.8
            let ringRect = rect.insetBy(dx: lineWidth / 2 + 1, dy: lineWidth / 2 + 1)
            let center = NSPoint(x: rect.midX, y: rect.midY)
            let radius = ringRect.width / 2
            NSColor.black.set()

            // Track
            let track = NSBezierPath(ovalIn: ringRect)
            track.lineWidth = lineWidth
            NSColor.black.withAlphaComponent(state == .idle ? 0.9 : 0.3).setStroke()
            track.stroke()

            switch state {
            case .focusing, .resting:
                // Remaining time as an arc, clockwise from 12 o'clock.
                let remaining = 1 - quantized
                if remaining > 0 {
                    let arc = NSBezierPath()
                    arc.appendArc(withCenter: center, radius: radius, startAngle: 90,
                                  endAngle: 90 - 360 * remaining, clockwise: true)
                    arc.lineWidth = lineWidth
                    arc.lineCapStyle = .round
                    NSColor.black.setStroke()
                    arc.stroke()
                }
                if state == .resting {
                    // Closed-eye curve for breaks.
                    let lid = NSBezierPath()
                    lid.move(to: NSPoint(x: center.x - 3.6, y: center.y + 0.8))
                    lid.curve(to: NSPoint(x: center.x + 3.6, y: center.y + 0.8),
                              controlPoint1: NSPoint(x: center.x - 1.8, y: center.y - 2.2),
                              controlPoint2: NSPoint(x: center.x + 1.8, y: center.y - 2.2))
                    lid.lineWidth = 1.5
                    lid.lineCapStyle = .round
                    lid.stroke()
                } else {
                    NSBezierPath(ovalIn: NSRect(x: center.x - 2, y: center.y - 2, width: 4, height: 4)).fill()
                }
            case .paused:
                for dx in [-1.9, 1.9] {
                    let bar = NSBezierPath(roundedRect: NSRect(x: center.x + dx - 0.85, y: center.y - 3.2, width: 1.7, height: 6.4),
                                           xRadius: 0.85, yRadius: 0.85)
                    bar.fill()
                }
            case .idle:
                NSBezierPath(ovalIn: NSRect(x: center.x - 2, y: center.y - 2, width: 4, height: 4)).fill()
            }
            return true
        }
        image.isTemplate = true
        cache[key] = image
        return image
    }
}
