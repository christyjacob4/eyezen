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
            
            // Settings Button with dropdown indicator
            Button(action: { bringSettingsToFront() }) {
                HStack(spacing: 4) {
                    Image(systemName: "gearshape.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(Theme.Colors.textSecondary)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 10, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textSecondary)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .contentShape(RoundedRectangle(cornerRadius: 8))
            }
            .buttonStyle(HoverButtonStyle())
            .focusable(false)
        }
        .padding(.horizontal, 16)
        .padding(.top, 16)
        .padding(.bottom, 12)
    }
    
    // MARK: - Now Tab Content
    var nowTabContent: some View {
        VStack(spacing: 0) {
            // Status text
            Text(timerStatusText)
                .font(.system(size: 12))
                .foregroundStyle(Theme.Colors.textSecondary)
                .padding(.top, 8)

            // Large Timer
            Text(timerManager.formattedTime)
                .font(.system(size: 56, weight: .bold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(Theme.Colors.textPrimary)
                .shadow(color: timerManager.state == .working ? Theme.Colors.primaryGlowSubtle : .clear, radius: 12)
                .contentTransition(.numericText(countsDown: true))
                .animation(.spring(response: 0.4, dampingFraction: 0.8), value: timerManager.formattedTime)
                .padding(.vertical, 2)

            // Subtitle: paused or next break
            if timerManager.state == .paused {
                HStack(spacing: 4) {
                    Circle().fill(.orange).frame(width: 6, height: 6)
                    Text("Paused")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(.orange)
                }
            } else if timerManager.state == .working {
                Text("Next break at \(estimatedBreakTime)")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.Colors.textTertiary)
            }

            Spacer().frame(height: 12)

            // Primary actions row: Start Break + Pause/Resume
            HStack(spacing: 8) {
                if timerManager.state == .working {
                    Button(action: { timerManager.startBreak() }) {
                        Label("Start break", systemImage: "cup.and.saucer.fill")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .focusable(false)

                    Button(action: { timerManager.pauseTimer() }) {
                        Image(systemName: "pause.fill")
                            .font(.system(size: 11))
                            .foregroundStyle(Theme.Colors.textPrimary)
                            .frame(width: 32, height: 32)
                            .background(Color.primary.opacity(0.08), in: Circle())
                    }
                    .buttonStyle(.plain)
                    .focusable(false)
                    .help("Pause timer")
                } else if timerManager.state == .paused {
                    Button(action: { timerManager.resumeTimer() }) {
                        Label("Resume", systemImage: "play.fill")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .focusable(false)

                    Button(action: { timerManager.startBreak() }) {
                        Label("Break now", systemImage: "cup.and.saucer.fill")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Theme.Colors.textPrimary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 8)
                    }
                    .buttonStyle(HoverPillButtonStyle())
                    .focusable(false)
                } else if timerManager.state == .onBreak {
                    Button(action: { timerManager.skipBreak() }) {
                        Label("Skip break", systemImage: "forward.fill")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .focusable(false)
                } else {
                    Button(action: { timerManager.startTimer() }) {
                        Label("Start focusing", systemImage: "play.fill")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .focusable(false)
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 8)

            // Secondary row: micro-break + time extensions
            HStack(spacing: 6) {
                Button(action: { timerManager.startMicroBreak() }) {
                    Text("5s break")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Theme.Colors.iconPink)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 6)
                        .contentShape(Capsule())
                }
                .buttonStyle(HoverPillButtonStyle())
                .focusable(false)

                ForEach(["+1m", "+5m", "+15m"], id: \.self) { time in
                    Button(action: { addTime(time) }) {
                        Text(time)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(Theme.Colors.textSecondary)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .contentShape(Capsule())
                    }
                    .buttonStyle(HoverPillButtonStyle())
                    .focusable(false)
                }
            }
            .padding(.horizontal, 14)
            .padding(.bottom, 12)

            // Info Cards
            VStack(spacing: 5) {
                infoRow(icon: "flame.fill", iconColor: Theme.Colors.primary, iconBgColor: Theme.Colors.primary.opacity(0.2),
                        title: "Focus today", value: formatDuration(timerManager.totalFocusTimeToday + timerManager.currentSessionDuration))
                infoRow(icon: "bolt.fill", iconColor: Theme.Colors.iconYellow, iconBgColor: Theme.Colors.iconYellow.opacity(0.2),
                        title: "Current session", value: formatDuration(timerManager.currentSessionDuration))
                infoRow(icon: "cup.and.saucer.fill", iconColor: Theme.Colors.iconPink, iconBgColor: Theme.Colors.iconPink.opacity(0.2),
                        title: "Upcoming break", value: "Short", secondaryValue: formatDuration(timerManager.breakDuration))
                infoRow(icon: "zzz", iconColor: Theme.Colors.textSecondary, iconBgColor: Theme.Colors.iconGray.opacity(0.2),
                        title: "Snoozes", value: "\(timerManager.snoozesRemaining)")
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 10)
        }
    }

    // MARK: - Stats Tab Content
    var statsTabContent: some View {
        VStack(spacing: 10) {
            // Date header
            HStack(alignment: .firstTextBaseline) {
                Text("Today")
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(Theme.Colors.textPrimary)
                Text(todayDateString)
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.Colors.textTertiary)
                Spacer()
                // Streak badge
                let streak = timerManager.statisticsManager.getCurrentStreak()
                if streak > 0 {
                    HStack(spacing: 3) {
                        Image(systemName: "flame.fill")
                            .font(.system(size: 10))
                        Text("\(streak)d streak")
                            .font(.system(size: 10, weight: .semibold))
                    }
                    .foregroundStyle(.orange)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(.orange.opacity(0.12), in: Capsule())
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 10)

            // Daily goal ring + big number
            HStack(spacing: 16) {
                // Circular progress
                ZStack {
                    Circle()
                        .stroke(Color.primary.opacity(0.08), lineWidth: 5)
                    Circle()
                        .trim(from: 0, to: min(Double(timerManager.breaksTakenToday) / Double(max(dailyBreakGoal, 1)), 1.0))
                        .stroke(Theme.Colors.primary, style: StrokeStyle(lineWidth: 5, lineCap: .round))
                        .rotationEffect(.degrees(-90))
                    VStack(spacing: 1) {
                        Text("\(timerManager.breaksTakenToday)")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundStyle(Theme.Colors.textPrimary)
                        Text("of \(dailyBreakGoal)")
                            .font(.system(size: 9))
                            .foregroundStyle(Theme.Colors.textTertiary)
                    }
                }
                .frame(width: 64, height: 64)

                // Summary stats column
                VStack(alignment: .leading, spacing: 6) {
                    statLine(icon: "clock.fill", color: Theme.Colors.primary, label: "Focus time", value: formatDuration(timerManager.totalFocusTimeToday))
                    statLine(icon: "cup.and.saucer.fill", color: Theme.Colors.iconPink, label: "Breaks taken", value: "\(timerManager.breaksTakenToday)")
                    statLine(icon: "arrow.uturn.backward", color: .orange, label: "Skipped", value: "\(timerManager.statisticsManager.todayStats.breaksSkipped)")
                }
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 4)

            // Divider
            Rectangle().fill(Color.primary.opacity(0.06)).frame(height: 1).padding(.horizontal, 16)

            // Weekly chart
            VStack(alignment: .leading, spacing: 6) {
                Text("This Week")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Theme.Colors.textSecondary)

                let weekData = timerManager.statisticsManager.getLast7DaysBreakCounts()
                let maxCount = max(weekData.map(\.count).max() ?? 1, 1)
                HStack(alignment: .bottom, spacing: 0) {
                    ForEach(Array(weekData.enumerated()), id: \.offset) { idx, item in
                        let isToday = idx == weekData.count - 1
                        VStack(spacing: 3) {
                            Text("\(item.count)")
                                .font(.system(size: 8, weight: .medium))
                                .foregroundStyle(item.count > 0 ? Theme.Colors.textSecondary : .clear)

                            RoundedRectangle(cornerRadius: 4)
                                .fill(isToday ? Theme.Colors.primary : (item.count > 0 ? Theme.Colors.primary.opacity(0.5) : Color.primary.opacity(0.06)))
                                .frame(height: item.count > 0 ? max(8, CGFloat(item.count) / CGFloat(maxCount) * 36) : 4)

                            Text(item.day)
                                .font(.system(size: 9, weight: isToday ? .bold : .regular))
                                .foregroundStyle(isToday ? Theme.Colors.textPrimary : Theme.Colors.textTertiary)
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: 64)
            }
            .padding(.horizontal, 16)

            Spacer(minLength: 4)

            // Quit button
            HStack {
                Spacer()
                Button(action: { NSApplication.shared.terminate(nil) }) {
                    HStack(spacing: 4) {
                        Image(systemName: "power")
                            .font(.system(size: 10))
                        Text("Quit")
                            .font(.system(size: 10, weight: .medium))
                    }
                    .foregroundStyle(Color.red.opacity(0.6))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .contentShape(RoundedRectangle(cornerRadius: 6))
                }
                .buttonStyle(HoverButtonStyle())
                .focusable(false)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 8)
        }
    }

    // MARK: - Stat Line (for Stats tab)
    private func statLine(icon: String, color: Color, label: String, value: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.system(size: 10))
                .foregroundStyle(color)
                .frame(width: 14)
            Text(label)
                .font(.system(size: 11))
                .foregroundStyle(Theme.Colors.textSecondary)
            Spacer()
            Text(value)
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(Theme.Colors.textPrimary)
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
