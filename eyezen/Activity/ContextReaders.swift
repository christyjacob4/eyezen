import AppKit
import ApplicationServices

/// Reads the active tab's URL and title. Scriptable browsers (Chrome's family, Safari's)
/// are asked over Apple Events: scripts run on the main actor (NSAppleScript isn't
/// thread-safe) with a 1 s timeout, so a hung browser can't stall the app, and each browser
/// asks the user once for permission (System Settings › Privacy › Automation). The rest,
/// like Firefox, are read through Accessibility, off the main actor.
final class BrowserTabReader {
    struct Tab: Equatable, Sendable {
        var url: String?
        var title: String?
        /// An incognito or private window: nothing about the page is kept.
        var isPrivate = false
    }

    /// What private browsing is recorded as, in place of the site and page.
    static let privateTitle = "Private browsing"

    /// Safari and Firefox put "Private Browsing" at the end of a private window's title
    /// (Safari as ", Private Browsing", Firefox after a dash). A page whose own title ends
    /// that way is treated as private too, which errs on the right side.
    nonisolated static func isPrivateWindowTitle(_ title: String?) -> Bool {
        guard let title = title?.trimmingCharacters(in: .whitespaces) else { return false }
        return title.range(of: "Private Browsing", options: [.caseInsensitive, .anchored, .backwards]) != nil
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
    func activeTab(bundleID: String, pid: pid_t, windowTitle: String?, force: Bool) async -> Tab? {
        guard let family = AppCatalog.browserFamily(bundleID) else { return nil }
        if family != .accessibility {
            guard !deniedBundleIDs.contains(bundleID), hasPermission(bundleID) else { return nil }
        }

        if !force, let cached = cache[bundleID] {
            if let windowTitle, cached.windowTitle == windowTitle { return cached.tab }
            if windowTitle == nil, Date().timeIntervalSince(cached.at) < 15 { return cached.tab }
        }
        let tab: Tab?
        if family == .accessibility {
            // Walking another app's window is slow-ish, so it happens off the main actor.
            let url = await Task.detached { WindowTitleReader.focusedPageURL(pid: pid) }.value
            tab = url == nil && windowTitle == nil ? nil : Tab(url: url, title: windowTitle)
        } else {
            tab = query(bundleID: bundleID, family: family)
        }
        guard let tab else { return nil }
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
        if result.numberOfItems >= 3, result.atIndex(3)?.stringValue == "incognito" {
            return Tab(url: nil, title: nil, isPrivate: true)
        }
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
            // Chrome's family says whether a window is incognito (its `mode`, asked by its
            // raw code so browsers without it still compile). An incognito window's page is
            // never asked for.
            """
            with timeout of 1 second
                tell application id "\(bundleID)"
                    if (count of windows) is 0 then return {"", ""}
                    set m to "normal"
                    try
                        set m to («class mode» of front window) as text
                    end try
                    if m is "incognito" then return {"", "", "incognito"}
                    set t to active tab of front window
                    return {URL of t, title of t, m}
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

    /// The address of the page in the focused window, from the web area that browsers show
    /// Accessibility: the way in for browsers that can't be asked over Apple Events, like
    /// Firefox. It looks a few levels down the window and gives up quickly; it never goes
    /// inside the page itself.
    nonisolated static func focusedPageURL(pid: pid_t) -> String? {
        guard AXIsProcessTrusted() else { return nil }
        let app = AXUIElementCreateApplication(pid)
        AXUIElementSetMessagingTimeout(app, 0.25)
        guard let window = element(app, kAXFocusedWindowAttribute) else { return nil }

        var queue: [(element: AXUIElement, depth: Int)] = [(window, 0)]
        var next = 0
        while next < queue.count, next < 300 {
            let (element, depth) = queue[next]
            next += 1
            AXUIElementSetMessagingTimeout(element, 0.25)
            if string(element, kAXRoleAttribute) == "AXWebArea" {
                if let url = url(element) { return url }
                continue
            }
            guard depth < 10, let children = children(element) else { continue }
            queue.append(contentsOf: children.map { ($0, depth + 1) })
        }
        return nil
    }

    private nonisolated static func element(_ element: AXUIElement, _ attribute: String) -> AXUIElement? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success,
              let value, CFGetTypeID(value) == AXUIElementGetTypeID() else { return nil }
        // The type check above makes the cast safe.
        return (value as! AXUIElement)
    }

    private nonisolated static func string(_ element: AXUIElement, _ attribute: String) -> String? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, attribute as CFString, &value) == .success else { return nil }
        return value as? String
    }

    private nonisolated static func children(_ element: AXUIElement) -> [AXUIElement]? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXChildrenAttribute as CFString, &value) == .success else { return nil }
        return value as? [AXUIElement]
    }

    private nonisolated static func url(_ element: AXUIElement) -> String? {
        var value: CFTypeRef?
        guard AXUIElementCopyAttributeValue(element, kAXURLAttribute as CFString, &value) == .success,
              let value else { return nil }
        let url: String? = if CFGetTypeID(value) == CFURLGetTypeID() {
            // The type check above makes the cast safe.
            ((value as! CFURL) as URL).absoluteString
        } else {
            value as? String
        }
        // Only real pages: not about:blank, a new-tab page or a PDF viewer's internals.
        guard let url, url.hasPrefix("http://") || url.hasPrefix("https://") || url.hasPrefix("file://") else { return nil }
        return url
    }
}
