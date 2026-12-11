#if DEBUG
import AppKit
import SwiftData
import SwiftUI
import UniformTypeIdentifiers

/// Debug-only sample data and window presentation for screenshots and design work.
///
/// Launch with `-EyezenDemo panel|dashboard|activity|breaks|exercises|break|longbreak|settings|onboarding|move|install`.
/// `awards` opens the Awards page, `award` shows the new-award card, `awardshare` renders an award's pictures to `-EyezenSnapshot dir`.
/// `medalrender` draws every medal (light and dark), the showcase lineup and an award's detail to PNGs there.
/// `-EyezenSettingsPane general|timer|breaks|smartPause|activity|pro|about` picks the pane for `settings`.
/// `-EyezenProAccess free|trial|licensed` shows Eyezen Pro locked, mid-trial (the default) or unlocked.
/// `-EyezenOnboardingStep 0…6` opens onboarding at a step; `-EyezenDMGBackground path` feeds the install preview.
/// `panel` runs the timer a few minutes in and opens the panel from the menu bar item, kept open.
/// `menubarrender` draws the menu bar item in each state to PNGs in `-EyezenSnapshot dir`, without the screen.
/// `panelprobe` clicks the open panel's Pause button from inside the app and prints whether it took.
/// `siteicons` shows the Sites list's rows with each sample site's icon, light and dark.
/// `tabprobe` asks each running browser whether its front window is private, and prints only that.
/// Uses an in-memory store, a throwaway defaults suite and fake Claude Code
/// transcripts, so real data is never touched.
enum DemoMode {
    static let target: String? = UserDefaults.standard.string(forKey: "EyezenDemo")
    /// `-EyezenDemoStore path`: show a COPY of a real store (never the live one) instead of
    /// sample data, to look into a bug someone sees in their own data.
    static let storePath: String? = UserDefaults.standard.string(forKey: "EyezenDemoStore")
    static var isOn: Bool { target != nil }

    static let defaults: UserDefaults = {
        let name = "eyezen.demo"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        defaults.set(Preferences.currentOnboardingVersion, forKey: Preferences.Key.onboardingVersion.rawValue)
        defaults.set(false, forKey: Preferences.Key.globalShortcutsEnabled.rawValue)
        // Never trigger browser Automation prompts from demo runs.
        defaults.set(false, forKey: Preferences.Key.trackBrowserTabs.rawValue)
        // Keep screenshots predictable: the real mic, camera or idle state shouldn't pause the demo.
        defaults.set(false, forKey: Preferences.Key.pauseForCalls.rawValue)
        defaults.set(false, forKey: Preferences.Key.pauseWhenIdle.rawValue)
        defaults.set(false, forKey: Preferences.Key.pauseForGames.rawValue)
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

        // Seven months of history, so the heatmap has something to show. A fixed seed
        // keeps screenshots identical between runs.
        var seed: UInt64 = 0x5EED_E7E2
        func random() -> Double {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return Double(seed >> 33) / Double(1 << 31)
        }
        var history: [(date: Date, hours: Double)] = []
        for offset in 1...210 {
            let date = calendar.date(byAdding: .day, value: -offset, to: today)!
            let weekday = calendar.component(.weekday, from: date)
            let weekend = weekday == 1 || weekday == 7
            let away = (60...68).contains(offset) // a week off
            var hours = away ? 0 : (weekend ? (random() < 0.55 ? 0 : random() * 2.2) : 1.5 + random() * 5.4)
            // The last ten weeks, a week off aside, close every ring nearly every day, so the
            // awards have streaks, perfect weeks and a month to show. Two days fall short.
            let recent = offset <= 70 && !away
            let shortDay = offset == 23 || offset == 41
            if recent {
                hours = shortDay ? 2.5 : (weekend ? 4.1 + random() * 1.2 : 4.3 + random() * 2.4)
                if offset.isMultiple(of: 17) { hours = 8.4 }
            }
            guard hours > 0 else { continue }
            if offset <= 150 { history.append((date, hours)) }
            var completed = Int(hours * 2.1 + random() * 3)
            if recent { completed = offset.isMultiple(of: 11) ? 25 : max(completed, 13) }
            let skipped = recent ? (random() < 0.15 ? 1 : 0) : Int(random() * 3)
            // Guided eye exercises over the last four months: enough most recent days to close the Eyes ring.
            if offset <= 120 {
                let eyes = recent ? (shortDay ? 3 : (offset.isMultiple(of: 19) ? 13 : 6 + Int(random() * 3))) : 2 + Int(random() * 7)
                for index in 0..<eyes {
                    let time = calendar.date(bySettingHour: 8 + index % 12, minute: 12 + index / 12, second: 0, of: date)!
                    let ids = ["far-focus", "blink-reset", "far-focus", "far-focus,hydrate"][index % 4]
                    context.insert(Session(startTime: time, endTime: time + 20, type: "break", outcome: "completed",
                                           breakKind: "short", exerciseIDs: ids, mode: "eyeCare"))
                }
            }
            context.insert(DailySnapshot(date: date, breaksCompleted: completed, breaksSkipped: skipped,
                                         totalBreakTime: Double(completed) * 40, totalFocusTime: hours * 3600,
                                         longestFocusStreak: min(hours, 1.6) * 3600, goalTarget: 12,
                                         naturalBreaks: Int(random() * 3)))
        }

        // Today's breaks, spread through the working day.
        let routines = [["far-focus"], [], [], [], ["stand-stretch", "hydrate"]]
        var breakTime = calendar.date(bySettingHour: 9, minute: 24, second: 0, of: today)!
        let breaksEnd = calendar.date(bySettingHour: 17, minute: 20, second: 0, of: today)!
        var breakIndex = 0
        while breakTime < breaksEnd {
            let ids = routines[breakIndex % routines.count]
            let outcome = breakIndex == 5 ? "skipped" : (breakIndex == 9 || breakIndex == 15 ? "natural" : "completed")
            context.insert(Session(startTime: breakTime, endTime: breakTime + (ids.count > 1 ? 300 : 20), type: "break",
                                   outcome: outcome, breakKind: ids.count > 1 ? "long" : "short",
                                   exerciseIDs: ids.joined(separator: ","), mode: "eyeCare"))
            breakTime = breakTime.addingTimeInterval(TimeInterval([21, 23, 20, 26, 22][breakIndex % 5] * 60))
            breakIndex += 1
        }
        let skippedToday = 1, naturalToday = 2
        context.insert(DailySnapshot(date: today, breaksCompleted: breakIndex - skippedToday - naturalToday,
                                     breaksSkipped: skippedToday, totalBreakTime: Double(breakIndex) * 35,
                                     totalFocusTime: 5 * 3600 + 12 * 60, longestFocusStreak: 102 * 60, goalTarget: 12,
                                     naturalBreaks: naturalToday))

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
            ("com.figma.Desktop", "Figma", "Eyezen 1.0 — Menu bar", nil, nil, .design, 34),
            ("com.mitchellh.ghostty", "Ghostty", "Write tests for the break planner", nil, "Claude Code · eyezen", .coding, 31),
            ("notion.id", "Notion", "Launch checklist", nil, nil, .writing, 16),
            ("com.google.Chrome", "Google Chrome", "Talens-Estarelles 2023 · PubMed", "pubmed.ncbi.nlm.nih.gov", nil, .research, 9),
            ("com.apple.dt.Xcode", "Xcode", "ActivityTracker.swift — eyezen", nil, nil, .coding, 37),
        ]
        // A busy day has plenty of noise: a glance at Slack in the middle of a task, and bursts
        // of quick switches between tasks. The Activity page folds those into what matters.
        let glances: [(String, String, String?, String?, String?, ActivityCategory)] = [
            ("com.tinyspeck.slackmacgap", "Slack", "#eyezen-launch", nil, nil, .communication),
            ("ai.perplexity.comet", "Comet", "Inbox (3)", "mail.google.com", nil, .communication),
            ("com.openai.chat", "ChatGPT", "SwiftUI Layout protocol", nil, nil, .ai),
            ("com.apple.finder", "Finder", "Downloads", nil, nil, .utilities),
            ("com.tinyspeck.slackmacgap", "Slack", "Direct message", nil, nil, .communication),
        ]
        var cursor = calendar.date(bySettingHour: 9, minute: 2, second: 0, of: today)!
        let limit = max(Date.now, calendar.date(bySettingHour: 17, minute: 30, second: 0, of: today)!)
        func record(_ p: (String, String, String?, String?, String?, ActivityCategory), seconds: TimeInterval) {
            guard cursor < limit else { return }
            let end = min(limit, cursor.addingTimeInterval(seconds))
            context.insert(ActivitySegment(start: cursor, end: end, bundleID: p.0, appName: p.1, title: p.2,
                                           domain: p.3, context: p.4, category: p.5.rawValue))
            cursor = end.addingTimeInterval(2)
        }
        var index = 0
        while cursor < limit, index < plan.count * 2 {
            let p = plan[index % plan.count]
            let task = (p.0, p.1, p.2, p.3, p.4, p.5)
            let total = p.6 * 60
            if total >= 20 * 60 {
                // Two quick glances elsewhere in the middle of the task.
                record(task, seconds: total * 0.4)
                record(glances[index % glances.count], seconds: TimeInterval(12 + index % 4 * 7))
                record(task, seconds: total * 0.35)
                record(glances[(index + 2) % glances.count], seconds: TimeInterval(9 + index % 3 * 11))
                record(task, seconds: total * 0.25)
            } else {
                record(task, seconds: total)
            }
            // Between tasks, now and then a burst of quick switches.
            if index % 3 != 2 {
                for k in 0..<(3 + index % 3) {
                    record(glances[(index + k) % glances.count], seconds: TimeInterval(8 + (index * 7 + k * 13) % 40))
                }
            }
            cursor = cursor.addingTimeInterval(TimeInterval([40, 90, 25, 300, 60][index % 5]))
            index += 1
        }
        seedHistory(context, days: history)
        try? context.save()
        writeClaudeTranscripts()
    }

    /// Past days' activity, for the day prints and the Year page: each weekday has its own
    /// shape, from deep-work Tuesdays to Friday nights that run past midnight.
    private static func seedHistory(_ context: ModelContext, days: [(date: Date, hours: Double)]) {
        typealias App = (bundleID: String, name: String, domain: String?)
        let apps: [ActivityCategory: [App]] = [
            .coding: [("com.apple.dt.Xcode", "Xcode", nil), ("com.mitchellh.ghostty", "Ghostty", nil), ("dev.zed.Zed", "Zed", nil)],
            .ai: [("com.anthropic.claudefordesktop", "Claude", nil), ("com.openai.chat", "ChatGPT", nil)],
            .communication: [("com.tinyspeck.slackmacgap", "Slack", nil), ("com.apple.mail", "Mail", nil)],
            .meetings: [("us.zoom.xos", "zoom.us", nil), ("com.apple.FaceTime", "FaceTime", nil)],
            .design: [("com.figma.Desktop", "Figma", nil), ("com.bohemiancoding.sketch3", "Sketch", nil)],
            .writing: [("notion.id", "Notion", nil), ("com.apple.iWork.Pages", "Pages", nil)],
            .planning: [("com.linear", "Linear", nil)],
            .research: [("com.google.Chrome", "Google Chrome", "developer.apple.com")],
            .entertainment: [("com.apple.Music", "Music", nil), ("com.google.Chrome", "Google Chrome", "youtube.com")],
        ]
        // The start hour, shortest and longest stretch in minutes, and the mix of work, by weekday (1 is Sunday).
        let shapes: [Int: (start: Double, block: ClosedRange<Double>, mix: [(ActivityCategory, Double)])] = [
            1: (9.5, 20...80, [(.writing, 55), (.research, 25), (.ai, 20)]),
            2: (8.5, 4...24, [(.communication, 30), (.research, 20), (.coding, 20), (.meetings, 12), (.planning, 10), (.entertainment, 8)]),
            3: (8.5, 30...110, [(.coding, 58), (.ai, 16), (.research, 12), (.communication, 9), (.entertainment, 5)]),
            4: (9, 6...35, [(.meetings, 36), (.communication, 30), (.planning, 16), (.writing, 10), (.research, 8)]),
            5: (10, 15...60, [(.design, 52), (.research, 18), (.ai, 12), (.communication, 10), (.entertainment, 8)]),
            6: (15, 10...80, [(.coding, 42), (.entertainment, 24), (.ai, 20), (.communication, 14)]),
            7: (10, 20...70, [(.writing, 50), (.entertainment, 30), (.research, 20)]),
        ]
        var seed: UInt64 = 0xDA7_9417
        func random() -> Double {
            seed = seed &* 6364136223846793005 &+ 1442695040888963407
            return Double(seed >> 33) / Double(1 << 31)
        }
        let calendar = Calendar.current
        for (date, hours) in days {
            let shape = shapes[calendar.component(.weekday, from: date)] ?? shapes[3]!
            var cursor = date.addingTimeInterval((shape.start + (random() - 0.5) * 1.2) * 3600)
            var left = hours * 3600
            var tookLunch = false
            var last: ActivityCategory?
            while left > 60 {
                let hour = calendar.component(.hour, from: cursor)
                if !tookLunch, hour >= 12, hour < 14, shape.start < 12 {
                    tookLunch = true
                    cursor += (40 + random() * 30) * 60
                    continue
                }
                var category = last ?? .coding
                if last == nil || random() > 0.3 {
                    var roll = random() * shape.mix.reduce(0) { $0 + $1.1 }
                    category = shape.mix.first { roll -= $0.1; return roll <= 0 }?.0 ?? shape.mix[0].0
                }
                let options = apps[category] ?? apps[.coding]!
                let app = random() < 0.65 || options.count == 1 ? options[0] : options[1 + Int(random() * Double(options.count - 1))]
                let length = min(left, (shape.block.lowerBound + random() * (shape.block.upperBound - shape.block.lowerBound)) * 60)
                context.insert(ActivitySegment(start: cursor, end: cursor + length, bundleID: app.bundleID, appName: app.name,
                                               domain: app.domain, category: category.rawValue))
                cursor += length + (random() < 0.3 ? (3 + random() * 14) * 60 : 2)
                left -= length
                last = category
            }
        }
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
            case "panel":
                fastForward(model, by: 460)
                model.statusBar.pinOpen()
            case "dashboard", "today", "share": model.openDashboard(.today)
            case "sharecard": renderShareCards(model)
            case "activity", "breaks", "exercises", "awards", "year": model.openDashboard(initialDashboardPage)
            case "award":
                // The new-award card, as when one is earned.
                model.rings.pending = [AwardCatalog.focusHours]
                model.openDashboard()
            case "awardshare": renderAwardShares(model)
            case "medalrender": renderMedals(model)
            case "break": model.practice(ExerciseLibrary.eyeMovements)
            case "longbreak": model.engine.startBreak(kind: .long, duration: 300)
            case "settings": model.openSettings(initialSettingsPane)
            case "onboarding": model.openOnboarding()
            case "move": model.openWindowAction?(id: WindowID.moveToApplications); NSApp.activate()
            case "install": showInstallPreview()
            case "island":
                fastForward(model, by: 460)
                model.statusBar.pinOpen()
            case "menubarrender": renderStatus(model)
            case "panelprobe": await probePanel(model)
            case "siteicons": showSiteIcons(model)
            case "tabprobe": probeTabs()
            case "breakrender": renderBreak(model)
            default: break
            }
            // `-EyezenWindowHeight 1400` and `-EyezenWindowWidth 900` resize the main window for snapshots.
            let height = UserDefaults.standard.double(forKey: "EyezenWindowHeight")
            let width = UserDefaults.standard.double(forKey: "EyezenWindowWidth")
            if height > 0 || width > 0 {
                try? await Task.sleep(for: .milliseconds(400))
                for window in NSApp.windows where window.isVisible && window.styleMask.contains(.titled) && window.frame.width > 500 {
                    var frame = window.frame
                    if height > 0 {
                        frame.origin.y -= height - frame.height
                        frame.size.height = height
                    }
                    if width > 0 { frame.size.width = width }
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

    /// Moves the timer's clock forward, so the countdown and ring show a session in progress.
    private static func fastForward(_ model: AppModel, by seconds: TimeInterval) {
        let start = Date()
        model.engine.now = { start.addingTimeInterval(seconds + Date().timeIntervalSince(start)) }
        model.engine.tick()
    }

    /// Opens the panel and clicks its Pause button from inside the app (the pointer isn't
    /// touched), through the app's own event routing, then says whether the button acted. Also
    /// reports which window the window server would hand that click to, and the menu bar
    /// item's size. Prints to stderr.
    private static func probePanel(_ model: AppModel) async {
        func log(_ line: String) { FileHandle.standardError.write(Data("[probe] \(line)\n".utf8)) }
        fastForward(model, by: 460)
        // Paused, the item opens the panel and closes it again.
        try? await Task.sleep(for: .milliseconds(800))
        model.togglePause()
        for expected in ["open", "closed"] {
            model.statusBar.debugItem?.button?.performClick(nil)
            try? await Task.sleep(for: .milliseconds(700))
            let state = model.statusBar.panelState.presentation
            log("paused, item clicked: panel \(state) (want \(expected)), window visible=\(model.statusBar.debugPanel?.isVisible ?? false)")
        }
        model.togglePause()
        model.statusBar.pinOpen()
        try? await Task.sleep(for: .milliseconds(1200))
        if let item = model.statusBar.debugItem, let button = item.button {
            log("item length=\(item.length) button=\(button.frame) window=\(button.window?.frame ?? .zero)")
            for sub in button.subviews { log("  subview \(type(of: sub)) frame=\(sub.frame) fitting=\(sub.fittingSize)") }
        }
        guard let panel = model.statusBar.debugPanel, let content = panel.contentView else { log("no panel"); return }
        log("panel frame=\(panel.frame) key=\(panel.isKeyWindow) visible=\(panel.isVisible) ignoresMouse=\(panel.ignoresMouseEvents) level=\(panel.level.rawValue)")
        // The Pause button: 16 in from the panel's left, past the card's padding, half a button over;
        // down past the header, the card's padding, the ring and the gaps. Window coordinates have
        // their origin at the bottom left; the panel sits 30 in and 4 down.
        let fromTop: CGFloat = 4 + 16 + 30 + 14 + 14 + 72 + 14 + 14
        let point = NSPoint(x: 30 + 16 + 14 + 45, y: panel.frame.height - fromTop)
        let screen = panel.convertPoint(toScreen: point)
        let top = NSWindow.windowNumber(at: screen, belowWindowWithWindowNumber: 0)
        log("point=\(point) screen=\(screen) topWindow=\(top) panel=\(panel.windowNumber)")
        let hit = content.hitTest(content.convert(point, from: nil))
        log("hitTest -> \(hit.map { String(describing: type(of: $0)) } ?? "nil")")
        let before = model.engine.pauseReasons.contains(.manual)
        for type in [NSEvent.EventType.leftMouseDown, .leftMouseUp] {
            if let event = NSEvent.mouseEvent(with: type, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
                                              windowNumber: panel.windowNumber, context: nil, eventNumber: 0, clickCount: 1, pressure: 1) {
                NSApp.postEvent(event, atStart: false)
            }
            try? await Task.sleep(for: .milliseconds(120))
        }
        try? await Task.sleep(for: .milliseconds(400))
        let after = model.engine.pauseReasons.contains(.manual)
        log(after != before ? "Pause took the click" : "Pause did NOT take the click")
        NSApp.terminate(nil)
    }

    /// Asks each running browser that Eyezen may script what its front window is, printing only
    /// whether it's private and whether a page came back, never the page. Uses the real reader.
    private static func probeTabs() {
        let reader = BrowserTabReader()
        Task { @MainActor in
            for app in NSWorkspace.shared.runningApplications {
                guard let id = app.bundleIdentifier, AppCatalog.browserFamily(id) != nil else { continue }
                let title = WindowTitleReader.focusedWindowTitle(pid: app.processIdentifier)
                let tab = await reader.activeTab(bundleID: id, pid: app.processIdentifier, windowTitle: title, force: true)
                let line = "[tabprobe] \(id): " + (tab.map { "private=\($0.isPrivate) page=\($0.url?.isEmpty == false)" } ?? "no answer")
                    + " privateTitle=\(BrowserTabReader.isPrivateWindowTitle(title))"
                    + " permission=\(BrowserTabReader.permission(for: id, ask: false))\n"
                FileHandle.standardError.write(Data(line.utf8))
            }
            NSApp.terminate(nil)
        }
    }

    /// The Sites list's rows with each sample site's icon, light and dark, in a window.
    private static func showSiteIcons(_ model: AppModel) {
        let sites: [(String, ActivityCategory, String)] = [
            ("github.com", .coding, "eyezen · Pull requests"), ("developer.apple.com", .research, "SwiftUI · Documentation"),
            ("youtube.com", .entertainment, "WWDC25 · Meet Liquid Glass"), ("mail.google.com", .communication, "Inbox"),
            ("pubmed.ncbi.nlm.nih.gov", .research, "Computer vision syndrome"), ("localhost", .coding, "Eyezen site preview"),
        ]
        let rows = { (scheme: ColorScheme) in
            VStack(alignment: .leading, spacing: 12) {
                ForEach(sites.indices, id: \.self) { index in
                    let site = sites[index]
                    UsageRow(title: site.0, subtitle: site.2, duration: Double(1800 - index * 240), fraction: 1 - Double(index) * 0.15,
                             tint: site.1.color) {
                        SiteIcon(domain: site.0, category: site.1)
                    }
                }
            }
            .padding(16)
            .frame(width: 420)
            .background(scheme == .dark ? Color(hex: 0x1E1E1E) : Color(hex: 0xF5F5F5))
            .environment(\.colorScheme, scheme)
        }
        let hosting = NSHostingView(rootView: HStack(spacing: 0) { rows(.light); rows(.dark) }.environment(model))
        let window = NSWindow(contentRect: NSRect(x: 0, y: 0, width: 840, height: 400), styleMask: [.titled], backing: .buffered, defer: false)
        window.title = "Site icons"
        window.contentView = hosting
        window.setContentSize(hosting.fittingSize)
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApp.activate()
        self.window = window
    }

    /// Draws the menu bar item in each state, on light and dark menu bars, through
    /// `ImageRenderer`, so it can be checked without a screen (or with the screen locked).
    /// Draws a long break's screen offscreen: on a laptop, on a short screen and, calmer, on a
    /// second display.
    private static func renderBreak(_ model: AppModel) {
        guard let directory = UserDefaults.standard.string(forKey: "EyezenSnapshot") else { return }
        let url = URL(fileURLWithPath: directory)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        model.prefs.breakBackdrop = .midnight
        model.suppressesBreakOverlay = true
        model.engine.startBreak(kind: .long, duration: 300)
        func write(_ name: String, primary: Bool, size: CGSize) {
            let view = BreakOverlayView(isPrimary: primary)
                .environment(model)
                .frame(width: size.width, height: size.height)
            let renderer = ImageRenderer(content: view)
            renderer.scale = 1
            guard let image = renderer.cgImage,
                  let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else { return }
            try? data.write(to: url.appending(path: "\(name).png"))
        }
        write("break-laptop", primary: true, size: CGSize(width: 1728, height: 1117))
        write("break-short", primary: true, size: CGSize(width: 1280, height: 720))
        write("break-second-display", primary: false, size: CGSize(width: 1720, height: 720))
    }

    private static func renderStatus(_ model: AppModel) {
        guard let directory = UserDefaults.standard.string(forKey: "EyezenSnapshot") else { return }
        let url = URL(fileURLWithPath: directory)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        func write(_ name: String, _ view: some View, scale: CGFloat = 2) {
            let renderer = ImageRenderer(content: view)
            renderer.scale = scale
            guard let image = renderer.cgImage,
                  let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else { return }
            try? data.write(to: url.appending(path: "\(name).png"))
        }

        // The item in each state, on a light and a dark menu bar.
        let items: [(EyePose, String?)] = [
            (.make(phase: .focus, paused: false, remaining: 740, duration: 1200), "12:20"),
            (.make(phase: .focus, paused: false, remaining: 42, duration: 1200), "00:42"),
            (.make(phase: .focus, paused: true, remaining: 740, duration: 1200), "12:20"),
            (.make(phase: .rest(.short), paused: false, remaining: 14, duration: 20), "00:14"),
            (.make(phase: .focus, paused: false, remaining: 600, duration: 1200, ringsClosed: true), "10:00"),
            (.make(phase: .idle, paused: false, remaining: 0, duration: 0), nil),
            (.make(phase: .focus, paused: false, remaining: 740, duration: 1200), nil),
        ]
        let strip = VStack(spacing: 0) {
            ForEach([ColorScheme.light, .dark], id: \.self) { scheme in
                HStack(spacing: 22) {
                    ForEach(items.indices, id: \.self) { index in
                        StatusItemLabel(pose: items[index].0, time: items[index].1)
                    }
                }
                .padding(.horizontal, 16)
                .frame(height: 30)
                .background(scheme == .dark ? Color(hex: 0x23252B) : Color(hex: 0xE9EBEF))
                .environment(\.colorScheme, scheme)
            }
        }
        write("menubar-items", strip, scale: 4)
    }

    /// Renders the share card in every layout and theme through the real renderer.
    private static func renderShareCards(_ model: AppModel) {
        guard let directory = UserDefaults.standard.string(forKey: "EyezenSnapshot") else { return }
        let url = URL(fileURLWithPath: directory)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        let report = DayReport.make(model: model, day: .now)
        for layout in FocusCardLayout.allCases {
            for scheme in [ColorScheme.dark, .light] {
                guard let image = FocusCardRenderer.image(report, layout: layout, scheme: scheme),
                      let data = FocusCardRenderer.png(image) else { continue }
                try? data.write(to: url.appending(path: "card-\(layout.rawValue)-\(scheme == .dark ? "dark" : "light").png"))
            }
        }
        // The last week's day prints: the last two in every layout and theme, the rest wide and dark.
        Task {
            await model.collectDayPrints()
            let calendar = Calendar.current
            for offset in 1...7 {
                guard let day = calendar.date(byAdding: .day, value: -offset, to: .now) else { continue }
                let dayPrint = model.dayPrint(for: day)
                guard dayPrint.isCollected else { continue }
                let weekday = day.formatted(.dateTime.weekday(.abbreviated)).lowercased()
                for layout in FocusCardLayout.allCases {
                    for scheme in [ColorScheme.dark, .light] where offset <= 2 || (layout == .landscape && scheme == .dark) {
                        guard let image = DayPrintCardRenderer.image(dayPrint, layout: layout, scheme: scheme,
                                                                     collectionNumber: model.collectionNumber(of: dayPrint)),
                              let data = FocusCardRenderer.png(image) else { continue }
                        let name = "print-\(offset)-\(weekday)-\(layout.rawValue)-\(scheme == .dark ? "dark" : "light").png"
                        try? data.write(to: url.appending(path: name))
                    }
                }
            }
            NSApp.terminate(nil)
        }
    }

    /// Renders every medal, light and dark, the showcase lineup large, and one award's detail,
    /// to PNGs in `-EyezenSnapshot dir`, for checking the medals without the dashboard.
    private static func renderMedals(_ model: AppModel) {
        guard let directory = UserDefaults.standard.string(forKey: "EyezenSnapshot") else { return }
        let url = URL(fileURLWithPath: directory)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        let gallery = model.rings.gallery

        func write<V: View>(_ name: String, _ view: V) {
            let renderer = ImageRenderer(content: view)
            renderer.scale = 2
            guard let image = renderer.cgImage,
                  let data = NSBitmapImageRep(cgImage: image).representation(using: .png, properties: [:]) else { return }
            try? data.write(to: url.appending(path: "\(name).png"))
        }

        for dark in [false, true] {
            let grid = LazyVGrid(columns: Array(repeating: GridItem(.fixed(150), spacing: 12), count: 7), spacing: 18) {
                ForEach(gallery, id: \.award.id) { progress in
                    VStack(spacing: 4) {
                        PremiumMedal(award: progress.award, earned: progress.earned, count: progress.count)
                            .frame(width: 140, height: 155)
                        Text(progress.award.title).font(.system(size: 12, weight: .semibold))
                        Text(AwardText.short(progress)).font(.system(size: 10.5)).foregroundStyle(.secondary)
                    }
                }
            }
            .padding(32)
            .background(dark ? Color(hex: 0x1C1D21) : Color(hex: 0xF6F5F3))
            .environment(\.colorScheme, dark ? .dark : .light)
            write(dark ? "medals-dark" : "medals-light", grid)
        }

        let lineup = ["perfect-day", "focus-hours", "perfect-week", "deep-dive", "first-look"]
            .compactMap { id in gallery.first { $0.award.id == id } }
            + gallery.filter { $0.award.family == .limited && $0.earned }.suffix(1)
        let showcase = HStack(alignment: .bottom, spacing: 18) {
            ForEach(lineup, id: \.award.id) { progress in
                VStack(spacing: 12) {
                    PremiumMedal(award: progress.award, earned: progress.earned, count: progress.count)
                        .frame(width: 200, height: 222)
                    Text(progress.award.title).font(.system(size: 15, weight: .semibold)).foregroundStyle(.white)
                }
            }
        }
        .padding(48)
        .background(RadialGradient(colors: [Color(hex: 0x252A35), Color(hex: 0x161920), Color(hex: 0x0E1015)],
                                   center: .center, startRadius: 0, endRadius: 700))
        .environment(\.colorScheme, .dark)
        write("medals-showcase", showcase)

        if let focus = gallery.first(where: { $0.award.id == AwardCatalog.focusHours.id }) {
            write("medal-detail", AwardDetailSheet(progress: focus).environment(model))
        }
        // Before it's earned, the detail shows the medal in colour as a preview.
        if let unearned = gallery.first(where: { !$0.earned && $0.award.family == .daily })
            ?? gallery.first(where: { !$0.earned }) {
            write("medal-detail-unearned", AwardDetailSheet(progress: unearned).environment(model))
        }
    }

    /// Renders an award's story and post pictures through the real renderer.
    private static func renderAwardShares(_ model: AppModel) {
        guard let directory = UserDefaults.standard.string(forKey: "EyezenSnapshot") else { return }
        let url = URL(fileURLWithPath: directory)
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        let gallery = model.rings.gallery
        for (award, layout) in [(AwardCatalog.focusHours, AwardShareLayout.story), (AwardCatalog.perfectDay, .post)] {
            let progress = gallery.first { $0.award.id == award.id }
                ?? AwardProgress(award: award, instances: [.now], fraction: 1, detail: "", remaining: "")
            let numbers = AwardShareNumbers.make(progress, rings: model.rings)
            guard let image = AwardShareRenderer.image(award, numbers: numbers, layout: layout),
                  let data = FocusCardRenderer.png(image) else { continue }
            try? data.write(to: url.appending(path: "award-\(layout.rawValue).png"))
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

    /// `-EyezenProAccess free|trial|licensed` pins Eyezen Pro's state; otherwise demos are mid-trial.
    static var proAccess: ProAccess {
        switch UserDefaults.standard.string(forKey: "EyezenProAccess") {
        case "free": .free
        case "licensed": .licensed
        default: .trial(daysLeft: 5)
        }
    }

    /// `-EyezenSettingsPane timer` picks the settings pane for the `settings` target.
    static var initialSettingsPane: SettingsPane {
        UserDefaults.standard.string(forKey: "EyezenSettingsPane").flatMap(SettingsPane.init(rawValue:)) ?? .general
    }

    static var initialDashboardPage: DashboardView.Page {
        switch target {
        case "activity": .activity
        case "breaks": .breaks
        case "exercises": .exercises
        case "awards": .awards
        case "year": .year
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
