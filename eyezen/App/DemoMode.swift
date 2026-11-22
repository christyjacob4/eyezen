#if DEBUG
import AppKit
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// Debug-only sample data and window presentation for screenshots and design work.
///
/// Launch with `-EyezenDemo panel|dashboard|activity|breaks|exercises|break|longbreak|settings|onboarding|move|install`.
/// `-EyezenOnboardingStep 0…6` opens onboarding at a step; `-EyezenDMGBackground path` feeds the install preview.
/// Uses an in-memory store, a throwaway defaults suite and fake Claude Code
/// transcripts, so real data is never touched.
enum DemoMode {
    static let target: String? = UserDefaults.standard.string(forKey: "EyezenDemo")
    static var isOn: Bool { target != nil }

    static let defaults: UserDefaults = {
        let name = "eyezen.demo"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        defaults.set(Preferences.currentOnboardingVersion, forKey: Preferences.Key.onboardingVersion.rawValue)
        defaults.set(false, forKey: Preferences.Key.globalShortcutsEnabled.rawValue)
        // Never trigger browser Automation prompts from demo runs.
        defaults.set(false, forKey: Preferences.Key.trackBrowserTabs.rawValue)
        return defaults
    }()

    static var onboardingStep: OnboardingStep {
        OnboardingStep(rawValue: UserDefaults.standard.integer(forKey: "EyezenOnboardingStep")) ?? .welcome
    }

    static let claudeRoot: URL = FileManager.default.temporaryDirectory.appending(path: "eyezen-demo-claude")

    private static var window: NSWindow?

    // MARK: Seeding

    static func seed(_ context: ModelContext) {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: .now)

        // A week of break history.
        let history: [(completed: Int, skipped: Int, natural: Int, focusHours: Double)] = [
            (9, 2, 2, 5.2), (11, 1, 1, 6.0), (7, 3, 1, 4.1), (12, 0, 2, 6.4), (10, 2, 0, 5.5), (4, 0, 1, 2.0),
        ]
        for (offset, day) in history.enumerated() {
            let date = calendar.date(byAdding: .day, value: -(history.count - offset), to: today)!
            context.insert(DailySnapshot(date: date, breaksCompleted: day.completed, breaksSkipped: day.skipped,
                                         totalBreakTime: Double(day.completed) * 40, totalFocusTime: day.focusHours * 3600,
                                         longestFocusStreak: 50 * 60, goalTarget: 12, naturalBreaks: day.natural))
        }
        context.insert(DailySnapshot(date: today, breaksCompleted: 7, breaksSkipped: 1, totalBreakTime: 520,
                                     totalFocusTime: 3 * 3600 + 12 * 60, longestFocusStreak: 46 * 60, goalTarget: 12,
                                     naturalBreaks: 2))

        // Recent breaks.
        let routines = [["far-focus"], ["blink-reset"], ["far-focus"], ["eye-movements"], ["far-focus", "blink-reset", "stand-stretch", "hydrate"]]
        for i in 0..<10 {
            let start = Date.now.addingTimeInterval(TimeInterval(-i * 21 * 60 - 300))
            let outcome = i == 3 ? "skipped" : (i == 6 ? "natural" : "completed")
            let ids = routines[i % routines.count]
            context.insert(Session(startTime: start, endTime: start + (ids.count > 1 ? 300 : 20), type: "break",
                                   outcome: outcome, breakKind: ids.count > 1 ? "long" : "short",
                                   exerciseIDs: ids.joined(separator: ","), mode: "eyeCare"))
        }

        // Today's activity, from 9:00 up to now (or a full sample day if it's early).
        let plan: [(String, String, String?, String?, String?, ActivityCategory, Double)] = [
            ("com.tinyspeck.slackmacgap", "Slack", "#design-crit", nil, nil, .communication, 14),
            ("com.apple.dt.Xcode", "Xcode", "FocusEngine.swift — eyezen", nil, nil, .coding, 48),
            ("com.mitchellh.ghostty", "Ghostty", "Menu bar redesign", nil, "Claude Code · eyezen", .coding, 26),
            ("com.google.Chrome", "Google Chrome", "Liquid Glass · Apple Developer", "developer.apple.com", nil, .coding, 18),
            ("com.google.Chrome", "Google Chrome", "christyjacob4/eyezen · Pull request #5", "github.com", nil, .coding, 22),
            ("us.zoom.xos", "zoom.us", "Weekly sync", nil, nil, .meetings, 30),
            ("com.apple.dt.Xcode", "Xcode", "BreakOverlayView.swift — eyezen", nil, nil, .coding, 41),
            ("com.google.Chrome", "Google Chrome", "Lo-fi beats to focus to", "youtube.com", nil, .entertainment, 12),
            ("com.figma.Desktop", "Figma", "Eyezen 2.0 — Menu bar", nil, nil, .design, 34),
            ("com.mitchellh.ghostty", "Ghostty", "Write tests for the break planner", nil, "Claude Code · eyezen", .coding, 31),
            ("notion.id", "Notion", "Launch checklist", nil, nil, .writing, 16),
            ("com.google.Chrome", "Google Chrome", "Talens-Estarelles 2023 · PubMed", "pubmed.ncbi.nlm.nih.gov", nil, .research, 9),
            ("com.apple.dt.Xcode", "Xcode", "ActivityTracker.swift — eyezen", nil, nil, .coding, 37),
        ]
        var cursor = calendar.date(bySettingHour: 9, minute: 2, second: 0, of: today)!
        let limit = max(Date.now, calendar.date(bySettingHour: 17, minute: 30, second: 0, of: today)!)
        var index = 0
        while cursor < limit, index < plan.count * 2 {
            let p = plan[index % plan.count]
            let end = min(limit, cursor.addingTimeInterval(p.6 * 60))
            context.insert(ActivitySegment(start: cursor, end: end, bundleID: p.0, appName: p.1, title: p.2,
                                           domain: p.3, context: p.4, category: p.5.rawValue))
            cursor = end.addingTimeInterval(TimeInterval([40, 90, 25, 300, 60][index % 5]))
            index += 1
        }
        try? context.save()
        writeClaudeTranscripts()
    }

    private static func writeClaudeTranscripts() {
        let fm = FileManager.default
        try? fm.removeItem(at: claudeRoot)
        let project = claudeRoot.appending(path: "-Users-demo-code-eyezen")
        let other = claudeRoot.appending(path: "-Users-demo-code-website")
        try? fm.createDirectory(at: project, withIntermediateDirectories: true)
        try? fm.createDirectory(at: other, withIntermediateDirectories: true)

        func write(_ dir: URL, id: String, title: String, cwd: String, branch: String, startHour: Int, minutes: Int, prompts: [String]) {
            let start = Calendar.current.date(bySettingHour: startHour, minute: 10, second: 0, of: .now)!
            let style = Date.ISO8601FormatStyle(includingFractionalSeconds: true)
            var lines: [String] = []
            for i in 0..<(minutes / 2) {
                let t = start.addingTimeInterval(TimeInterval(i * 120)).formatted(style)
                let isPrompt = i % 6 == 0
                let content = isPrompt ? prompts[(i / 6) % prompts.count] : "ok"
                let type = isPrompt ? "user" : "assistant"
                lines.append(#"{"type":"\#(type)","timestamp":"\#(t)","cwd":"\#(cwd)","gitBranch":"\#(branch)","sessionId":"\#(id)","message":{"role":"\#(type)","content":"\#(content)"}}"#)
            }
            lines.append(#"{"type":"ai-title","aiTitle":"\#(title)","sessionId":"\#(id)"}"#)
            try? Data(lines.joined(separator: "\n").utf8).write(to: dir.appending(path: "\(id).jsonl"))
        }
        write(project, id: "s1", title: "Redesign the menu bar popover with Liquid Glass", cwd: "/Users/demo/code/eyezen",
              branch: "feat/eyezen-2", startHour: 10, minutes: 52, prompts: ["Redesign the popover", "Tighten spacing"])
        write(project, id: "s2", title: "Write tests for the break planner", cwd: "/Users/demo/code/eyezen",
              branch: "feat/eyezen-2", startHour: 13, minutes: 38, prompts: ["Add planner tests", "Cover long breaks"])
        write(other, id: "s3", title: "Landing page hero and pricing copy", cwd: "/Users/demo/code/website",
              branch: "main", startHour: 15, minutes: 24, prompts: ["Rewrite the hero", "Remove fake testimonials"])
    }

    // MARK: Presentation

    static func present(_ model: AppModel) {
        guard let target else { return }
        if let appearance = UserDefaults.standard.string(forKey: "EyezenAppearance") {
            NSApp.appearance = NSAppearance(named: appearance == "dark" ? .darkAqua : .aqua)
        }
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(600))
            switch target {
            case "panel": showPanel(model)
            case "dashboard", "today": model.openDashboard()
            case "activity", "breaks", "exercises": model.openDashboard()
            case "break": model.practice(ExerciseLibrary.eyeMovements)
            case "longbreak": model.engine.startBreak(kind: .long, duration: 300)
            case "settings": model.openSettings()
            case "onboarding": model.openOnboarding()
            case "move": model.openWindowAction?(id: WindowID.moveToApplications); NSApp.activate()
            case "install": showInstallPreview()
            default: break
            }
            let height = UserDefaults.standard.double(forKey: "EyezenWindowHeight")
            if height > 0 {
                try? await Task.sleep(for: .milliseconds(400))
                for window in NSApp.windows where window.isVisible && window.styleMask.contains(.titled) && window.frame.width > 500 {
                    var frame = window.frame
                    frame.origin.y -= height - frame.height
                    frame.size.height = height
                    window.setFrame(frame, display: true)
                }
            }
            if let directory = UserDefaults.standard.string(forKey: "EyezenSnapshot") {
                try? await Task.sleep(for: .seconds(UserDefaults.standard.double(forKey: "EyezenSnapshotDelay").nonZero ?? 2.5))
                snapshotWindows(to: URL(fileURLWithPath: directory), prefix: target)
                NSApp.terminate(nil)
            }
        }
    }

    /// Renders the app's own visible windows to PNG (no Screen Recording permission needed).
    /// Note: backdrop blur and Liquid Glass don't render through this path.
    private static func snapshotWindows(to directory: URL, prefix: String) {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        let windows = NSApp.windows.filter { $0.isVisible && $0.frame.width > 100 && $0.frame.height > 100 }
        for (index, window) in windows.enumerated() {
            let name = "\(prefix)-\(index)-\(Int(window.frame.width))x\(Int(window.frame.height)).png"
            let rep: NSBitmapImageRep
            if let image = windowImage(window.windowNumber) {
                rep = NSBitmapImageRep(cgImage: image)
            } else {
                guard let view = window.contentView?.superview ?? window.contentView,
                      let cached = view.bitmapImageRepForCachingDisplay(in: view.bounds) else { continue }
                view.cacheDisplay(in: view.bounds, to: cached)
                rep = cached
            }
            try? rep.representation(using: .png, properties: [:])?.write(to: directory.appending(path: name))
        }
    }

    static var initialDashboardPage: DashboardView.Page {
        switch target {
        case "activity": .activity
        case "breaks": .breaks
        case "exercises": .exercises
        default: .today
        }
    }

    /// A stand-in for the Finder window of the mounted DMG: the real background
    /// image with the icons where `Config/dmg/settings.py` places them.
    private static func showInstallPreview() {
        let backgroundPath = UserDefaults.standard.string(forKey: "EyezenDMGBackground") ?? ""
        let hosting = NSHostingView(rootView: InstallPreview(background: NSImage(contentsOfFile: backgroundPath)))
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 660, height: 400),
                              styleMask: [.titled, .closable, .miniaturizable], backing: .buffered, defer: false)
        window.title = "Eyezen"
        window.representedURL = URL(fileURLWithPath: "/Volumes")
        window.standardWindowButton(.documentIconButton)?.image = NSWorkspace.shared.icon(for: .diskImage)
        window.contentView = hosting
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
        self.window = window
    }

    /// Hosts the menu bar popover in a regular window so it can be captured.
    private static func showPanel(_ model: AppModel) {
        let hosting = NSHostingView(rootView: MenuBarPanel().environment(model).background(.regularMaterial))
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 340, height: 640),
                              styleMask: [.titled, .fullSizeContentView], backing: .buffered, defer: false)
        window.titlebarAppearsTransparent = true
        window.titleVisibility = .hidden
        window.title = "Eyezen Panel Preview"
        window.contentView = hosting
        window.setContentSize(hosting.fittingSize)
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
        self.window = window
    }
}

private struct InstallPreview: View {
    let background: NSImage?

    var body: some View {
        ZStack(alignment: .topLeading) {
            if let background {
                Image(nsImage: background).resizable().frame(width: 660, height: 400)
            } else {
                Color.gray
            }
            icon(NSApp.applicationIconImage, "Eyezen", x: 170, y: 200)
            icon(NSWorkspace.shared.icon(forFile: "/Applications"), "Applications", x: 490, y: 200)
        }
        .frame(width: 660, height: 400)
    }

    /// Finder centres a 128 pt icon on (x, y) and draws its label just below.
    private func icon(_ image: NSImage, _ label: String, x: CGFloat, y: CGFloat) -> some View {
        VStack(spacing: 6) {
            Image(nsImage: image).resizable().interpolation(.high).frame(width: 128, height: 128)
            Text(label).font(.system(size: 13)).foregroundStyle(.primary)
        }
        .frame(width: 180)
        .position(x: x, y: y + 12)
    }
}

/// `CGWindowListCreateImage` is obsoleted in the macOS 15+ SDK but still present at
/// runtime; an app may capture its own windows without Screen Recording permission.
private func windowImage(_ windowNumber: Int) -> CGImage? {
    typealias Create = @convention(c) (CGRect, UInt32, UInt32, UInt32) -> Unmanaged<CGImage>?
    guard let symbol = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CGWindowListCreateImage") else { return nil }
    let create = unsafeBitCast(symbol, to: Create.self)
    // listOptions: optionIncludingWindow (1 << 3); imageOptions: boundsIgnoreFraming (1 << 0) | bestResolution (1 << 3)
    return create(.null, 1 << 3, UInt32(windowNumber), (1 << 0) | (1 << 3))?.takeRetainedValue()
}

private extension Double {
    var nonZero: Double? { self == 0 ? nil : self }
}
#endif
