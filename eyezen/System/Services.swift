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
        return [bell] + (names.isEmpty ? ["Glass", "Hero", "Ping", "Pop", "Purr", "Submarine", "Tink"] : names)
    }

    /// Eyezen's own: one soft strike of a singing bowl.
    nonisolated static let bell = "Soft bell"
    private static let bowl = Bundle.main.url(forResource: "bell", withExtension: "m4a").flatMap { NSSound(contentsOf: $0, byReference: true) }

    static func play(_ name: String, volume: Double) {
        guard !name.isEmpty, let sound = (name == bell ? bowl : NSSound(named: NSSound.Name(name)))?.copy() as? NSSound else { return }
        sound.volume = Float(max(0, min(1, volume)))
        sound.play()
    }
}

// MARK: - Notifications

/// Tells you when you've earned an award. The heads-up before a break is the app's own (`HeadsUpController`).
final class NotificationService: NSObject, UNUserNotificationCenterDelegate {
    private let center = UNUserNotificationCenter.current()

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

    /// "New award: Week of rest". Shows only if notifications are allowed.
    func postAward(_ award: Award) {
        let content = UNMutableNotificationContent()
        content.title = "New award: \(award.title)"
        content.body = award.description
        center.add(UNNotificationRequest(identifier: "award-\(award.id)", content: content, trigger: nil))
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

    /// What System Settings calls the permission to read other apps' windows and press Play/Pause.
    static var accessibilityName: String {
        if #available(macOS 27.3, *) { "System & App Protection Override" } else { "Accessibility" }
    }

    /// From macOS 27.3, asking shows nothing and lists nothing: people add the app themselves, for the apps they pick or for all.
    static var accessibilitySteps: String? {
        if #available(macOS 27.3, *) {
            "In System Settings, click +, choose Eyezen, then Choose Apps, and pick the ones whose titles you want."
        } else { nil }
    }

    /// Asks for it, which on older versions of macOS also adds Eyezen to the list, and opens the list.
    static func askForAccessibility() {
        // The value of kAXTrustedCheckOptionPrompt; the global itself isn't concurrency-safe in Swift 6.
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        _ = AXIsProcessTrustedWithOptions(options)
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
