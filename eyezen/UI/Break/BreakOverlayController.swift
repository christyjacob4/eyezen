import AppKit
import SwiftUI

/// Borderless overlay windows that can take keyboard focus.
private final class OverlayWindow: NSWindow {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

/// Shows the break screen on every display (or just the main one).
final class BreakOverlayController {
    private unowned let model: AppModel
    private var windows: [NSWindow] = []
    private var keyMonitor: Any?
    private var savedPresentation: NSApplication.PresentationOptions = []

    init(model: AppModel) {
        self.model = model
    }

    var isVisible: Bool { !windows.isEmpty }

    func show() {
        hide(animated: false)
        let main = NSScreen.main ?? NSScreen.screens.first
        let screens = model.prefs.breakOnAllDisplays ? NSScreen.screens : [main].compactMap { $0 }
        let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion

        for screen in screens {
            let window = OverlayWindow(contentRect: screen.frame, styleMask: [.borderless], backing: .buffered, defer: false)
            window.level = .screenSaver
            window.isOpaque = false
            window.backgroundColor = .clear
            window.hasShadow = false
            window.isReleasedWhenClosed = false
            window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .stationary, .ignoresCycle]
            window.animationBehavior = .none

            let isPrimary = screen == main
            let root = BreakOverlayView(isPrimary: isPrimary).environment(model)
            let hosting = NSHostingView(rootView: root)
            // The window is the screen, whatever the content would like. Left to size itself,
            // the hosting view grew the window to the content's minimum height (wrapping text
            // measured at zero width is very tall), pushing the break below the middle of the
            // screen and its buttons off the bottom.
            hosting.sizingOptions = []
            hosting.frame = NSRect(origin: .zero, size: screen.frame.size)
            hosting.autoresizingMask = [.width, .height]
            window.contentView = hosting
            window.setFrame(screen.frame, display: true)
            window.alphaValue = reduceMotion ? 1 : 0
            window.orderFrontRegardless()
            if isPrimary { window.makeKeyAndOrderFront(nil) }
            windows.append(window)
        }

        savedPresentation = NSApp.presentationOptions
        NSApp.activate()
        NSApp.presentationOptions = [.hideDock, .hideMenuBar]

        if !reduceMotion {
            NSAnimationContext.runAnimationGroup { context in
                context.duration = 0.7
                context.timingFunction = CAMediaTimingFunction(name: .easeOut)
                for window in windows { window.animator().alphaValue = 1 }
            }
        }

        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self else { return event }
            switch event.keyCode {
            case 53 where !self.model.prefs.strictModeActive: // Esc
                self.model.engine.skipBreak()
                return nil
            case 1 where self.model.engine.snoozesLeft > 0: // S
                self.model.engine.snooze()
                return nil
            default:
                return event
            }
        }
    }

    func hide(animated: Bool = true) {
        if let keyMonitor { NSEvent.removeMonitor(keyMonitor) }
        keyMonitor = nil
        guard !windows.isEmpty else { return }

        let closing = windows
        windows.removeAll()
        NSApp.presentationOptions = savedPresentation

        let finish: @MainActor () -> Void = {
            for window in closing {
                window.orderOut(nil)
                window.contentView = nil
                window.close()
            }
        }
        guard animated, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else {
            finish()
            return
        }
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = 0.45
            for window in closing { window.animator().alphaValue = 0 }
        }, completionHandler: { MainActor.assumeIsolated { finish() } })
    }
}
