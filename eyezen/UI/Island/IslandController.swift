import AppKit
import Observation
import SwiftUI

/// What the island view draws. The controller owns it and the view observes it.
@Observable
final class IslandState {
    var layout: IslandLayout = .none
    var expanded = false
    /// The pointer is over the closed island's badge (or the bare notch), which lights up
    /// to say a click opens it.
    var hovering = false
    /// Show the badge (the time left) left of the notch while collapsed, if the settings
    /// allow it and the display has a notch.
    var showsEars = true
    /// Cross-fade instead of growing, for Reduce Motion.
    var reduceMotion = false
    /// Open for a moment because the last of today's rings just closed.
    var celebrating = false
    /// Opens the island, when its badge (or the bare notch) is clicked.
    @ObservationIgnored var open: () -> Void = {}
    /// Closes the island after one of its buttons opens a window.
    @ObservationIgnored var dismiss: () -> Void = {}

    /// The badge only appears while the timer is running or paused.
    static func earsVisible(setting: Bool, phase: Phase) -> Bool {
        setting && phase != .idle
    }
}

/// Eyezen in the notch: a black pill that blends into the camera housing, with a small
/// badge to its left. The badge lights up under the pointer and a click grows the pill into
/// a control panel, which closes again once the pointer leaves it. It's there for when the
/// menu bar is too full for macOS to show Eyezen's status item.
final class IslandController {
    private unowned let model: AppModel
    let state = IslandState()

    private var panel: IslandPanel?
    private var monitors: [Any] = []
    private var screenObserver: NSObjectProtocol?
    private var collapseTask: Task<Void, Never>?
    /// While the pointer is on the island, it's checked a few times a second: a panel that
    /// isn't key doesn't reliably get mouse-moved events.
    private var poll: Timer?
    /// Debug only: keeps the island open for screenshots.
    private var pinnedOpen = false
    private var celebrationTask: Task<Void, Never>?

    /// How long the island stays open to celebrate closing every ring.
    static let celebrationLength: Duration = .milliseconds(3500)

    /// How long the pointer can be away before the island closes.
    static let closeDelay: Duration = .milliseconds(300)

    init(model: AppModel) {
        self.model = model
        state.open = { [weak self] in self?.open() }
        state.dismiss = { [weak self] in self?.dismiss() }
        model.rings.onAllClosed = { [weak self] in self?.celebrate() }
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
        state.showsEars = prefs.timerPlacement == .notch && layout.hasNotch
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
        state.hovering = false
        // Hidden, it shows no time, so the menu bar does.
        state.showsEars = false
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
        let decision = IslandHover.decide(pointer: NSEvent.mouseLocation, layout: state.layout,
                                          expanded: state.expanded, ears: earsVisible)
        panel?.ignoresMouseEvents = !decision.acceptsMouse

        if !state.expanded {
            // Closed, the pointer only lights the badge up; a click opens the island.
            setHovering(decision.inside)
        } else if decision.inside {
            collapseTask?.cancel()
            collapseTask = nil
        } else if collapseTask == nil, !state.celebrating {
            debugLog("pointer left, closing soon")
            collapseTask = Task { [weak self] in
                try? await Task.sleep(for: Self.closeDelay)
                guard !Task.isCancelled, let self else { return }
                self.collapseTask = nil
                self.setExpanded(false)
            }
        }
    }

    /// Opens the island for a few seconds when the last of today's rings closes, then tucks
    /// it back in, unless the pointer has moved onto it meanwhile.
    private func celebrate() {
        guard panel?.isVisible == true, !pinnedOpen, model.license.isUnlocked else { return }
        celebrationTask?.cancel()
        debugLog("celebrating")
        withAnimation(.easeInOut(duration: 0.2)) { state.celebrating = true }
        setExpanded(true)
        celebrationTask = Task { [weak self] in
            try? await Task.sleep(for: Self.celebrationLength)
            guard let self, !Task.isCancelled, self.state.celebrating else { return }
            let inside = IslandHover.decide(pointer: NSEvent.mouseLocation, layout: self.state.layout,
                                            expanded: true, ears: self.earsVisible).inside
            if inside {
                withAnimation(.easeInOut(duration: 0.25)) { self.state.celebrating = false }
            } else {
                self.setExpanded(false)
            }
        }
    }

    /// Opens the island, when its badge (or the bare notch) is clicked.
    private func open() {
        guard !state.expanded else { return }
        debugLog("clicked")
        setExpanded(true)
    }

    /// Closes the island right away, for when one of its buttons has opened a window.
    private func dismiss() {
        guard !pinnedOpen, state.expanded else { return }
        collapseTask?.cancel()
        collapseTask = nil
        setExpanded(false)
    }

    /// Whether the closed island is showing its badge right now: it only does while the
    /// timer is running or paused. The view draws from the same rule.
    private var earsVisible: Bool {
        IslandState.earsVisible(setting: state.showsEars, phase: model.engine.phase)
    }

    private func setExpanded(_ expanded: Bool) {
        guard state.expanded != expanded else { return }
        let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        state.reduceMotion = reduceMotion
        // Opening has a touch of spring; closing settles without overshoot, so the pill
        // doesn't wobble back into the notch.
        let animation: Animation = reduceMotion ? .easeInOut(duration: 0.2)
            : expanded ? .spring(duration: 0.42, bounce: 0.16) : .spring(duration: 0.32, bounce: 0)
        withAnimation(animation) {
            state.expanded = expanded
            // The highlight goes with the badge; it comes back if the pointer is still there.
            state.hovering = false
            if !expanded { state.celebrating = false }
        }
        if expanded {
            // The pointer is already over the pill, so the next click should land.
            panel?.ignoresMouseEvents = !IslandHover.decide(pointer: NSEvent.mouseLocation, layout: state.layout,
                                                            expanded: true, ears: earsVisible).acceptsMouse
        } else {
            panel?.ignoresMouseEvents = true
        }
        updatePolling()
        debugLog(expanded ? "expanded" : "collapsed")
    }

    /// Lights the closed island up while the pointer is on it, to say it can be clicked.
    private func setHovering(_ hovering: Bool) {
        guard state.hovering != hovering else { return }
        let reduceMotion = NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
        withAnimation(reduceMotion ? .easeOut(duration: 0.15) : .spring(duration: 0.25, bounce: 0.2)) {
            state.hovering = hovering
        }
        updatePolling()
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

    /// Polls only while the pointer is on the island: over the lit badge, or the open pill.
    private func updatePolling() {
        if state.expanded || state.hovering { startPolling() } else { stopPolling() }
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
