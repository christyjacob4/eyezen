import AppKit
import Carbon.HIToolbox
import ServiceManagement
import UserNotifications

// MARK: - Media

/// Pauses whatever is playing when a break starts and resumes it afterwards.
///
/// v1 used the private MediaRemote framework, which macOS 15.4+ blocks for
/// third-party apps. This sends the system Play/Pause media key instead (needs
/// Accessibility permission) and only does so when audio is actually playing.
final class MediaController {
    private var didPause = false

    func pauseIfPlaying() {
        didPause = false
        guard AXIsProcessTrusted(), SystemActivity.isAudioPlaying() else { return }
        Self.sendPlayPause()
        didPause = true
    }

    func resumeIfPaused() {
        guard didPause else { return }
        didPause = false
        // Only resume if nothing else started playing during the break.
        guard !SystemActivity.isAudioPlaying() else { return }
        Self.sendPlayPause()
    }

    private static func sendPlayPause() {
        let playKey = 16 // NX_KEYTYPE_PLAY
        for down in [true, false] {
            let flags = NSEvent.ModifierFlags(rawValue: down ? 0xA00 : 0xB00)
            let data1 = (playKey << 16) | ((down ? 0xA : 0xB) << 8)
            let event = NSEvent.otherEvent(
                with: .systemDefined, location: .zero, modifierFlags: flags, timestamp: 0,
                windowNumber: 0, context: nil, subtype: 8, data1: data1, data2: -1
            )
            event?.cgEvent?.post(tap: .cghidEventTap)
        }
    }
}

// MARK: - Sound

enum SoundPlayer {
    static var systemSounds: [String] {
        let files = (try? FileManager.default.contentsOfDirectory(atPath: "/System/Library/Sounds")) ?? []
        let names = files.filter { $0.hasSuffix(".aiff") }.map { String($0.dropLast(5)) }.sorted()
        return names.isEmpty ? ["Glass", "Hero", "Ping", "Pop", "Purr", "Submarine", "Tink"] : names
    }

    static func play(_ name: String, volume: Double) {
        guard !name.isEmpty, let sound = NSSound(named: NSSound.Name(name))?.copy() as? NSSound else { return }
        sound.volume = Float(max(0, min(1, volume)))
        sound.play()
    }
}

// MARK: - Notifications

final class NotificationService: NSObject, UNUserNotificationCenterDelegate {
    enum Action: String {
        case snooze = "EYEZEN_SNOOZE"
        case breakNow = "EYEZEN_BREAK_NOW"
    }

    var onAction: ((Action) -> Void)?
    private let center = UNUserNotificationCenter.current()
    private static let preBreakCategory = "EYEZEN_PRE_BREAK"

    func configure() {
        center.delegate = self
    }

    @discardableResult
    func requestAuthorization() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound])) ?? false
    }

    func authorizationStatus() async -> UNAuthorizationStatus {
        await center.notificationSettings().authorizationStatus
    }

    func postPreBreak(secondsLeft: Int, breakTitle: String, snoozeMinutes: Int, canSnooze: Bool) {
        var actions = [UNNotificationAction(identifier: Action.breakNow.rawValue, title: "Start now")]
        if canSnooze {
            actions.append(UNNotificationAction(identifier: Action.snooze.rawValue, title: "Snooze \(snoozeMinutes) min"))
        }
        center.setNotificationCategories([
            UNNotificationCategory(identifier: Self.preBreakCategory, actions: actions, intentIdentifiers: []),
        ])

        let content = UNMutableNotificationContent()
        content.title = "\(breakTitle) in \(Format.duration(TimeInterval(secondsLeft)))"
        content.body = "Wrap up your thought. Your eyes will thank you."
        content.categoryIdentifier = Self.preBreakCategory
        content.interruptionLevel = .active
        center.add(UNNotificationRequest(identifier: "pre-break", content: content, trigger: nil))
    }

    func postTest() {
        let content = UNMutableNotificationContent()
        content.title = "Notifications are working"
        content.body = "You'll get a gentle heads-up before each break."
        center.add(UNNotificationRequest(identifier: "test", content: content, trigger: nil))
    }

    /// "New award: Week of rest". Shows only if notifications are allowed.
    func postAward(_ award: Award) {
        let content = UNMutableNotificationContent()
        content.title = "New award: \(award.title)"
        content.body = award.description
        center.add(UNNotificationRequest(identifier: "award-\(award.id)", content: content, trigger: nil))
    }

    func clearPreBreak() {
        center.removeDeliveredNotifications(withIdentifiers: ["pre-break"])
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            didReceive response: UNNotificationResponse) async {
        let identifier = response.actionIdentifier
        await MainActor.run {
            if let action = Action(rawValue: identifier) { self.onAction?(action) }
        }
    }

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter,
                                            willPresent notification: UNNotification) async -> UNNotificationPresentationOptions {
        [.banner, .sound]
    }
}

// MARK: - Global hotkeys

struct HotKey: Identifiable {
    let id: UInt32
    let keyCode: Int
    let title: String
    let action: @MainActor () -> Void

    /// All Eyezen shortcuts use ⌃⌥⌘ so they don't collide with app shortcuts.
    static let modifiers = controlKey | optionKey | cmdKey
    static let modifierSymbols = "⌃⌥⌘"
}

/// Registers system-wide shortcuts with Carbon, which needs no extra permission.
final class HotKeyCenter {
    static let shared = HotKeyCenter()

    private var refs: [EventHotKeyRef] = []
    private var handler: EventHandlerRef?
    private var actions: [UInt32: @MainActor () -> Void] = [:]
    private static let signature: OSType = 0x4559_5A4E // "EYZN"

    func register(_ keys: [HotKey]) {
        unregisterAll()
        installHandlerIfNeeded()
        for key in keys {
            var ref: EventHotKeyRef?
            let id = EventHotKeyID(signature: Self.signature, id: key.id)
            let status = RegisterEventHotKey(UInt32(key.keyCode), UInt32(HotKey.modifiers), id,
                                             GetApplicationEventTarget(), 0, &ref)
            if status == noErr, let ref {
                refs.append(ref)
                actions[key.id] = key.action
            }
        }
    }

    func unregisterAll() {
        refs.forEach { UnregisterEventHotKey($0) }
        refs.removeAll()
        actions.removeAll()
    }

    fileprivate func fire(_ id: UInt32) {
        actions[id]?()
    }

    private func installHandlerIfNeeded() {
        guard handler == nil else { return }
        var spec = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), hotKeyEventHandler, 1, &spec, nil, &handler)
    }
}

private nonisolated func hotKeyEventHandler(_ next: EventHandlerCallRef?, _ event: EventRef?,
                                            _ userData: UnsafeMutableRawPointer?) -> OSStatus {
    guard let event else { return OSStatus(eventNotHandledErr) }
    var hotKeyID = EventHotKeyID()
    let status = GetEventParameter(event, EventParamName(kEventParamDirectObject), EventParamType(typeEventHotKeyID),
                                   nil, MemoryLayout<EventHotKeyID>.size, nil, &hotKeyID)
    guard status == noErr else { return status }
    let id = hotKeyID.id
    // Carbon delivers hotkey events on the main thread.
    MainActor.assumeIsolated { HotKeyCenter.shared.fire(id) }
    return noErr
}

// MARK: - Login item

enum LoginItem {
    static var isEnabled: Bool { SMAppService.mainApp.status == .enabled }

    static func set(_ enabled: Bool) {
        do {
            if enabled, SMAppService.mainApp.status != .enabled {
                try SMAppService.mainApp.register()
            } else if !enabled, SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            }
        } catch {
            print("LoginItem: \(error.localizedDescription)")
        }
    }
}

// MARK: - Permissions

enum Permissions {
    static var accessibilityGranted: Bool { AXIsProcessTrusted() }

    /// Shows the system prompt (once) and adds Eyezen to the Accessibility list.
    static func requestAccessibility() {
        // The value of kAXTrustedCheckOptionPrompt; the global itself isn't concurrency-safe in Swift 6.
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
    }

    static func openAccessibilitySettings() {
        open("x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")
    }

    static func openAutomationSettings() {
        open("x-apple.systempreferences:com.apple.preference.security?Privacy_Automation")
    }

    static func openNotificationSettings() {
        open("x-apple.systempreferences:com.apple.Notifications-Settings.extension")
    }

    /// System Settings › Focus, where each Focus can add Eyezen's filter.
    static func openFocusSettings() {
        open("x-apple.systempreferences:com.apple.Focus-Settings.extension")
    }

    /// System Settings › Menu Bar, where macOS 26 can hide third-party menu bar items.
    static func openMenuBarSettings() {
        open("x-apple.systempreferences:com.apple.ControlCenter-Settings.extension")
    }

    private static func open(_ string: String) {
        if let url = URL(string: string) { NSWorkspace.shared.open(url) }
    }
}
