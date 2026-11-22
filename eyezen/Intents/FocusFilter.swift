import AppIntents

/// A Focus filter: in System Settings › Focus, each Focus can pause Eyezen's
/// breaks or switch its rhythm while that Focus is on.
///
/// The system calls `perform()` when the Focus turns on, and again with the
/// default values (no change) when it turns off.
struct EyezenFocusFilter: SetFocusFilterIntent {
    static let title: LocalizedStringResource = "Set Eyezen Rhythm"
    static let description: IntentDescription? = IntentDescription(
        "Pause break reminders or switch to a different rhythm while this Focus is on.")

    @Parameter(title: "Pause break reminders", default: false)
    var pauseBreaks: Bool

    @Parameter(title: "Rhythm")
    var rhythm: FocusFilterRhythm?

    var displayRepresentation: DisplayRepresentation {
        if pauseBreaks { return DisplayRepresentation(title: "Pause breaks") }
        if let rhythm { return DisplayRepresentation(title: "Use \(rhythm.mode.title)") }
        return DisplayRepresentation(title: "No change")
    }

    @MainActor
    func perform() async throws -> some IntentResult {
        AppModel.shared.applyFocusFilter(pauseBreaks: pauseBreaks, mode: rhythm?.mode)
        return .result()
    }
}

enum FocusFilterRhythm: String, AppEnum {
    case eyeCare, pomodoro, deepWork

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Rhythm"
    static let caseDisplayRepresentations: [FocusFilterRhythm: DisplayRepresentation] = [
        .eyeCare: DisplayRepresentation(title: "Eye Care", subtitle: "20 min focus, 20 s breaks",
                                        image: .init(systemName: "eye")),
        .pomodoro: DisplayRepresentation(title: "Pomodoro", subtitle: "25 min focus, 5 min breaks",
                                         image: .init(systemName: "timer")),
        .deepWork: DisplayRepresentation(title: "Deep Work", subtitle: "50 min focus, 10 min breaks",
                                         image: .init(systemName: "brain.head.profile")),
    ]

    var mode: FocusMode {
        switch self {
        case .eyeCare: .eyeCare
        case .pomodoro: .pomodoro
        case .deepWork: .deepWork
        }
    }
}
