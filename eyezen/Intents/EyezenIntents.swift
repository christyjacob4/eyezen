import AppIntents

// Actions for the Shortcuts app, Spotlight and Siri. They run inside Eyezen.

struct StartFocusIntent: AppIntent {
    static let title: LocalizedStringResource = "Start Focus"
    static let description = IntentDescription("Starts an Eyezen focus session.")

    @MainActor
    func perform() async throws -> some IntentResult & ProvidesDialog {
        let model = AppModel.shared
        model.engine.start()
        return .result(dialog: "Focusing. Next break in \(Format.duration(model.engine.remaining)).")
    }
}

struct PauseFocusIntent: AppIntent {
    static let title: LocalizedStringResource = "Pause Eyezen"
    static let description = IntentDescription("Pauses the focus timer until you resume it.")

    @MainActor
    func perform() async throws -> some IntentResult {
        let engine = AppModel.shared.engine
        if engine.isFocusing { engine.pause(.manual) }
        return .result()
    }
}

struct ResumeFocusIntent: AppIntent {
    static let title: LocalizedStringResource = "Resume Eyezen"
    static let description = IntentDescription("Resumes a paused focus timer.")

    @MainActor
    func perform() async throws -> some IntentResult {
        let engine = AppModel.shared.engine
        if engine.phase == .idle { engine.start() } else { engine.resume(.manual) }
        return .result()
    }
}

struct TakeBreakIntent: AppIntent {
    static let title: LocalizedStringResource = "Take a Break"
    static let description = IntentDescription("Starts your next Eyezen break right away.")

    @MainActor
    func perform() async throws -> some IntentResult {
        AppModel.shared.engine.startBreak()
        return .result()
    }
}

struct SkipBreakIntent: AppIntent {
    static let title: LocalizedStringResource = "Skip Break"
    static let description = IntentDescription("Ends the current break and starts focusing again.")

    @MainActor
    func perform() async throws -> some IntentResult {
        AppModel.shared.engine.skipBreak()
        return .result()
    }
}

struct FocusStatusIntent: AppIntent {
    static let title: LocalizedStringResource = "Get Focus Status"
    static let description = IntentDescription("Tells you what Eyezen is doing and how long until the next break.")

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<String> & ProvidesDialog {
        let model = AppModel.shared
        let engine = model.engine
        let status: String = switch engine.phase {
        case .idle: "Eyezen is idle."
        case .rest(let kind): "\(kind.title): \(Format.duration(engine.remaining, showSeconds: true)) left."
        case .focus where engine.isPaused: "Paused (\(engine.primaryPauseReason?.label ?? "manual"))."
        case .focus: "Focusing. Next break in \(Format.duration(engine.remaining))."
        }
        let today = model.stats.today
        let summary = "\(status) Today: \(Format.duration(today?.totalFocusTime ?? 0)) focused, "
            + "\((today?.breaksCompleted ?? 0) + (today?.naturalBreaks ?? 0)) breaks."
        return .result(value: summary, dialog: "\(summary)")
    }
}

struct EyezenShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: StartFocusIntent(), phrases: ["Start focusing with \(.applicationName)"],
                    shortTitle: "Start Focus", systemImageName: "eye")
        AppShortcut(intent: TakeBreakIntent(), phrases: ["Take a break with \(.applicationName)"],
                    shortTitle: "Take a Break", systemImageName: "leaf")
        AppShortcut(intent: PauseFocusIntent(), phrases: ["Pause \(.applicationName)"],
                    shortTitle: "Pause", systemImageName: "pause")
        AppShortcut(intent: FocusStatusIntent(), phrases: ["How long until my next \(.applicationName) break"],
                    shortTitle: "Focus Status", systemImageName: "timer")
    }
}
