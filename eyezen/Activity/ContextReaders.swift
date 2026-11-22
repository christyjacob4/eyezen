import AppKit
import ApplicationServices

/// Reads the active tab's URL and title from scriptable browsers via Apple Events.
/// Scripts run on the main actor (NSAppleScript isn't thread-safe) with a 1 s timeout,
/// so a hung browser can't stall the app.
/// Each browser asks the user once for permission (System Settings › Privacy › Automation).
final class BrowserTabReader {
    struct Tab: Equatable, Sendable {
        var url: String?
        var title: String?
    }

    /// Browsers that refused automation; we stop asking until reset.
    private(set) var deniedBundleIDs: Set<String> = []
    private var grantedBundleIDs: Set<String> = []
    private var requestingBundleIDs: Set<String> = []
    private var scripts: [String: NSAppleScript] = [:]
    private var cache: [String: (windowTitle: String?, tab: Tab, at: Date)] = [:]

    func resetDenials() { deniedBundleIDs.removeAll() }

    /// - Parameters:
    ///   - windowTitle: the focused window's title from Accessibility, if available. When it
    ///     hasn't changed, the previous tab is reused instead of sending another Apple Event.
    ///   - force: query even if nothing seems to have changed (e.g. right after an app switch).
    func activeTab(bundleID: String, windowTitle: String?, force: Bool) -> Tab? {
        guard let family = AppCatalog.browsers[bundleID], family != .titleOnly,
              !deniedBundleIDs.contains(bundleID), hasPermission(bundleID) else { return nil }

        if !force, let cached = cache[bundleID] {
            if let windowTitle, cached.windowTitle == windowTitle { return cached.tab }
            if windowTitle == nil, Date().timeIntervalSince(cached.at) < 15 { return cached.tab }
        }
        guard let tab = query(bundleID: bundleID, family: family) else { return nil }
        cache[bundleID] = (windowTitle, tab, Date())
        return tab
    }

    /// Checks Automation permission without prompting. If the user hasn't decided yet,
    /// asks on a background thread so the system prompt never blocks the main thread.
    private func hasPermission(_ bundleID: String) -> Bool {
        if grantedBundleIDs.contains(bundleID) { return true }
        switch Self.permission(for: bundleID, ask: false) {
        case .granted:
            grantedBundleIDs.insert(bundleID)
            return true
        case .denied:
            deniedBundleIDs.insert(bundleID)
            return false
        case .notDetermined:
            if requestingBundleIDs.insert(bundleID).inserted {
                Task.detached {
                    _ = Self.permission(for: bundleID, ask: true)
                    await MainActor.run { _ = self.requestingBundleIDs.remove(bundleID) }
                }
            }
            return false
        case .notRunning, .unknown:
            return false
        }
    }

    private func query(bundleID: String, family: BrowserFamily) -> Tab? {
        let script = scripts[bundleID] ?? makeScript(bundleID: bundleID, family: family)
        scripts[bundleID] = script

        var error: NSDictionary?
        let result = script.executeAndReturnError(&error)
        if let error {
            let code = error[NSAppleScript.errorNumber] as? Int ?? 0
            // -1743: not authorized. -1744: would require consent. -600: app not running.
            if code == -1743 || code == -1744 { deniedBundleIDs.insert(bundleID) }
            return nil
        }
        guard result.numberOfItems >= 2 else { return nil }
        return Tab(url: result.atIndex(1)?.stringValue, title: result.atIndex(2)?.stringValue)
    }

    private func makeScript(bundleID: String, family: BrowserFamily) -> NSAppleScript {
        let body: String = switch family {
        case .safari:
            """
            with timeout of 1 second
                tell application id "\(bundleID)"
                    if (count of windows) is 0 then return {"", ""}
                    set t to current tab of front window
                    return {URL of t, name of t}
                end tell
            end timeout
            """
        default:
            """
            with timeout of 1 second
                tell application id "\(bundleID)"
                    if (count of windows) is 0 then return {"", ""}
                    set t to active tab of front window
                    return {URL of t, title of t}
                end tell
            end timeout
            """
        }
        let script = NSAppleScript(source: body)!
        script.compileAndReturnError(nil)
        return script
    }

    /// Automation permission for a browser without prompting.
    nonisolated static func permission(for bundleID: String, ask: Bool) -> AutomationPermission {
        let target = NSAppleEventDescriptor(bundleIdentifier: bundleID)
        guard let desc = target.aeDesc else { return .unknown }
        let status = AEDeterminePermissionToAutomateTarget(desc, typeWildCard, typeWildCard, ask)
        switch status {
        case noErr: return .granted
        case OSStatus(errAEEventNotPermitted): return .denied
        case OSStatus(errAEEventWouldRequireUserConsent): return .notDetermined
        case OSStatus(procNotFound): return .notRunning
        default: return .unknown
        }
    }
}

nonisolated enum AutomationPermission: Sendable {
    case granted, denied, notDetermined, notRunning, unknown
}

/// Reads the focused window's title through the Accessibility API.
enum WindowTitleReader {
    static var isTrusted: Bool { AXIsProcessTrusted() }

    static func focusedWindowTitle(pid: pid_t) -> String? {
        guard AXIsProcessTrusted() else { return nil }
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.25)

        var window: CFTypeRef?
        guard AXUIElementCopyAttributeValue(app, kAXFocusedWindowAttribute as CFString, &window) == .success,
              let window, CFGetTypeID(window) == AXUIElementGetTypeID() else { return nil }

        var title: CFTypeRef?
        // `window` is an AXUIElement here; the type check above makes the cast safe.
        guard AXUIElementCopyAttributeValue(window as! AXUIElement, kAXTitleAttribute as CFString, &title) == .success
        else { return nil }
        return title as? String
    }
}
