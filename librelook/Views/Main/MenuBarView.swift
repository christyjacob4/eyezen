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

            if selectedTab == 0 {
                // Now Tab Content
                nowTabContent
            } else {
                // Stats Tab Content
                statsTabContent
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
            // Timer Section
            VStack(spacing: 16) {
                // Hourglass Icon
                Image(systemName: "hourglass")
                    .font(.system(size: 22, weight: .light))
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .padding(.top, 4)

                // Status Text
                Text(timerStatusText)
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.Colors.textSecondary)

                // Large Timer Display
                Text(timerManager.formattedTime)
                    .font(.system(size: 56, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(Theme.Colors.textPrimary)
                    .shadow(color: timerManager.state == .working ? Theme.Colors.primaryGlowSubtle : .clear, radius: 12)
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.spring(response: 0.4, dampingFraction: 0.8), value: timerManager.formattedTime)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 18)
            
            // State indicators
            if timerManager.state == .paused {
                HStack(spacing: 6) {
                    Image(systemName: "pause.circle.fill")
                        .font(.system(size: 12))
                        .foregroundStyle(.orange)
                    Text("Timer Paused")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.orange)
                }
                .padding(.bottom, 8)
            }

            // Estimated next break
            if timerManager.state == .working {
                Text("Next break at \(estimatedBreakTime)")
                    .font(.system(size: 11))
                    .foregroundStyle(Theme.Colors.textTertiary)
                    .padding(.bottom, 12)
            }

            // Action Buttons Row
            HStack(spacing: 8) {
                // Start break now / Skip break
                Button(action: { primaryAction() }) {
                    Text(primaryButtonText)
                }
                .buttonStyle(PrimaryButtonStyle())
                .focusable(false)

                // Micro-break
                Button(action: {
                    timerManager.startMicroBreak()
                }) {
                    Text("5s")
                        .font(Theme.Fonts.satoshi(size: 11, weight: .medium))
                        .foregroundStyle(Theme.Colors.iconPink)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 10)
                        .contentShape(Capsule())
                }
                .buttonStyle(HoverPillButtonStyle())
                .focusable(false)
                .help("Take a quick 5-second micro-break")

                // Quick time buttons
                ForEach(["+1m", "+5m", "+15m"], id: \.self) { time in
                    Button(action: { addTime(time) }) {
                        Text(time)
                            .font(Theme.Fonts.satoshi(size: 11, weight: .medium))
                            .foregroundStyle(Theme.Colors.textPrimary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 10)
                            .contentShape(Capsule())
                    }
                    .buttonStyle(HoverPillButtonStyle())
                    .focusable(false)
                }
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 18)
            
            // Info Cards
            VStack(spacing: 6) {
                // Total focus time today
                infoRow(
                    icon: "flame.fill",
                    iconColor: Theme.Colors.primary,
                    iconBgColor: Theme.Colors.primary.opacity(0.2),
                    title: "Focus today",
                    value: formatDuration(timerManager.totalFocusTimeToday + timerManager.currentSessionDuration)
                )

                // Current session
                infoRow(
                    icon: "bolt.fill",
                    iconColor: Theme.Colors.iconYellow,
                    iconBgColor: Theme.Colors.iconYellow.opacity(0.2),
                    title: "Current session",
                    value: formatDuration(timerManager.currentSessionDuration)
                )

                // Upcoming break
                infoRow(
                    icon: "cup.and.saucer.fill",
                    iconColor: Theme.Colors.iconPink,
                    iconBgColor: Theme.Colors.iconPink.opacity(0.2),
                    title: "Upcoming break",
                    value: "Short",
                    secondaryValue: formatDuration(timerManager.breakDuration)
                )

                // Snoozes available
                infoRow(
                    icon: "zzz",
                    iconColor: Theme.Colors.textSecondary,
                    iconBgColor: Theme.Colors.iconGray.opacity(0.2),
                    title: "Snoozes available",
                    value: "\(timerManager.snoozesRemaining)"
                )
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 12)
        }
    }
    
    // MARK: - Stats Tab Content
    var statsTabContent: some View {
        VStack(spacing: 12) {
            // Date header
            HStack {
                Text("Today")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.Colors.textPrimary)
                Text(todayDateString)
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.Colors.textSecondary)
                Spacer()
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)

            if timerManager.breaksTakenToday == 0 && timerManager.totalFocusTimeToday < 60 {
                // Empty state
                VStack(spacing: 10) {
                    Image(systemName: "cup.and.saucer")
                        .font(.system(size: 28))
                        .foregroundStyle(Theme.Colors.textTertiary)
                    Text("No breaks taken yet")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Theme.Colors.textSecondary)
                    Text("Start working and your stats will appear here")
                        .font(.system(size: 11))
                        .foregroundStyle(Theme.Colors.textTertiary)
                        .multilineTextAlignment(.center)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
            } else {
                // Daily goal progress
                VStack(spacing: 6) {
                    HStack {
                        Text("Daily Goal")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Theme.Colors.textSecondary)
                        Spacer()
                        Text("\(timerManager.breaksTakenToday)/\(dailyBreakGoal)")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(Theme.Colors.primary)
                    }
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(Color.primary.opacity(0.08))
                                .frame(height: 6)
                            RoundedRectangle(cornerRadius: 3)
                                .fill(Theme.Colors.primary)
                                .frame(width: min(geo.size.width * CGFloat(timerManager.breaksTakenToday) / CGFloat(max(dailyBreakGoal, 1)), geo.size.width), height: 6)
                        }
                    }
                    .frame(height: 6)
                }
                .padding(.horizontal, 20)
            }

            // Stats cards
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 10) {
                    statsCard(
                        icon: "clock.fill",
                        iconColor: Theme.Colors.primary,
                        title: "Focus time",
                        value: formatDuration(timerManager.totalFocusTimeToday)
                    )

                    statsCard(
                        icon: "cup.and.saucer.fill",
                        iconColor: Theme.Colors.iconPink,
                        title: "Breaks taken",
                        value: "\(timerManager.breaksTakenToday)"
                    )
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 4)
            
            // Weekly chart
            VStack(alignment: .leading, spacing: 8) {
                Text("This Week")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Theme.Colors.textSecondary)

                HStack(alignment: .bottom, spacing: 6) {
                    ForEach(timerManager.statisticsManager.getLast7DaysBreakCounts(), id: \.day) { item in
                        VStack(spacing: 4) {
                            RoundedRectangle(cornerRadius: 3)
                                .fill(item.count > 0 ? Theme.Colors.primary : Color.primary.opacity(0.08))
                                .frame(width: 28, height: max(4, CGFloat(item.count) * 8))
                                .frame(maxHeight: 48, alignment: .bottom)
                            Text(item.day)
                                .font(.system(size: 9))
                                .foregroundStyle(Theme.Colors.textTertiary)
                        }
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)

            Spacer()

            // Quit button
            HStack {
                Spacer()
                Button(action: { NSApplication.shared.terminate(nil) }) {
                    HStack(spacing: 5) {
                        Image(systemName: "power")
                            .font(.system(size: 11))
                        Text("Quit")
                            .font(.system(size: 11, weight: .medium))
                    }
                    .foregroundStyle(Color.red.opacity(0.7))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 5)
                    .contentShape(RoundedRectangle(cornerRadius: 6))
                }
                .buttonStyle(HoverButtonStyle())
                .focusable(false)
            }
            .padding(.horizontal, 16)
            .padding(.bottom, 12)
        }
        .frame(minHeight: 200)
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
