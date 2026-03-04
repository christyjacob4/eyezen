//
//  EyezenApp.swift
//  Eyezen
//
//  Created by Christy Jacob on 11/12/25.
//

import SwiftUI
import SwiftData
import Combine
import CoreText
import ServiceManagement

@main
struct EyezenApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    @StateObject private var appState = AppState.shared

    var body: some Scene {
        MenuBar(appState: appState, timerManager: appDelegate.timerManager)
            .modelContainer(appDelegate.modelContainer)

        Settings {
            SettingsView(timerManager: appDelegate.timerManager)
        }
        .modelContainer(appDelegate.modelContainer)
    }
}

private struct MenuBar: Scene {
    @ObservedObject var appState: AppState
    @ObservedObject var timerManager: TimerManager

    var body: some Scene {
        MenuBarExtra {
            MenuBarView(timerManager: timerManager)
        } label: {
            // Always show the eye logo
            HStack(spacing: 6) {
                Image(systemName: appState.menuBarIcon)
                    .symbolRenderingMode(.hierarchical)
                if appState.menuBarTitle != "Eyezen" {
                    Text(appState.menuBarTitle)
                        .monospacedDigit()
                }
            }
        }
        .menuBarExtraStyle(.window)
    }
}

class AppState: ObservableObject {
    static let shared = AppState()

    @Published var menuBarTitle: String = "Eyezen"
    @Published var menuBarIcon: String = "eyes"
    @Published var menuBarIconColor: Color = .primary

    private init() {}
}

/// Shared ModelContainer accessible by both the app and tests.
enum SharedModelContainer {
    static let shared: ModelContainer = {
        let isTest = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
        let config = ModelConfiguration(isStoredInMemoryOnly: isTest)
        do {
            return try ModelContainer(for: Session.self, Pause.self, DailySnapshot.self, configurations: config)
        } catch {
            fatalError("Failed to create ModelContainer: \(error)")
        }
    }()
}

class AppDelegate: NSObject, NSApplicationDelegate {
    let modelContainer = SharedModelContainer.shared
    var timerManager: TimerManager!
    var breakWindow: NSWindow?
    var onboardingWindow: NSWindow?
    var cancellables = Set<AnyCancellable>()
    var shortcutManager: KeyboardShortcutManager?
    private var menuBarUpdateTimer: Timer?

    @AppStorage(StorageKeys.hasCompletedOnboarding) var hasCompletedOnboarding: Bool = false

    override init() {
        super.init()
        let modelContext = modelContainer.mainContext
        timerManager = TimerManager(modelContext: modelContext)
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        // Register custom fonts
        registerCustomFonts()

        // Wire up Launch at Login
        syncLaunchAtLogin()

        // Setup keyboard shortcuts
        shortcutManager = KeyboardShortcutManager(timerManager: timerManager)

        // Observe timer state
        timerManager.$state
            .receive(on: RunLoop.main)
            .sink { [weak self] state in
                self?.handleStateChange(state)
                self?.updateMenuBar()
            }
            .store(in: &cancellables)

        // Update menu bar every second
        menuBarUpdateTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            self?.updateMenuBar()
        }

        // Initial menu bar update
        updateMenuBar()

        // Show onboarding if needed
        if !hasCompletedOnboarding {
            showOnboardingWindow()
        }
    }

    private func updateMenuBar() {
        let showTime = UserDefaults.standard.bool(forKey: StorageKeys.showTimeInMenuBar)
        DispatchQueue.main.async {
            AppState.shared.menuBarTitle = showTime ? self.timerManager.formattedTimeShort : "Eyezen"

            switch self.timerManager.state {
            case .working:
                AppState.shared.menuBarIcon = "eyes"
                AppState.shared.menuBarIconColor = Theme.Colors.primary
            case .paused:
                AppState.shared.menuBarIcon = "pause.circle.fill"
                AppState.shared.menuBarIconColor = .orange
            case .onBreak:
                AppState.shared.menuBarIcon = "eyes"
                AppState.shared.menuBarIconColor = Color(hex: 0x30D158)
            case .idle:
                AppState.shared.menuBarIcon = "eyes"
                AppState.shared.menuBarIconColor = .gray
            }
        }
    }

    func showOnboardingWindow() {
        guard onboardingWindow == nil else {
            onboardingWindow?.makeKeyAndOrderFront(nil)
            return
        }

        let onboardingView = OnboardingView(isPresented: Binding(
            get: { !self.hasCompletedOnboarding },
            set: { if !$0 { self.closeOnboardingWindow() } }
        ))

        let hostingController = NSHostingController(rootView: onboardingView)

        let window = NSWindow(contentViewController: hostingController)
        window.styleMask = [.titled, .closable, .fullSizeContentView]
        window.title = "Welcome to Eyezen"
        window.titlebarAppearsTransparent = true
        window.center()
        window.isReleasedWhenClosed = false

        window.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)

        self.onboardingWindow = window
    }

    func closeOnboardingWindow() {
        hasCompletedOnboarding = true
        onboardingWindow?.close()
        onboardingWindow = nil
    }

    func handleStateChange(_ state: TimerState) {
        if state == .onBreak {
            showBreakWindow()
        } else {
            closeBreakWindow()
        }
    }

    func showBreakWindow() {
        print("showBreakWindow called, current breakWindow: \(String(describing: breakWindow))")

        // Close existing window if any
        if breakWindow != nil {
            closeBreakWindow()
        }

        let breakView = BreakView(timerManager: timerManager)
        let hostingController = NSHostingController(rootView: breakView)

        let window = NSWindow(contentViewController: hostingController)
        window.styleMask = [.borderless]
        window.level = .screenSaver
        window.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
        window.isOpaque = true
        window.hasShadow = false
        window.backgroundColor = .black
        window.ignoresMouseEvents = false
        window.isReleasedWhenClosed = false
        window.acceptsMouseMovedEvents = true

        // Get screen frame
        let screen = NSScreen.main ?? NSScreen.screens.first
        if let screenFrame = screen?.frame {
            print("Setting window frame to: \(screenFrame)")
            window.setFrame(screenFrame, display: true)
        } else {
            print("ERROR: No screen found!")
            // Fallback to a reasonable size
            window.setFrame(NSRect(x: 0, y: 0, width: 1920, height: 1080), display: true)
        }

        // Hide menu bar and dock
        NSApp.presentationOptions = [.hideDock, .hideMenuBar]

        // Store reference BEFORE showing
        self.breakWindow = window

        // Show the window
        window.makeKeyAndOrderFront(nil)
        window.orderFrontRegardless()
        NSApp.activate(ignoringOtherApps: true)

        // Pause media if setting is enabled
        MediaController.shared.pauseMediaForBreak()

        print("Break window should now be visible: \(window.isVisible)")
    }

    private func syncLaunchAtLogin() {
        let shouldLaunch = UserDefaults.standard.bool(forKey: StorageKeys.launchAtLogin)
        if #available(macOS 13.0, *) {
            do {
                if shouldLaunch {
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
            } catch {
                print("Launch at login error: \(error)")
            }
        }

        // Observe changes
        NotificationCenter.default.addObserver(forName: UserDefaults.didChangeNotification, object: nil, queue: .main) { [weak self] _ in
            self?.updateLaunchAtLogin()
        }
    }

    private func updateLaunchAtLogin() {
        let shouldLaunch = UserDefaults.standard.bool(forKey: StorageKeys.launchAtLogin)
        if #available(macOS 13.0, *) {
            do {
                if shouldLaunch {
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
            } catch {
                print("Launch at login update error: \(error)")
            }
        }
    }

    private func registerCustomFonts() {
        let fontNames = ["Satoshi-Regular", "Satoshi-Medium", "Satoshi-Bold", "Satoshi-Black"]
        for name in fontNames {
            if let url = Bundle.main.url(forResource: name, withExtension: "otf") {
                CTFontManagerRegisterFontsForURL(url as CFURL, .process, nil)
            }
        }
    }

    func closeBreakWindow() {
        print("closeBreakWindow called")

        // Resume media if it was paused by us
        MediaController.shared.resumeMediaAfterBreak()

        // Restore menu bar and dock
        NSApp.presentationOptions = []

        if let window = breakWindow {
            window.orderOut(nil)
            window.close()
        }
        breakWindow = nil
    }
}
