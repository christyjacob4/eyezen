import AppKit
import OSLog
import SwiftUI

/// Why the panel opened or closed, for `log stream --predicate 'subsystem == "orionlabs.work.eyezen"'`.
private let log = Logger(subsystem: "orionlabs.work.eyezen", category: "MenuBar")

/// Eyezen's menu bar item and the panel that drops down from it.
///
/// The item is Eyezen's eye and the time left, drawn live by SwiftUI so it can blink and
/// animate. A click highlights it, like any menu bar item, and the panel grows out from under
/// it; a click anywhere else, the item again, Esc, or opening a window from it closes it. When
/// the last of the day's rings closes, a small panel comes out on its own for a few seconds to
/// say so.
final class StatusBarController: NSObject {
    private unowned let model: AppModel
    let panelState = MenuPanelState()

    private var item: NSStatusItem?
    private var panel: MenuPanelWindow?
    private var monitors: [Any] = []
    private var resignObserver: NSObjectProtocol?
    private var hideTask: Task<Void, Never>?
    private var celebrationTask: Task<Void, Never>?
    /// Debug only: keeps the panel open for screenshots.
    private var pinned = false
    /// Bumped on every open and close, so a step scheduled by one never lands after the other.
    private var generation = 0
    /// When the panel last opened: the click that opened it can still be on its way to the
    /// other monitors, and mustn't close it again.
    private var openedAt = Date.distantPast

    /// How long the celebration stays out.
    static let celebrationLength: Duration = .milliseconds(3500)

    init(model: AppModel) {
        self.model = model
        super.init()
        panelState.close = { [weak self] in self?.close(because: "the panel asked") }
        panelState.expand = { [weak self] in self?.open() }
        panelState.onContentHeight = { [weak self] _ in self?.fitWindow() }
        model.rings.onAllClosed = { [weak self] in self?.celebrate() }
    }

    func start() {
        guard item == nil else { return }
        // The first item this app makes, so it's "Item-0", whose place `StatusItemPosition` keeps.
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        self.item = item
        guard let button = item.button else { return }
        button.target = self
        button.action = #selector(itemClicked(_:))
        // On the press, like the system's own items.
        button.sendAction(on: [.leftMouseDown, .rightMouseDown])
        button.setAccessibilityLabel("Eyezen")

        let label = StatusLabelHostingView(rootView: StatusItemRoot(model: model) { [weak item] width in
            item?.length = ceil(width)
        })
        label.frame = button.bounds
        label.autoresizingMask = [.width, .height]
        button.addSubview(label)
    }

    func stop() {
        removeMonitors()
        panel?.orderOut(nil)
        if let item { NSStatusBar.system.removeStatusItem(item) }
        item = nil
    }

    #if DEBUG
    var debugPanel: NSWindow? { panel }
    var debugItem: NSStatusItem? { item }
    #endif

    /// Keeps the panel open, for demo screenshots.
    func pinOpen() {
        pinned = true
        open()
    }

    // MARK: Opening and closing

    @objc private func itemClicked(_ sender: Any?) {
        log.notice("item clicked while \(String(describing: self.panelState.presentation), privacy: .public)")
        panelState.presentation == .open ? close(because: "the item was clicked again") : open()
    }

    /// Opens the panel, or turns the celebration into the full panel.
    func open() {
        guard panelState.presentation != .open else { return }
        guard let layout = currentLayout() else {
            log.error("can't open: the item has no window or screen")
            return
        }
        log.notice("opening under the item at \(String(describing: layout.item), privacy: .public)")
        openedAt = .now
        hideTask?.cancel()
        celebrationTask?.cancel()
        panelState.layout = layout
        panelState.reloadToday(model)
        let panel = showPanel()
        panel.makeKey()
        installMonitors()
        present(.open)
        setHighlighted(true)
        reportWhetherShown(panel)
    }

    /// Logs whether the window server actually put the panel on screen in the current Space,
    /// so an open that nobody can see shows up in the log rather than as nothing happening.
    private func reportWhetherShown(_ panel: NSWindow) {
        let number = CGWindowID(panel.windowNumber)
        Task {
            try? await Task.sleep(for: .milliseconds(300))
            let info = CGWindowListCopyWindowInfo([.optionIncludingWindow], number) as? [[String: Any]]
            let onScreen = info?.first?[kCGWindowIsOnscreen as String] as? Bool ?? false
            if onScreen {
                log.notice("panel is on screen")
            } else {
                log.error("panel opened but isn't on screen (on the active Space: \(panel.isOnActiveSpace))")
            }
        }
    }

    /// Closes the panel: it fades and settles back towards the item, then goes.
    func close(because reason: String = "asked") {
        guard panelState.presentation != .closed, !pinned else { return }
        log.notice("closing: \(reason, privacy: .public)")
        generation += 1
        celebrationTask?.cancel()
        removeMonitors()
        setHighlighted(false)
        // Clicks go straight through to whatever is underneath while it fades.
        panel?.ignoresMouseEvents = true
        withAnimation(panelState.reduceMotion ? .easeOut(duration: 0.15) : .easeIn(duration: 0.14)) {
            panelState.presentation = .closed
        }
        hideTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(180))
            guard let self, !Task.isCancelled else { return }
            self.panel?.orderOut(nil)
        }
    }

    /// Comes out for a few seconds when the last of today's rings closes, then goes again,
    /// unless the pointer has moved onto it. It doesn't take the keyboard from what you're doing.
    private func celebrate() {
        guard panelState.presentation == .closed, model.license.isUnlocked, let layout = currentLayout() else { return }
        hideTask?.cancel()
        panelState.layout = layout
        showPanel()
        installMonitors()
        present(.celebrating)
        celebrationTask = Task { [weak self] in
            try? await Task.sleep(for: Self.celebrationLength)
            guard let self, !Task.isCancelled, self.panelState.presentation == .celebrating else { return }
            if self.pointerIsOnPanel { self.open() } else { self.close(because: "the celebration is over") }
        }
    }

    @discardableResult
    private func showPanel() -> MenuPanelWindow {
        let panel = self.panel ?? makePanel()
        self.panel = panel
        panel.setFrame(panelState.layout.windowFrame(height: panelState.contentHeight), display: true)
        // Said outright: left to work it out from what's drawn, the window server treats a
        // SwiftUI panel as see-through and every click falls through to the window behind.
        panel.ignoresMouseEvents = false
        panel.orderFrontRegardless()
        return panel
    }

    private func present(_ presentation: MenuPanelState.Presentation) {
        let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        panelState.reduceMotion = reduceMotion
        withAnimation(.smooth(duration: 0.25)) { panelState.content = presentation }
        generation += 1
        let generation = generation
        // On the next frame, so the panel grows from where it rests rather than appearing open.
        DispatchQueue.main.async { [self] in
            guard generation == self.generation else { return }
            withAnimation(reduceMotion ? .easeOut(duration: 0.18) : .spring(duration: 0.34, bounce: 0.22)) {
                panelState.presentation = presentation
            }
        }
    }

    /// The window follows the panel's height, so clicks below it reach what's underneath.
    private func fitWindow() {
        guard let panel, panel.isVisible else { return }
        panel.setFrame(panelState.layout.windowFrame(height: panelState.contentHeight), display: true)
    }

    /// The item stays highlighted while its panel is out, as with any menu bar item.
    private func setHighlighted(_ highlighted: Bool) {
        // After the button has finished handling its own click.
        DispatchQueue.main.async { [weak self] in self?.item?.button?.highlight(highlighted) }
    }

    // MARK: Where it goes

    private func currentLayout() -> MenuPanelLayout? {
        guard let button = item?.button, let window = button.window,
              let screen = window.screen ?? NSScreen.main else { return nil }
        let frame = window.convertToScreen(button.convert(button.bounds, to: nil))
        let menuBar = max(window.frame.height, screen.frame.maxY - screen.visibleFrame.maxY, frame.height)
        return MenuPanelLayout(item: frame, screen: screen.frame, menuBarHeight: menuBar)
    }

    private var pointerIsOnPanel: Bool {
        let layout = panelState.layout
        let window = layout.windowFrame(height: panelState.contentHeight)
        let local = layout.panel(height: panelState.contentHeight)
        let onScreen = CGRect(x: window.minX + local.minX, y: window.maxY - local.maxY, width: local.width, height: local.height)
        return onScreen.insetBy(dx: -4, dy: -4).contains(NSEvent.mouseLocation)
    }

    // MARK: Clicks elsewhere

    private func installMonitors() {
        guard monitors.isEmpty else { return }
        // Clicks in other apps, the desktop or other menu bar items. Since macOS 26, Control
        // Center draws every menu bar item, Eyezen's too, so a click on the item itself also
        // arrives here, as a click in another app. That one belongs to the item's own action,
        // which toggles the panel; closing here as well would shut the panel the moment the
        // click opened it.
        if let global = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown], handler: { [weak self] event in
            // Global events have no window, so this is on the screen.
            let location = event.locationInWindow
            MainActor.assumeIsolated {
                guard let self else { return }
                if Self.isOnItem(location, item: self.currentLayout()?.item) {
                    log.notice("click on the item, left to its action")
                    return
                }
                self.close(because: "a click in another app at \(String(describing: location))")
            }
        }) {
            monitors.append(global)
        }
        // Clicks in Eyezen's own windows, and Esc.
        if let local = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .keyDown], handler: { [weak self] event in
            let isKey = event.type == .keyDown
            let isEscape = Self.isEscape(event)
            let windowNumber = event.windowNumber
            let consumed = MainActor.assumeIsolated { () -> Bool in
                guard let self else { return false }
                let panelNumber = self.panel?.windowNumber
                if isKey {
                    guard isEscape, windowNumber == panelNumber else { return false }
                    self.close(because: "Esc")
                    return true
                }
                // A click on the item itself toggles through its action instead, and menus
                // opened from the panel (the rhythm picker, say) belong to it.
                let window = NSApp.window(withWindowNumber: windowNumber)
                let isMenu = (window?.level.rawValue ?? 0) >= NSWindow.Level.popUpMenu.rawValue
                    && window?.windowNumber != panelNumber
                if windowNumber != panelNumber, windowNumber != self.item?.button?.window?.windowNumber, !isMenu,
                   !Self.isOnItem(NSEvent.mouseLocation, item: self.currentLayout()?.item) {
                    self.close(because: "a click in another Eyezen window")
                }
                return false
            }
            return consumed ? nil : event
        }) {
            monitors.append(local)
        }
        resignObserver = NotificationCenter.default.addObserver(
            forName: NSWindow.didResignKeyNotification, object: panel, queue: .main
        ) { [weak self] _ in
            // Switching apps with ⌘-Tab, say.
            MainActor.assumeIsolated {
                guard let self, self.panelState.presentation == .open else { return }
                // Opening can briefly shuffle the key window; only a later change means you've moved on.
                guard Date.now.timeIntervalSince(self.openedAt) > 0.4 else {
                    log.notice("lost the keyboard right after opening; staying open")
                    return
                }
                self.close(because: "another window took the keyboard")
            }
        }
    }

    /// Whether a click at `location` (on screen) landed on the menu bar item, with a point of slack.
    nonisolated static func isOnItem(_ location: CGPoint, item: CGRect?) -> Bool {
        guard let item, !item.isEmpty else { return false }
        return item.insetBy(dx: -1, dy: -1).contains(location)
    }

    /// Esc, and only Esc. Asking a mouse event for its key code raises an exception, and AppKit
    /// then quietly drops the event: every click in the panel went missing that way.
    nonisolated static func isEscape(_ event: NSEvent) -> Bool {
        event.type == .keyDown && event.keyCode == 53
    }

    private func removeMonitors() {
        for monitor in monitors { NSEvent.removeMonitor(monitor) }
        monitors.removeAll()
        if let resignObserver { NotificationCenter.default.removeObserver(resignObserver) }
        resignObserver = nil
    }

    private func makePanel() -> MenuPanelWindow {
        let frame = panelState.layout.windowFrame(height: panelState.contentHeight)
        let panel = MenuPanelWindow(contentRect: frame)
        let hosting = MenuPanelHostingView(rootView: MenuPanelRoot(state: panelState, model: model))
        hosting.sizingOptions = []
        hosting.frame = NSRect(origin: .zero, size: frame.size)
        hosting.autoresizingMask = [.width, .height]
        panel.contentView = hosting
        return panel
    }
}

/// The SwiftUI root for the item: the live label, reporting its width so the item fits it.
/// It also hands the model SwiftUI's window opener, since the item is the one view that's
/// always there.
private struct StatusItemRoot: View {
    let model: AppModel
    let onWidth: (CGFloat) -> Void

    @Environment(\.openWindow) private var openWindow

    var body: some View {
        LiveStatusLabel()
            .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { onWidth($0) }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .environment(model)
            .task {
                model.openWindowAction = openWindow
                if !SharedModelContainer.isRunningTests { model.presentFirstRun() }
            }
    }
}

/// Draws the label inside the item's button, but leaves the clicks to the button.
private final class StatusLabelHostingView: NSHostingView<StatusItemRoot> {
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}

/// A borderless panel under the menu bar that doesn't activate Eyezen or show up in the Dock,
/// the app switcher or Mission Control. It takes the keyboard while open, for Esc.
private final class MenuPanelWindow: NSPanel {
    init(contentRect: NSRect) {
        super.init(contentRect: contentRect, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        // Where menus open from the menu bar. (Don't set `isFloatingPanel` after this: it
        // resets the level to `.floating`.)
        level = .popUpMenu
        // On every Space, and over other apps' full screen Spaces too: `fullScreenAuxiliary`
        // alone only lets it sit beside Eyezen's own full screen windows, so from a full screen
        // app the panel opened where nobody could see it. `canJoinAllApplications` is what
        // AppKit has for floating windows and overlays like this one.
        collectionBehavior = [.canJoinAllSpaces, .canJoinAllApplications, .fullScreenAuxiliary, .stationary, .ignoresCycle]
        hidesOnDeactivate = false
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        isMovable = false
        isReleasedWhenClosed = false
        animationBehavior = .none
    }

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }
}

/// Lets the first click on a button work while the panel isn't key yet.
private final class MenuPanelHostingView: NSHostingView<MenuPanelRoot> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
