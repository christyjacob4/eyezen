import AppKit
import SwiftUI

/// Eyezen's menu bar item and the island that grows out of it.
///
/// The item is Eyezen's eye and the time left, drawn live by SwiftUI so it can blink and
/// animate. A click turns the item into a black pill that grows down into a panel hanging from
/// the top of the screen; a click anywhere else, Esc, or opening a window from it closes it
/// again. When the last of the day's rings closes, the island comes out on its own for a few
/// seconds to say so.
final class StatusBarController: NSObject {
    private unowned let model: AppModel
    let island = StatusIslandState()

    private var item: NSStatusItem?
    private var panel: StatusIslandPanel?
    private var monitors: [Any] = []
    private var resignObserver: NSObjectProtocol?
    private var hideTask: Task<Void, Never>?
    private var celebrationTask: Task<Void, Never>?
    /// Debug only: keeps the island open for screenshots.
    private var pinned = false
    /// Bumped on every open and close, so a step scheduled by one never lands after the other.
    private var generation = 0

    /// How long the island stays out to celebrate closing every ring.
    static let celebrationLength: Duration = .milliseconds(3500)

    init(model: AppModel) {
        self.model = model
        super.init()
        island.close = { [weak self] in self?.close() }
        island.expand = { [weak self] in self?.open() }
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

    /// Keeps the island open, for demo screenshots.
    func pinOpen() {
        pinned = true
        open()
    }

    // MARK: Opening and closing

    @objc private func itemClicked(_ sender: Any?) {
        island.presentation == .open ? close() : open()
    }

    /// Opens the island, or turns the celebration into the full panel.
    func open() {
        guard island.presentation != .open, let layout = currentLayout() else { return }
        hideTask?.cancel()
        celebrationTask?.cancel()
        let wasClosed = island.presentation == .closed
        island.layout = layout
        island.reloadToday(model)
        let panel = showPanel(frame: layout.windowFrame, reset: wasClosed)
        panel.makeKey()
        installMonitors()
        present(.open)
    }

    /// Closes the island: the content fades, the panel shrinks back into the pill over the
    /// item, and the pill fades to show the item again.
    func close() {
        guard island.presentation != .closed, !pinned else { return }
        generation += 1
        celebrationTask?.cancel()
        removeMonitors()
        let reduceMotion = island.reduceMotion
        withAnimation(reduceMotion ? .easeInOut(duration: 0.18) : .spring(duration: 0.34, bounce: 0)) {
            island.presentation = .closed
        }
        hideTask = Task { [weak self] in
            try? await Task.sleep(for: .milliseconds(reduceMotion ? 100 : 270))
            guard let self, !Task.isCancelled else { return }
            withAnimation(.easeIn(duration: 0.12)) { self.island.visible = false }
            try? await Task.sleep(for: .milliseconds(150))
            guard !Task.isCancelled else { return }
            self.panel?.orderOut(nil)
        }
    }

    /// Comes out for a few seconds when the last of today's rings closes, then tucks back in,
    /// unless the pointer has moved onto it. It doesn't take the keyboard from what you're doing.
    private func celebrate() {
        guard island.presentation == .closed, model.license.isUnlocked, let layout = currentLayout() else { return }
        hideTask?.cancel()
        island.layout = layout
        showPanel(frame: layout.windowFrame, reset: true)
        installMonitors()
        present(.celebrating)
        celebrationTask = Task { [weak self] in
            try? await Task.sleep(for: Self.celebrationLength)
            guard let self, !Task.isCancelled, self.island.presentation == .celebrating else { return }
            if self.pointerIsOnIsland { self.open() } else { self.close() }
        }
    }

    @discardableResult
    private func showPanel(frame: CGRect, reset: Bool) -> StatusIslandPanel {
        let panel = self.panel ?? makePanel(frame: frame)
        self.panel = panel
        if reset {
            island.visible = false
            panel.setFrame(frame, display: true)
        }
        panel.orderFrontRegardless()
        return panel
    }

    private func present(_ presentation: StatusIslandState.Presentation) {
        let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        island.reduceMotion = reduceMotion
        island.content = presentation
        generation += 1
        let generation = generation
        // The pill fades in over the item quickly, then grows on the next frame, so it starts
        // from exactly where the item is.
        withAnimation(.easeOut(duration: 0.08)) { island.visible = true }
        DispatchQueue.main.async { [self] in
            guard generation == self.generation else { return }
            // Opening has a touch of spring; closing settles without overshoot.
            withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.44, bounce: 0.18)) {
                island.presentation = presentation
            }
        }
    }

    // MARK: Where it goes

    private func currentLayout() -> StatusIslandLayout? {
        guard let button = item?.button, let window = button.window,
              let screen = window.screen ?? NSScreen.main else { return nil }
        let frame = window.convertToScreen(button.convert(button.bounds, to: nil))
        let menuBar = max(window.frame.height, screen.frame.maxY - screen.visibleFrame.maxY, frame.height)
        return StatusIslandLayout(item: frame, screen: screen.frame, menuBarHeight: menuBar)
    }

    private var pointerIsOnIsland: Bool {
        let layout = island.layout
        let window = layout.windowFrame
        let local = layout.island(height: island.contentHeight)
        let onScreen = CGRect(x: window.minX + local.minX, y: window.maxY - local.maxY, width: local.width, height: local.height)
        return onScreen.insetBy(dx: -4, dy: -4).contains(NSEvent.mouseLocation)
    }

    // MARK: Clicks elsewhere

    private func installMonitors() {
        guard monitors.isEmpty else { return }
        // Clicks in other apps, the desktop or other menu bar items.
        if let global = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown], handler: { [weak self] _ in
            MainActor.assumeIsolated { self?.close() }
        }) {
            monitors.append(global)
        }
        // Clicks in Eyezen's own windows, and Esc.
        if let local = NSEvent.addLocalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown, .keyDown], handler: { [weak self] event in
            let isKey = event.type == .keyDown
            let isEscape = event.keyCode == 53
            let windowNumber = event.windowNumber
            let consumed = MainActor.assumeIsolated { () -> Bool in
                guard let self else { return false }
                let panelNumber = self.panel?.windowNumber
                if isKey {
                    guard isEscape, windowNumber == panelNumber else { return false }
                    self.close()
                    return true
                }
                // A click on the item itself toggles through its action instead, and menus
                // opened from the island (the rhythm picker, say) belong to it.
                let window = NSApp.window(withWindowNumber: windowNumber)
                let isMenu = (window?.level.rawValue ?? 0) >= NSWindow.Level.popUpMenu.rawValue
                if windowNumber != panelNumber, windowNumber != self.item?.button?.window?.windowNumber, !isMenu {
                    self.close()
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
                guard let self, self.island.presentation == .open else { return }
                self.close()
            }
        }
    }

    private func removeMonitors() {
        for monitor in monitors { NSEvent.removeMonitor(monitor) }
        monitors.removeAll()
        if let resignObserver { NotificationCenter.default.removeObserver(resignObserver) }
        resignObserver = nil
    }

    private func makePanel(frame: CGRect) -> StatusIslandPanel {
        let panel = StatusIslandPanel(contentRect: frame)
        let hosting = StatusIslandHostingView(rootView: StatusIslandRoot(state: island, model: model))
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
            .fixedSize()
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

/// A borderless panel above the menu bar that doesn't activate Eyezen or show up in the
/// Dock, the app switcher or Mission Control. It takes the keyboard while open, for Esc.
private final class StatusIslandPanel: NSPanel {
    init(contentRect: NSRect) {
        super.init(contentRect: contentRect, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        // Above the menu bar, so the island covers it around the item. (Don't set
        // `isFloatingPanel` after this: it resets the level to `.floating`.)
        level = NSWindow.Level(rawValue: NSWindow.Level.mainMenu.rawValue + 3)
        collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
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

    /// Windows are normally kept below the menu bar; this one belongs in it.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
}

/// Lets the first click on a button work while the panel isn't key yet.
private final class StatusIslandHostingView: NSHostingView<StatusIslandRoot> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
