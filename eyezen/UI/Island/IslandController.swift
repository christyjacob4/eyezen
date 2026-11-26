import AppKit
import Observation
import SwiftUI

/// What the island view draws. The controller owns it and the view observes it.
@Observable
final class IslandState {
    var layout: IslandLayout = .none
    var expanded = false
    /// Show the ring and countdown beside the notch while collapsed.
    var showsEars = true
    /// Cross-fade instead of growing, for Reduce Motion.
    var reduceMotion = false
}

/// Eyezen in the notch: a black pill that blends into the camera housing and grows
/// into a small control panel when the pointer reaches the notch. It's there for when
/// the menu bar is too full for macOS to show Eyezen's status item.
final class IslandController {
    private unowned let model: AppModel
    let state = IslandState()

    private var panel: IslandPanel?
    private var monitors: [Any] = []
    private var screenObserver: NSObjectProtocol?
    private var collapseTask: Task<Void, Never>?
    /// While open, the pointer is checked a few times a second: a panel that isn't key
    /// doesn't reliably get mouse-moved events.
    private var poll: Timer?
    /// Debug only: keeps the island open for screenshots.
    private var pinnedOpen = false

    /// How long the pointer can be away before the island closes.
    static let closeDelay: Duration = .milliseconds(300)

    init(model: AppModel) {
        self.model = model
    }

    func start() {
        screenObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didChangeScreenParametersNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.update() }
        }
        update()
        #if DEBUG
        if DemoMode.isOn, UserDefaults.standard.bool(forKey: "EyezenIslandExpanded") { pinOpen() }
        #endif
    }

    func stop() {
        if let screenObserver { NotificationCenter.default.removeObserver(screenObserver) }
        screenObserver = nil
        hide()
    }

    /// Shows, moves or hides the island to match the settings and the connected displays.
    func update() {
        let prefs = model.prefs
        guard prefs.notchIslandEnabled, let layout = Self.currentLayout(allowStrip: prefs.notchIslandWithoutNotch) else {
            hide()
            return
        }
        state.layout = layout
        state.showsEars = prefs.notchIslandEars && layout.hasNotch
        show()
    }

    /// Keeps the island open, for demo screenshots.
    func pinOpen() {
        pinnedOpen = true
        setExpanded(true)
        panel?.ignoresMouseEvents = false
    }

    // MARK: Layout

    /// The built-in display's notch if there is one, otherwise (when allowed) a strip at the
    /// top centre of the main display.
    private static func currentLayout(allowStrip: Bool) -> IslandLayout? {
        for screen in NSScreen.screens where screen.safeAreaInsets.top > 0 {
            if let notch = NotchGeometry.notch(screenFrame: screen.frame, safeAreaTop: screen.safeAreaInsets.top,
                                               topLeft: screen.auxiliaryTopLeftArea, topRight: screen.auxiliaryTopRightArea) {
                return IslandLayout(notch: notch, hasNotch: true)
            }
        }
        guard allowStrip, let screen = NSScreen.main ?? NSScreen.screens.first else { return nil }
        let menuBar = screen.frame.maxY - screen.visibleFrame.maxY
        return IslandLayout(notch: NotchGeometry.strip(screenFrame: screen.frame, menuBarHeight: menuBar), hasNotch: false)
    }

    // MARK: Window

    private func show() {
        let panel = self.panel ?? makePanel()
        self.panel = panel
        panel.setFrame(state.layout.panelFrame, display: true)
        panel.orderFrontRegardless()
        installMonitors()
    }

    private func hide() {
        removeMonitors()
        stopPolling()
        collapseTask?.cancel()
        collapseTask = nil
        state.expanded = false
        panel?.orderOut(nil)
    }

    private func makePanel() -> IslandPanel {
        let panel = IslandPanel(contentRect: state.layout.panelFrame)
        let hosting = IslandHostingView(rootView: IslandRoot(state: state, model: model))
        hosting.sizingOptions = []
        hosting.frame = NSRect(origin: .zero, size: state.layout.panelFrame.size)
        hosting.autoresizingMask = [.width, .height]
        panel.contentView = hosting
        return panel
    }

    // MARK: Pointer

    private func installMonitors() {
        guard monitors.isEmpty else { return }
        let mask: NSEvent.EventTypeMask = [.mouseMoved, .leftMouseDragged]
        if let global = NSEvent.addGlobalMonitorForEvents(matching: mask, handler: { [weak self] _ in
            MainActor.assumeIsolated { self?.pointerMoved() }
        }) {
            monitors.append(global)
        }
        if let local = NSEvent.addLocalMonitorForEvents(matching: mask, handler: { [weak self] event in
            MainActor.assumeIsolated { self?.pointerMoved() }
            return event
        }) {
            monitors.append(local)
        }
    }

    private func removeMonitors() {
        for monitor in monitors { NSEvent.removeMonitor(monitor) }
        monitors.removeAll()
    }

    private func pointerMoved() {
        guard panel?.isVisible == true else { return }
        if pinnedOpen {
            panel?.ignoresMouseEvents = false
            return
        }
        let decision = IslandHover.decide(pointer: NSEvent.mouseLocation, layout: state.layout, expanded: state.expanded)
        panel?.ignoresMouseEvents = !decision.acceptsMouse

        if decision.inside {
            collapseTask?.cancel()
            collapseTask = nil
            if !state.expanded { setExpanded(true) }
        } else if state.expanded, collapseTask == nil {
            debugLog("pointer left, closing soon")
            collapseTask = Task { [weak self] in
                try? await Task.sleep(for: Self.closeDelay)
                guard !Task.isCancelled, let self else { return }
                self.collapseTask = nil
                self.setExpanded(false)
            }
        }
    }

    private func setExpanded(_ expanded: Bool) {
        guard state.expanded != expanded else { return }
        let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        state.reduceMotion = reduceMotion
        withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.35, bounce: 0.2)) {
            state.expanded = expanded
        }
        if expanded {
            startPolling()
            // The pointer is already over the pill, so the next click should land.
            panel?.ignoresMouseEvents = !IslandHover.decide(pointer: NSEvent.mouseLocation, layout: state.layout,
                                                            expanded: true).acceptsMouse
        } else {
            stopPolling()
            panel?.ignoresMouseEvents = true
        }
        debugLog(expanded ? "expanded" : "collapsed")
    }

    /// Demo runs log what the island does, for scripted checks.
    private func debugLog(_ message: String) {
        #if DEBUG
        guard DemoMode.isOn else { return }
        let p = NSEvent.mouseLocation
        let line = "[island] \(Date().formatted(.iso8601.time(includingFractionalSeconds: true))) \(message) pointer=(\(Int(p.x)), \(Int(p.y))) expanded=\(state.expanded) ignoresMouse=\(panel?.ignoresMouseEvents ?? true)\n"
        FileHandle.standardError.write(Data(line.utf8))
        #endif
    }

    private func startPolling() {
        guard poll == nil else { return }
        let timer = Timer(timeInterval: 0.05, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.pointerMoved() }
        }
        RunLoop.main.add(timer, forMode: .common)
        poll = timer
    }

    private func stopPolling() {
        poll?.invalidate()
        poll = nil
    }
}

/// A borderless panel above the menu bar that never takes focus or shows up in the
/// Dock, the app switcher or Mission Control.
private final class IslandPanel: NSPanel {
    init(contentRect: NSRect) {
        super.init(contentRect: contentRect, styleMask: [.borderless, .nonactivatingPanel], backing: .buffered, defer: false)
        // Above the menu bar, so the island covers it beside the notch. (Don't set
        // `isFloatingPanel` after this: it resets the level to `.floating`.)
        level = NSWindow.Level(rawValue: NSWindow.Level.mainMenu.rawValue + 3)
        collectionBehavior = [.canJoinAllSpaces, .stationary, .fullScreenAuxiliary, .ignoresCycle]
        hidesOnDeactivate = false
        becomesKeyOnlyIfNeeded = true
        isOpaque = false
        backgroundColor = .clear
        hasShadow = false
        isMovable = false
        isReleasedWhenClosed = false
        animationBehavior = .none
        acceptsMouseMovedEvents = true
        ignoresMouseEvents = true
    }

    override var canBecomeKey: Bool { false }
    override var canBecomeMain: Bool { false }

    /// Windows are normally kept below the menu bar; this one belongs in it.
    override func constrainFrameRect(_ frameRect: NSRect, to screen: NSScreen?) -> NSRect { frameRect }
}

/// Lets the first click on a button work even though the panel is never key.
private final class IslandHostingView: NSHostingView<IslandRoot> {
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }
}
