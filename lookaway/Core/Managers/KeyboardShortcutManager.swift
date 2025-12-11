import AppKit
import Carbon

class KeyboardShortcutManager {
    private var timerManager: TimerManager
    private var hotKeyRefs: [EventHotKeyRef?] = []

    init(timerManager: TimerManager) {
        self.timerManager = timerManager
        setupKeyboardShortcuts()
    }

    private func setupKeyboardShortcuts() {
        // Register global keyboard shortcuts
        // Cmd+Shift+P - Pause/Resume
        registerHotKey(keyCode: UInt32(kVK_ANSI_P), modifiers: UInt32(cmdKey | shiftKey), action: .pauseResume)

        // Cmd+Shift+S - Skip Break
        registerHotKey(keyCode: UInt32(kVK_ANSI_S), modifiers: UInt32(cmdKey | shiftKey), action: .skipBreak)

        // Cmd+Shift+D - Delay Break
        registerHotKey(keyCode: UInt32(kVK_ANSI_D), modifiers: UInt32(cmdKey | shiftKey), action: .delayBreak)
    }

    private func registerHotKey(keyCode: UInt32, modifiers: UInt32, action: ShortcutAction) {
        var hotKeyRef: EventHotKeyRef?
        let hotKeyID = EventHotKeyID(signature: OSType(action.rawValue), id: UInt32(action.rawValue))

        let status = RegisterEventHotKey(
            keyCode,
            modifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &hotKeyRef
        )

        if status == noErr {
            hotKeyRefs.append(hotKeyRef)
        }
    }

    func handleShortcutAction(_ action: ShortcutAction) {
        switch action {
        case .pauseResume:
            if timerManager.state == .paused {
                timerManager.resumeTimer()
            } else {
                timerManager.pauseTimer()
            }
        case .skipBreak:
            if timerManager.state == .onBreak {
                timerManager.skipBreak()
            }
        case .delayBreak:
            if timerManager.state == .onBreak {
                timerManager.delayBreak(by: 60)
            }
        }
    }

    deinit {
        // Unregister hot keys
        for hotKeyRef in hotKeyRefs {
            if let ref = hotKeyRef {
                UnregisterEventHotKey(ref)
            }
        }
    }
}

enum ShortcutAction: Int {
    case pauseResume = 1
    case skipBreak = 2
    case delayBreak = 3
}
