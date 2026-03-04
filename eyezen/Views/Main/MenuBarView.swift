import SwiftUI

struct MenuBarView: View {
    @ObservedObject var timerManager: TimerManager
    @Environment(\.openWindow) var openWindow
    @Environment(\.openSettings) var openSettings
    @Environment(\.dismiss) var dismiss
    @State private var selectedTab = 0 // 0 = Now, 1 = Stats
    
    @AppStorage(StorageKeys.dailyBreakGoal) private var dailyBreakGoal: Int = 8

    var body: some View {
        VStack(spacing: 0) {
            // Header with segmented control and settings
            headerSection

            ZStack {
                nowTabContent
                    .opacity(selectedTab == 0 ? 1 : 0)
                statsTabContent
                    .opacity(selectedTab == 1 ? 1 : 0)
            }
        }
        .frame(width: 310)
        // No custom background — the MenuBarExtra .window style
        // provides the native system panel chrome automatically.
    }
    
    // MARK: - Header Section
    var headerSection: some View {
        HStack(alignment: .center, spacing: 12) {
            // Segmented Control
            HStack(spacing: 0) {
                // Now Tab
                Button(action: { withAnimation(.spring(response: 0.3)) { selectedTab = 0 } }) {
                    Text("Now")
                        .font(Theme.Fonts.satoshi(size: 12, weight: .medium))
                        .foregroundStyle(selectedTab == 0 ? Theme.Colors.textPrimary : Theme.Colors.textSecondary)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(
                            Capsule()
                                .fill(selectedTab == 0 ? Theme.Colors.pillActiveBackground : Color.clear)
                        )
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .focusable(false)

                // Stats Tab
                Button(action: { withAnimation(.spring(response: 0.3)) { selectedTab = 1 } }) {
                    Text("Stats")
                        .font(Theme.Fonts.satoshi(size: 12, weight: .medium))
                        .foregroundStyle(selectedTab == 1 ? Theme.Colors.textPrimary : Theme.Colors.textSecondary)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 10)
                        .background(
                            Capsule()
                                .fill(selectedTab == 1 ? Theme.Colors.pillActiveBackground : Color.clear)
                        )
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .focusable(false)
            }
            .padding(4)
            .background(
                Capsule()
                    .fill(Theme.Colors.pillBackground)
            )
            
            Spacer()

            HStack(spacing: 2) {
                Button(action: { bringSettingsToFront() }) {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 15))
                        .foregroundStyle(Theme.Colors.textSecondary)
                        .frame(width: 32, height: 32)
                        .contentShape(Circle())
                }
                .buttonStyle(HoverButtonStyle())
                .focusable(false)

                Button(action: {
                    let alert = NSAlert()
                    alert.messageText = "Quit Eyezen?"
                    alert.informativeText = "Are you sure you want to quit Eyezen?"
                    alert.alertStyle = .warning
                    alert.addButton(withTitle: "Quit")
                    alert.addButton(withTitle: "Cancel")
                    if alert.runModal() == .alertFirstButtonReturn {
                        NSApplication.shared.terminate(nil)
                    }
                }) {
                    Image(systemName: "power")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Color.red.opacity(0.75))
                        .frame(width: 32, height: 32)
                        .contentShape(Circle())
                }
                .buttonStyle(HoverButtonStyle())
                .focusable(false)
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 12)
    }
    
    // MARK: - Now Tab Content
    var nowTabContent: some View {
        VStack(spacing: 0) {
            // Timer
            VStack(spacing: 4) {
                Text(timerStatusText)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .padding(.top, 6)

                Text(timerManager.formattedTime)
                    .font(.system(size: 56, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Theme.Colors.textPrimary)
                    .shadow(color: timerManager.state == .working ? Theme.Colors.primaryGlowSubtle : .clear, radius: 12)
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.spring(response: 0.4, dampingFraction: 0.8), value: timerManager.formattedTime)
            }
            .padding(.bottom, 12)

            // Actions — morphing circle buttons
            HStack(spacing: 8) {
                if timerManager.state == .working || timerManager.state == .paused {
                    let isPaused = timerManager.state == .paused

                    MorphButton(
                        icon: "cup.and.saucer.fill",
                        label: "Break",
                        expanded: false,
                        fgColor: Color(hex: 0x0B0D0F),
                        bgColor: Theme.Colors.primary,
                        action: { timerManager.startBreak() }
                    )

                    MorphButton(
                        icon: isPaused ? "play.fill" : "pause.fill",
                        label: "Resume",
                        expanded: isPaused,
                        fgColor: isPaused ? .orange : Theme.Colors.textPrimary,
                        bgColor: isPaused ? .orange.opacity(0.15) : Color.primary.opacity(0.08),
                        action: { isPaused ? timerManager.resumeTimer() : timerManager.pauseTimer() }
                    )

                    MorphButton(
                        icon: "goforward.5",
                        label: "+5m",
                        expanded: false,
                        fgColor: Theme.Colors.textSecondary,
                        bgColor: Color.primary.opacity(0.08),
                        action: { addTime("+5m") }
                    )
                } else if timerManager.state == .onBreak {
                    MorphButton(
                        icon: "forward.fill",
                        label: "Skip",
                        expanded: true,
                        fgColor: Color(hex: 0x0B0D0F),
                        bgColor: Theme.Colors.primary,
                        action: { timerManager.skipBreak() }
                    )
                } else {
                    MorphButton(
                        icon: "play.fill",
                        label: "Start",
                        expanded: true,
                        fgColor: Color(hex: 0x0B0D0F),
                        bgColor: Theme.Colors.primary,
                        action: { timerManager.startTimer() }
                    )
                }
            }
            .animation(.spring(response: 0.35, dampingFraction: 0.75), value: timerManager.state)
            .padding(.horizontal, 14)
            .padding(.bottom, 12)

            // Info card
            VStack(spacing: 0) {
                nowInfoRow(icon: "flame.fill", color: Theme.Colors.primary, label: "Focus today",
                           value: formatDuration(timerManager.totalFocusTimeToday + timerManager.currentSessionDuration))
                nowInfoRow(icon: "bolt.fill", color: Theme.Colors.iconYellow, label: "This session",
                           value: formatDuration(timerManager.currentSessionDuration))
                nowInfoRow(icon: "cup.and.saucer.fill", color: Theme.Colors.iconPink, label: "Next break",
                           value: timerManager.state == .working ? "at \(estimatedBreakTime)" : formatDuration(timerManager.breakDuration))
                nowInfoRow(icon: "zzz", color: Theme.Colors.iconGray, label: "Snoozes left",
                           value: "\(timerManager.snoozesRemaining)")
            }
            .background(RoundedRectangle(cornerRadius: 12).fill(Color.primary.opacity(0.04)))
            .padding(.horizontal, 12)
            .padding(.bottom, 10)
        }
    }

    private func nowInfoRow(icon: String, color: Color, label: String, value: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 24, height: 24)
                .background(color, in: RoundedRectangle(cornerRadius: 6))
            Text(label)
                .font(.system(size: 12))
                .foregroundStyle(Theme.Colors.textSecondary)
            Spacer()
            Text(value)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Theme.Colors.textPrimary)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    // MARK: - Stats Tab Content
    @State private var weekOffset: Int = 0
    @State private var hoveredDayIndex: Int? = nil
    @State private var hoverPosition: CGPoint = .zero

    var statsTabContent: some View {
        VStack(spacing: 0) {
            // Header: goal ring + summary
            HStack(spacing: 14) {
                ZStack {
                    Circle().stroke(Color.primary.opacity(0.08), lineWidth: 5)
                    Circle()
                        .trim(from: 0, to: min(Double(timerManager.breaksTakenToday) / Double(max(dailyBreakGoal, 1)), 1.0))
                        .stroke(Theme.Colors.primary, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    VStack(spacing: 0) {
                        Text("\(timerManager.breaksTakenToday)")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.Colors.textPrimary)
                        Text("of \(dailyBreakGoal)")
                            .font(.system(size: 8))
                            .foregroundStyle(Theme.Colors.textTertiary)
                    }
                }
                .frame(width: 48, height: 48)

                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 6) {
                        Text("Today")
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.Colors.textPrimary)
                        let streak = timerManager.statisticsManager.getCurrentStreak()
                        if streak > 0 {
                            HStack(spacing: 2) {
                                Image(systemName: "flame.fill").font(.system(size: 8))
                                Text("\(streak)d").font(.system(size: 9, weight: .semibold))
                            }
                            .foregroundStyle(.orange)
                            .padding(.horizontal, 6).padding(.vertical, 2)
                            .background(.orange.opacity(0.12), in: Capsule())
                        }
                    }
                    HStack(spacing: 10) {
                        Label(formatDuration(timerManager.totalFocusTimeToday), systemImage: "clock.fill")
                            .font(.system(size: 10)).foregroundStyle(Theme.Colors.primary)
                        Label("\(timerManager.breaksTakenToday)", systemImage: "cup.and.saucer.fill")
                            .font(.system(size: 10)).foregroundStyle(Theme.Colors.iconPink)
                        Label("\(timerManager.statisticsManager.todayBreaksSkipped)", systemImage: "xmark")
                            .font(.system(size: 10)).foregroundStyle(Theme.Colors.textTertiary)
                    }
                }
                Spacer()
            }
            .padding(.horizontal, 14)
            .padding(.top, 8)
            .padding(.bottom, 10)

            // Chart card
            VStack(spacing: 0) {
                // Week nav
                HStack {
                    Text(timerManager.statisticsManager.weekLabel(weeksAgo: weekOffset))
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textSecondary)
                    Spacer()
                    HStack(spacing: 3) {
                        Button { weekOffset += 1 } label: {
                            Image(systemName: "chevron.left").font(.system(size: 9, weight: .semibold))
                                .frame(width: 20, height: 20)
                                .background(Color.primary.opacity(0.06), in: Circle())
                        }.buttonStyle(.plain)

                        if weekOffset > 0 {
                            Button { weekOffset = 0 } label: {
                                Text("Now").font(.system(size: 9, weight: .semibold))
                                    .padding(.horizontal, 7).padding(.vertical, 3)
                                    .background(Color.primary.opacity(0.06), in: Capsule())
                            }.buttonStyle(.plain)
                        }

                        Button { if weekOffset > 0 { weekOffset -= 1 } } label: {
                            Image(systemName: "chevron.right").font(.system(size: 9, weight: .semibold))
                                .frame(width: 20, height: 20)
                                .background(Color.primary.opacity(0.06), in: Circle())
                        }.buttonStyle(.plain).opacity(weekOffset > 0 ? 1 : 0.3)
                    }
                    .foregroundStyle(Theme.Colors.textSecondary)
                }
                .padding(.horizontal, 12)
                .padding(.top, 10)
                .padding(.bottom, 8)

                // Stacked bar chart
                let chartData = timerManager.statisticsManager.getWeekChartData(weeksAgo: weekOffset)
                let maxVal = max(chartData.map { $0.completed + $0.skipped }.max() ?? 1, 1)
                let avgCompleted = Double(chartData.map(\.completed).reduce(0, +)) / 7.0
                let chartHeight: CGFloat = 140

                ZStack(alignment: .topLeading) {
                    // Grid lines
                    VStack(spacing: 0) {
                        ForEach(0..<4) { i in
                            Rectangle().fill(Color.primary.opacity(0.04)).frame(height: 1)
                            if i < 3 { Spacer() }
                        }
                    }
                    .frame(height: chartHeight)
                    .padding(.horizontal, 12)

                    // Average line
                    if avgCompleted > 0 {
                        let avgY = chartHeight * (1 - CGFloat(avgCompleted) / CGFloat(maxVal))
                        Path { p in
                            p.move(to: CGPoint(x: 12, y: avgY))
                            p.addLine(to: CGPoint(x: 260, y: avgY))
                        }
                        .stroke(Theme.Colors.chartAvgLine, style: StrokeStyle(lineWidth: 1, dash: [4, 3]))

                        Text("avg \(String(format: "%.1f", avgCompleted))")
                            .font(.system(size: 7, weight: .bold))
                            .foregroundStyle(Theme.Colors.chartAvgLine)
                            .position(x: 248, y: avgY - 7)
                    }

                    // Y labels
                    VStack {
                        Text("\(maxVal)").font(.system(size: 7)).foregroundStyle(Theme.Colors.textMuted)
                        Spacer()
                        Text("\(maxVal / 2)").font(.system(size: 7)).foregroundStyle(Theme.Colors.textMuted)
                        Spacer()
                        Text("0").font(.system(size: 7)).foregroundStyle(Theme.Colors.textMuted)
                    }
                    .frame(height: chartHeight)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .padding(.trailing, 3)

                    // Bars
                    HStack(alignment: .bottom, spacing: 6) {
                        ForEach(chartData) { day in
                            let total = day.completed + day.skipped
                            let isHovered = hoveredDayIndex == day.id

                            VStack(spacing: 2) {
                                // Count above bar
                                Text(total > 0 ? "\(total)" : "")
                                    .font(.system(size: 8, weight: .bold))
                                    .foregroundStyle(isHovered ? Theme.Colors.chartCompleted : Theme.Colors.textTertiary)
                                    .frame(height: 10)

                                // Stacked bar
                                ZStack(alignment: .bottom) {
                                    RoundedRectangle(cornerRadius: 4)
                                        .fill(Color.primary.opacity(0.03))
                                        .frame(height: 4)

                                    VStack(spacing: 0) {
                                        if day.skipped > 0 {
                                            Rectangle()
                                                .fill(Theme.Colors.chartSkipped)
                                                .frame(height: max(3, CGFloat(day.skipped) / CGFloat(maxVal) * chartHeight))
                                        }
                                        if day.completed > 0 {
                                            Rectangle()
                                                .fill(Theme.Colors.chartCompleted)
                                                .frame(height: max(4, CGFloat(day.completed) / CGFloat(maxVal) * chartHeight))
                                        }
                                    }
                                    .clipShape(RoundedRectangle(cornerRadius: 4))
                                }
                                .frame(width: 20)
                                .frame(height: chartHeight, alignment: .bottom)

                                // Day label
                                Text(day.day)
                                    .font(.system(size: 9, weight: day.isToday ? .bold : .regular))
                                    .foregroundStyle(day.isToday ? Theme.Colors.textPrimary : Theme.Colors.textTertiary)
                            }
                            .frame(maxWidth: .infinity)
                            .contentShape(Rectangle())
                            .onContinuousHover { phase in
                                switch phase {
                                case .active(let loc):
                                    hoveredDayIndex = day.id
                                    hoverPosition = loc
                                case .ended:
                                    if hoveredDayIndex == day.id { hoveredDayIndex = nil }
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 12)
                }
                .frame(height: chartHeight + 26)
                .overlay(alignment: .topLeading) {
                    // Floating tooltip near mouse
                    if let idx = hoveredDayIndex, idx < chartData.count {
                        let day = chartData[idx]
                        let total = day.completed + day.skipped
                        if total > 0 {
                            let colWidth: CGFloat = 260 / 7
                            let barCenterX = 12 + colWidth * CGFloat(idx) + colWidth / 2
                            // Show to the right of the bar; flip to left if near right edge
                            let tooltipOnRight = barCenterX < 180
                            let xPos = tooltipOnRight ? barCenterX + 22 : barCenterX - 22

                            VStack(alignment: .leading, spacing: 3) {
                                HStack(spacing: 4) {
                                    RoundedRectangle(cornerRadius: 2).fill(Theme.Colors.primary).frame(width: 6, height: 6)
                                    Text("\(day.completed) taken").font(.system(size: 10, weight: .medium)).foregroundStyle(Theme.Colors.textPrimary)
                                }
                                if day.skipped > 0 {
                                    HStack(spacing: 4) {
                                        RoundedRectangle(cornerRadius: 2).fill(Color.primary.opacity(0.25)).frame(width: 6, height: 6)
                                        Text("\(day.skipped) skipped").font(.system(size: 10, weight: .medium)).foregroundStyle(Theme.Colors.textSecondary)
                                    }
                                }
                                if day.focusMinutes > 0 {
                                    HStack(spacing: 4) {
                                        Image(systemName: "clock").font(.system(size: 7)).foregroundStyle(Theme.Colors.iconYellow)
                                        Text("\(day.focusMinutes)m focus").font(.system(size: 10)).foregroundStyle(Theme.Colors.textTertiary)
                                    }
                                }
                            }
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 8))
                            .shadow(color: .black.opacity(0.2), radius: 6, y: 3)
                            .fixedSize()
                            .position(x: xPos, y: max(hoverPosition.y, 20))
                            .allowsHitTesting(false)
                            .animation(.easeOut(duration: 0.1), value: hoverPosition.y)
                        }
                    }
                }

                // Legend
                HStack(spacing: 14) {
                    HStack(spacing: 4) {
                        RoundedRectangle(cornerRadius: 2).fill(Theme.Colors.primary).frame(width: 8, height: 8)
                        Text("Completed").font(.system(size: 9)).foregroundStyle(Theme.Colors.textTertiary)
                    }
                    HStack(spacing: 4) {
                        RoundedRectangle(cornerRadius: 2).fill(Color.primary.opacity(0.15)).frame(width: 8, height: 8)
                        Text("Skipped").font(.system(size: 9)).foregroundStyle(Theme.Colors.textTertiary)
                    }
                }
                .padding(.top, 4)
                .padding(.bottom, 8)
            }
            .background(RoundedRectangle(cornerRadius: 12).fill(Color.primary.opacity(0.03)))
            .padding(.horizontal, 10)
            .padding(.bottom, 6)
        }
    }
    
    // MARK: - Info Row Component
    func infoRow(
        icon: String,
        iconColor: Color,
        iconBgColor: Color,
        title: String,
        value: String,
        secondaryValue: String? = nil
    ) -> some View {
        HStack {
            // Icon
            Image(systemName: icon)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(iconColor)
                .frame(width: 26, height: 26)
                .background(
                    RoundedRectangle(cornerRadius: 6)
                        .fill(iconBgColor)
                )

            // Title
            Text(title)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Theme.Colors.textPrimary)

            Spacer()

            // Values
            HStack(spacing: 6) {
                Text(value)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.Colors.textPrimary)

                if let secondary = secondaryValue {
                    Circle()
                        .fill(Theme.Colors.textTertiary)
                        .frame(width: 3, height: 3)

                    Text(secondary)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Theme.Colors.textSecondary)
                }
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.primary.opacity(0.04))
        )
    }

    // MARK: - Stats Card Component
    func statsCard(
        icon: String,
        iconColor: Color,
        title: String,
        value: String
    ) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 14))
                .foregroundStyle(iconColor)

            VStack(alignment: .leading, spacing: 3) {
                Text(value)
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)

                Text(title)
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.Colors.textSecondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(Color.primary.opacity(0.04))
        )
    }

    // MARK: - Computed Properties
    var estimatedBreakTime: String {
        let breakDate = Date().addingTimeInterval(timerManager.timeRemaining)
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: breakDate)
    }

    var todayDateString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "MMM d"
        return formatter.string(from: Date())
    }

    var timerStatusText: String {
        switch timerManager.state {
        case .working: return "Break starts in"
        case .onBreak: return "Break ends in"
        case .paused: return "Timer paused"
        case .idle: return "Ready to focus"
        }
    }
    
    var primaryButtonText: String {
        switch timerManager.state {
        case .working, .paused: return "Start break now"
        case .onBreak: return "Skip break"
        case .idle: return "Start focusing"
        }
    }
    
    // MARK: - Actions
    func primaryAction() {
        switch timerManager.state {
        case .working, .paused:
            timerManager.startBreak()
        case .onBreak:
            timerManager.skipBreak()
        case .idle:
            timerManager.startTimer()
        }
    }
    
    func addTime(_ time: String) {
        let minutes: TimeInterval
        switch time {
        case "+1m": minutes = 60
        case "+5m": minutes = 300
        case "+15m": minutes = 900
        default: minutes = 0
        }
        timerManager.addTime(minutes)
    }
    
    func formatDuration(_ duration: TimeInterval) -> String {
        let totalSeconds = Int(duration)
        let minutes = totalSeconds / 60
        let seconds = totalSeconds % 60
        
        if minutes >= 60 {
            let hours = minutes / 60
            let remainingMins = minutes % 60
            return "\(hours)h \(remainingMins)m"
        } else if minutes > 0 {
            return "\(minutes) mins"
        } else {
            return "\(seconds) secs"
        }
    }
    
    func bringSettingsToFront() {
        // Dismiss the menu bar popup first
        dismiss()

        openSettings()

        // Activate the app immediately so it becomes the frontmost application
        NSApp.activate(ignoringOtherApps: true)

        // Retry a few times to catch the window once SwiftUI creates it
        for delay in [0.05, 0.15, 0.3] {
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                for window in NSApplication.shared.windows {
                    if window.title.contains("Settings") || window.title.contains("Preferences") ||
                       window.identifier?.rawValue.contains("settings") == true {
                        window.collectionBehavior = [.moveToActiveSpace, .managed, .fullScreenAuxiliary]
                        window.level = .floating
                        window.makeKeyAndOrderFront(nil)
                        NSApp.activate(ignoringOtherApps: true)
                        // Reset level after a beat so it behaves normally once focused
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                            window.level = .normal
                        }
                        return
                    }
                }
            }
        }
    }
}

// Custom Visual Effect Blur for enhanced translucency
struct VisualEffectBlur: NSViewRepresentable {
    var material: NSVisualEffectView.Material
    var blendingMode: NSVisualEffectView.BlendingMode
    var isEmphasized: Bool = false

    func makeNSView(context: Context) -> NSVisualEffectView {
        let visualEffectView = NSVisualEffectView()
        visualEffectView.material = material
        visualEffectView.blendingMode = blendingMode
        visualEffectView.state = .active
        visualEffectView.isEmphasized = isEmphasized
        return visualEffectView
    }

    func updateNSView(_ visualEffectView: NSVisualEffectView, context: Context) {
        visualEffectView.material = material
        visualEffectView.blendingMode = blendingMode
        visualEffectView.isEmphasized = isEmphasized
    }
}

// MARK: - Morphing Circle/Pill Button

private struct MorphButton: View {
    let icon: String
    let label: String
    let expanded: Bool
    let fgColor: Color
    let bgColor: Color
    let action: () -> Void

    @State private var isHovered = false

    private let size: CGFloat = 34

    var body: some View {
        Button(action: action) {
            HStack(spacing: expanded ? 5 : 0) {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .semibold))
                if expanded {
                    Text(label)
                        .font(.system(size: 11, weight: .semibold))
                        .lineLimit(1)
                }
            }
            .foregroundStyle(fgColor)
            .frame(height: size)
            .frame(minWidth: size)
            .padding(.horizontal, expanded ? 14 : 0)
            .background(bgColor, in: Capsule())
            .scaleEffect(isHovered ? 1.1 : 1.0)
        }
        .buttonStyle(.plain)
        .focusable(false)
        .onHover { hovering in
            withAnimation(.spring(response: 0.25, dampingFraction: 0.7)) {
                isHovered = hovering
            }
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.75), value: expanded)
    }
}

// Legacy StatCard for compatibility
struct StatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    let trend: String?
    
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 16))
                    .foregroundStyle(color)
                    .frame(width: 36, height: 36)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(color.opacity(0.15))
                    )
                
                Spacer()
                
                if let trend = trend {
                    Text(trend)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.green)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(Color.green.opacity(0.15))
                        .clipShape(Capsule())
                }
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(value)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)
                
                Text(title)
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.Colors.textTertiary)
            }
        }
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color.primary.opacity(0.04))
        )
    }
}
