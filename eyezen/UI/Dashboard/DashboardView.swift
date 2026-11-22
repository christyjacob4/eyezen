import SwiftUI

struct DashboardView: View {
    enum Page: String, CaseIterable, Identifiable {
        case today, activity, breaks, exercises
        var id: String { rawValue }

        var title: String {
            switch self {
            case .today: "Today"
            case .activity: "Activity"
            case .breaks: "Breaks"
            case .exercises: "Exercises"
            }
        }

        var symbol: String {
            switch self {
            case .today: "sun.max"
            case .activity: "chart.bar.xaxis"
            case .breaks: "leaf"
            case .exercises: "eye"
            }
        }
    }

    @Environment(AppModel.self) private var model
    @State private var page: Page? = {
        #if DEBUG
        return DemoMode.initialDashboardPage
        #else
        return .today
        #endif
    }()
    @State private var day = Calendar.current.startOfDay(for: .now)

    var body: some View {
        NavigationSplitView {
            List(Page.allCases, selection: $page) { page in
                Label(page.title, systemImage: page.symbol).tag(page)
            }
            .navigationSplitViewColumnWidth(min: 190, ideal: 210, max: 260)
            .safeAreaInset(edge: .bottom) { SidebarTimer().padding(12) }
        } detail: {
            Group {
                switch page ?? .today {
                case .today: TodayView(day: day)
                case .activity: ActivityView(day: day)
                case .breaks: BreaksView()
                case .exercises: ExercisesView()
                }
            }
            .toolbar {
                if page == .today || page == .activity {
                    ToolbarItemGroup(placement: .navigation) { DayNavigator(day: $day) }
                }
            }
        }
        .frame(minWidth: 860, minHeight: 600)
    }
}

/// Previous / next day controls.
struct DayNavigator: View {
    @Binding var day: Date
    private let calendar = Calendar.current

    var body: some View {
        let isToday = calendar.isDateInToday(day)
        ControlGroup {
            Button { shift(-1) } label: { Image(systemName: "chevron.left") }
                .help("Previous day")
            Button { day = calendar.startOfDay(for: .now) } label: { Text("Today") }
                .disabled(isToday)
            Button { shift(1) } label: { Image(systemName: "chevron.right") }
                .disabled(isToday)
                .help("Next day")
        }
    }

    private func shift(_ days: Int) {
        if let next = calendar.date(byAdding: .day, value: days, to: day) { day = next }
    }
}

/// Compact live timer at the bottom of the sidebar.
private struct SidebarTimer: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        let engine = model.engine
        HStack(spacing: 10) {
            ProgressRing(progress: engine.progress, lineWidth: 4,
                         tint: engine.isPaused ? Theme.warning : (engine.isOnBreak ? Theme.calm : Theme.accent))
                .frame(width: 30, height: 30)
            VStack(alignment: .leading, spacing: 1) {
                Text(engine.phase == .idle ? "Ready" : Format.clock(engine.remaining))
                    .font(.system(size: 13, weight: .medium, design: .rounded))
                    .monospacedDigit()
                Text(subtitle)
                    .font(.system(size: 10.5))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 0)
            Button {
                model.togglePause()
            } label: {
                Image(systemName: engine.pauseReasons.contains(.manual) || engine.phase == .idle ? "play.fill" : "pause.fill")
                    .font(.system(size: 11))
            }
            .buttonStyle(.glass)
            .buttonBorderShape(.circle)
            .disabled(engine.isOnBreak || (engine.isPaused && !engine.pauseReasons.contains(.manual)))
        }
        .padding(10)
        .glassEffect(.regular, in: .rect(cornerRadius: 14))
    }

    private var subtitle: String {
        let engine = model.engine
        switch engine.phase {
        case .idle: return model.prefs.mode.title
        case .rest(let kind): return kind.title
        case .focus: return engine.isPaused ? (engine.primaryPauseReason?.label ?? "Paused") : "until \(engine.upcomingBreak == .long ? "long break" : "break")"
        }
    }
}

/// Page scaffolding: a scrolling column with a large title.
struct DashboardPage<Content: View>: View {
    let title: String
    var subtitle: String?
    @ViewBuilder var content: Content

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(title)
                        .font(.system(size: 26, weight: .semibold))
                    if let subtitle {
                        Text(subtitle)
                            .font(.system(size: 13))
                            .foregroundStyle(.secondary)
                    }
                }
                .padding(.bottom, 4)
                content
            }
            .padding(28)
            .frame(maxWidth: 1100, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .scrollEdgeEffectStyle(.soft, for: .top)
    }
}
