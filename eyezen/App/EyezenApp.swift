import SwiftData
import SwiftUI

@main
struct EyezenApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    private let model = AppModel.shared

    init() {
        // Before the menu bar item is created, so it lands next to the system icons.
        StatusItemFit.apply()
        if !SharedModelContainer.isRunningTests { StatusItemPosition.apply() }
    }

    var body: some Scene {
        // The system's own menu bar window: it opens on the press, drops from the item, closes
        // on a click elsewhere and works over full screen apps, like the system's own menus.
        MenuBarExtra {
            MenuBarPanel()
                .environment(model)
        } label: {
            MenuBarLabel()
                .environment(model)
        }
        .menuBarExtraStyle(.window)

        Window("Eyezen", id: WindowID.dashboard) {
            DashboardView()
                .environment(model)
                .modelContainer(SharedModelContainer.shared)
        }
        // Room for the day's rings and the whole week on Today, with the next row just showing.
        .defaultSize(width: 1040, height: 680)
        .windowToolbarStyle(.unified)
        .defaultLaunchBehavior(.suppressed)
        .commands {
            // Settings live in the dashboard window, so ⌘, opens them there.
            CommandGroup(replacing: .appSettings) {
                Button("Settings…") { model.openSettings() }
                    .keyboardShortcut(",", modifiers: .command)
            }
        }

        Window("Welcome to Eyezen", id: WindowID.onboarding) {
            OnboardingView(path: OnboardingPath(step: Self.initialOnboardingStep))
                .environment(model)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .windowBackgroundDragBehavior(.enabled)
        .defaultLaunchBehavior(.suppressed)
        .restorationBehavior(.disabled)

        Window("Move to Applications", id: WindowID.moveToApplications) {
            MoveToApplicationsView()
                .environment(model)
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .windowBackgroundDragBehavior(.enabled)
        .defaultLaunchBehavior(.suppressed)
        .restorationBehavior(.disabled)
    }
}

extension EyezenApp {
    static var initialOnboardingStep: OnboardingStep {
        #if DEBUG
        return DemoMode.onboardingStep
        #else
        return .welcome
        #endif
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var windowObservers: [NSObjectProtocol] = []

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Unit tests are hosted by the app; keep monitors, hotkeys and windows out of them.
        guard !SharedModelContainer.isRunningTests else { return }
        AppModel.shared.launch()
        observeWindows()
    }

    /// Quitting takes the windows down too, which isn't the same as someone closing the welcome.
    func applicationShouldTerminate(_ sender: NSApplication) -> NSApplication.TerminateReply {
        if !SharedModelContainer.isRunningTests { AppModel.shared.isQuitting = true }
        return .terminateNow
    }

    func applicationWillTerminate(_ notification: Notification) {
        guard !SharedModelContainer.isRunningTests else { return }
        AppModel.shared.shutdown()
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { false }

    /// Eyezen is always running in the menu bar, so opening it again from Spotlight,
    /// Launchpad, the Dock or Finder means "show me the app": bring up the dashboard.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        guard !SharedModelContainer.isRunningTests else { return false }
        AppModel.shared.showDashboard()
        return false
    }

    /// Eyezen lives in the menu bar, but while the dashboard is open it appears in
    /// the Dock and app switcher like a normal app.
    private func observeWindows() {
        let center = NotificationCenter.default
        let update: @Sendable (Notification) -> Void = { _ in
            MainActor.assumeIsolated { AppDelegate.updateActivationPolicy() }
        }
        windowObservers = [
            center.addObserver(forName: NSWindow.didBecomeKeyNotification, object: nil, queue: .main, using: update),
            center.addObserver(forName: NSWindow.willCloseNotification, object: nil, queue: .main) { _ in
                // Re-check after the window has actually gone.
                DispatchQueue.main.async { MainActor.assumeIsolated { AppDelegate.updateActivationPolicy() } }
            },
        ]
    }

    private static func updateActivationPolicy() {
        let hasAppWindow = NSApp.windows.contains { window in
            window.isVisible && window.styleMask.contains(.titled) && !(window is NSPanel)
                && window.level == .normal
        }
        let desired: NSApplication.ActivationPolicy = hasAppWindow ? .regular : .accessory
        if NSApp.activationPolicy() != desired {
            NSApp.setActivationPolicy(desired)
            if desired == .regular { NSApp.activate() }
        }
    }
}
