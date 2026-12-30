import Combine
import SwiftUI

/// Where the dashboard window is: one of its pages, or a settings pane.
enum DashboardRoute: Hashable {
    case page(DashboardView.Page)
    case settings(SettingsPane)
}

/// The main window. The sidebar lists the pages, with Settings as its last item; opening
/// Settings swaps the sidebar for the settings sections, with a way back at the top.
struct DashboardView: View {
    enum Page: String, CaseIterable, Identifiable {
        case today, activity, year, breaks, awards, exercises
        var id: String { rawValue }

        var title: String {
            switch self {
            case .today: "Today"
            case .activity: "Activity"
            case .year: "Your Year"
            case .breaks: "Breaks"
            case .awards: "Awards"
            case .exercises: "Exercises"
            }
        }

        var symbol: String {
            switch self {
            case .today: "sun.max"
            case .activity: "chart.bar.xaxis"
            case .year: "square.grid.3x3.fill"
            case .breaks: "leaf"
            case .awards: "rosette"
            case .exercises: "eye"
            }
        }
    }

    @Environment(AppModel.self) private var model
    @State private var day = Self.openingDay
    @State private var today = Calendar.current.startOfDay(for: .now)

    private static var openingDay: Date {
        #if DEBUG
        if DemoMode.isOn { return DemoMode.openingDay }
        #endif
        return Calendar.current.startOfDay(for: .now)
    }

    private var inSettings: Bool {
        if case .settings = model.dashboardRoute { return true }
        return false
    }

    var body: some View {
        NavigationSplitView(columnVisibility: .constant(.all)) {
            sidebar
                .background { Theme.sidebar.ignoresSafeArea() }
                .onDisplay()
                .toolbar(removing: .sidebarToggle)
                .background(SidebarLock())
                // Last, or the split view doesn't see it.
                .navigationSplitViewColumnWidth(Self.sidebarWidth)
        } detail: {
            Group {
                switch model.dashboardRoute {
                case .page(.today): TodayView(day: $day)
                case .page(.activity): ActivityView(day: day)
                case .page(.year): YearView(day: $day)
                case .page(.breaks): BreaksView()
                case .page(.awards): AwardsView()
                case .page(.exercises): ExercisesView()
                case .settings(let pane): SettingsPage(pane: pane)
                }
            }
            // A page gets the room beside the sidebar and no more. Left to ask for its own width, a
            // wide one would push the sidebar off the window's edge.
            .frame(minWidth: Self.minimumPageWidth, maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .pageText()
            .background { Theme.ground.ignoresSafeArea() }
            .toolbar {
                // Always at least this, or the toolbar collapses to a plain title bar on pages
                // without items and the window's buttons jump up. It's nothing to see or hit.
                ToolbarItem(placement: .navigation) {
                    Color.clear.frame(width: 1, height: 1).allowsHitTesting(false).accessibilityHidden(true)
                }
                .sharedBackgroundVisibility(.hidden)
                if model.dashboardRoute == .page(.today) || model.dashboardRoute == .page(.activity) {
                    ToolbarItem(placement: .navigation) { DayNavigator(day: $day) }
                    if day != today {
                        ToolbarSpacer(.fixed, placement: .navigation)
                        ToolbarItem(placement: .navigation) {
                            Button("Today") { day = today }.help("Back to today")
                        }
                    }
                }
            }
        }
        .toolbarBackgroundVisibility(.hidden, for: .windowToolbar)
        .toolbar(removing: .title)
        .frame(minWidth: Self.minimumWidth, minHeight: 540)
        // An award earned while Eyezen ran, shown once the dashboard is open.
        .sheet(item: Binding(get: { model.license.isUnlocked ? model.rings.pending.first : nil },
                             set: { if $0 == nil, !model.rings.pending.isEmpty { model.rings.pending.removeFirst() } })) { award in
            NewAwardSheet(award: award)
        }
        // Left open past midnight on today, the dashboard moves on to the new day.
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: DispatchQueue.main)) { _ in
            let newDay = Calendar.current.startOfDay(for: .now)
            if day == today { day = newDay }
            today = newDay
        }
        // Esc leaves Settings.
        .onExitCommand { if inSettings { withAnimation(Self.swap) { model.closeSettings() } } }
    }

    /// The sidebar is always there, always this wide.
    static let sidebarWidth: CGFloat = 210
    /// macOS 26 floats the sidebar and adds this much around it; macOS 27 doesn't.
    static let sidebarMargin: CGFloat = 8
    /// The narrowest window, and the room that leaves a page beside the sidebar.
    static let minimumWidth: CGFloat = 860
    static let minimumPageWidth = minimumWidth - sidebarWidth - sidebarMargin

    /// The sidebar trades the dashboard pages for the settings sections and back.
    static let swap: Animation = .smooth(duration: 0.28)

    private var selection: Binding<DashboardRoute?> {
        Binding(get: { model.dashboardRoute }, set: { if let route = $0 { model.dashboardRoute = route } })
    }

    private var sidebar: some View {
        List(selection: selection) {
            if inSettings {
                Button {
                    withAnimation(Self.swap) { model.closeSettings() }
                } label: {
                    Label("Dashboard", systemImage: "chevron.left")
                        .foregroundStyle(.soft)
                }
                .buttonStyle(.plain)
                .help("Back to the dashboard (Esc)")
                .transition(.move(edge: .leading).combined(with: .opacity))

                Section("Settings") {
                    ForEach(SettingsPane.allCases) { pane in
                        HStack {
                            SidebarLabel(title: pane.title, symbol: pane.symbol)
                            Spacer(minLength: 0)
                        }
                        .tag(DashboardRoute.settings(pane))
                    }
                }
                .transition(.move(edge: .trailing).combined(with: .opacity))
            } else {
                ForEach(Page.allCases) { page in
                    HStack {
                        SidebarLabel(title: page.title, symbol: page.symbol)
                        Spacer(minLength: 0)
                        if (page == .activity || page == .awards) && !model.license.isUnlocked {
                            Image(systemName: "lock.fill")
                                .font(.system(size: 9, weight: .semibold))
                                .foregroundStyle(.faint)
                                .help("Part of Eyezen Pro")
                        }
                    }
                    .tag(DashboardRoute.page(page))
                }
                .transition(.move(edge: .leading).combined(with: .opacity))
            }
        }
        .scrollContentBackground(.hidden)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            VStack(spacing: 8) {
                if !inSettings {
                    SidebarProButton()
                        .transition(.opacity)
                    SidebarSettingsButton {
                        withAnimation(Self.swap) { model.dashboardRoute = .settings(.general) }
                    }
                    .transition(.opacity)
                }
                SidebarTimer()
            }
            .padding(12)
        }
    }
}

/// A sidebar row's words and symbol: dark on the green of the selected row, light otherwise.
private struct SidebarLabel: View {
    let title: String
    let symbol: String
    @Environment(\.backgroundProminence) private var prominence

    var body: some View {
        let selected = prominence == .increased
        Label {
            Text(title).foregroundStyle(selected ? Paint.ink : Paint.cream)
        } icon: {
            Image(systemName: symbol).foregroundStyle(selected ? Paint.ink : Paint.leaf)
        }
    }
}

/// Stops the sidebar collapsing when its edge is dragged or the window gets small. SwiftUI fixes
/// the width but has no say in this, so it's set on the split view AppKit makes underneath.
private struct SidebarLock: NSViewRepresentable {
    func makeNSView(context: Context) -> NSView { Anchor() }
    func updateNSView(_ view: NSView, context: Context) { (view as? Anchor)?.lock() }

    private final class Anchor: NSView {
        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            lock()
        }

        override func layout() {
            super.layout()
            lock()
        }

        func lock() {
            var ancestor = superview
            while let view = ancestor, !(view is NSSplitView) { ancestor = view.superview }
            guard let split = (ancestor as? NSSplitView)?.delegate as? NSSplitViewController,
                  let sidebar = split.splitViewItems.first(where: { isDescendant(of: $0.viewController.view) }) else { return }
            if sidebar.canCollapse { sidebar.canCollapse = false }
            if sidebar.canCollapseFromWindowResize { sidebar.canCollapseFromWindowResize = false }
            // The toolbar changing between pages can turn them back on with no layout after.
            if watched !== sidebar {
                watched = sidebar
                watches = [sidebar.observe(\.canCollapse, options: .new) { [weak self] _, change in
                    if change.newValue == true { Task { @MainActor in self?.lock() } }
                }, sidebar.observe(\.canCollapseFromWindowResize, options: .new) { [weak self] _, change in
                    if change.newValue == true { Task { @MainActor in self?.lock() } }
                }]
            }
        }

        private weak var watched: NSSplitViewItem?
        private var watches: [NSKeyValueObservation] = []
    }
}

/// The last item in the sidebar, pinned above the timer: opens Settings in place.
private struct SidebarSettingsButton: View {
    let action: () -> Void
    @State private var hovering = false

    var body: some View {
        Button(action: action) {
            Label("Settings", systemImage: "gearshape")
                .font(.system(size: 13))
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 8)
                .padding(.vertical, 6)
                .background(.primary.opacity(hovering ? 0.1 : 0), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
                .contentShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        }
        .buttonStyle(.plain)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.12), value: hovering)
        .help("Settings (⌘,)")
    }
}

/// The day being shown, with the days before and after it either side.
struct DayNavigator: View {
    @Environment(AppModel.self) private var model
    @Binding var day: Date
    private let calendar = Calendar.current

    /// Without Pro, the dashboard goes back a week.
    private var earliest: Date? {
        model.license.isUnlocked ? nil : ProRules.earliestFreeDay(now: model.license.now)
    }

    var body: some View {
        let isToday = calendar.isDateInToday(day)
        let atLimit = earliest.map { day <= $0 } ?? false
        HStack(spacing: 2) {
            Button { atLimit ? model.openSettings(.pro) : shift(-1) } label: {
                Image(systemName: atLimit ? "lock.fill" : "chevron.left").frame(width: 20)
            }
            .help(atLimit ? "Earlier days are part of Eyezen Pro" : "Previous day")
            .accessibilityLabel("Previous day")
            Text(Format.day(day))
                .font(.system(size: 13, weight: .medium))
                .monospacedDigit()
                // As wide as any day needs, so the arrows stay under the pointer.
                .frame(width: 88)
            Button { shift(1) } label: { Image(systemName: "chevron.right").frame(width: 20) }
                .disabled(isToday)
                .help("Next day")
                .accessibilityLabel("Next day")
        }
        // Back inside the free week if Pro locks while an older day is open.
        .task(id: model.license.isUnlocked) {
            if let earliest, day < earliest { day = earliest }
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
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 1) {
                    Text(engine.phase == .idle ? "Ready" : Format.clock(engine.remaining))
                        .title(23)
                        .monospacedDigit()
                    Text(subtitle)
                        .font(.system(size: 11))
                        .foregroundStyle(.soft)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                Button {
                    model.togglePause()
                } label: {
                    Image(systemName: engine.pauseReasons.contains(.manual) || engine.phase == .idle ? "play.fill" : "pause.fill")
                        .font(.system(size: 11))
                }
                .buttonStyle(FlatButtonStyle(kind: .ink, height: 30))
                .disabled(engine.isOnBreak || (engine.isPaused && !engine.pauseReasons.contains(.manual)))
            }
            DotCountdown(remaining: engine.phase == .idle ? 1 : 1 - engine.progress, count: 20, perRow: 20, maxDot: 6)
        }
        .block(engine.isPaused ? Paint.sun : engine.phase == .focus ? Paint.leaf : Paint.sky, padding: 12)
    }

    private var subtitle: String {
        let engine = model.engine
        switch engine.phase {
        case .idle: return model.prefs.activeMode.title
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
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 5) {
                    Text(title)
                        .title(46)
                    if let subtitle {
                        Text(subtitle)
                            .font(.system(size: 14))
                            .foregroundStyle(.soft)
                    }
                }
                .padding(.bottom, 8)
                content
            }
            .padding(28)
            .frame(maxWidth: 1100, alignment: .leading)
            .frame(maxWidth: .infinity)
        }
        .scrollEdgeEffectStyle(.soft, for: .top)
    }
}
