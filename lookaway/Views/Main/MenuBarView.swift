import SwiftUI

struct MenuBarView: View {
    @ObservedObject var timerManager: TimerManager
    @Environment(\.openWindow) var openWindow
    @Environment(\.openSettings) var openSettings
    @State private var isVisible = false
    @State private var hoveredCard: String? = nil

    var body: some View {
        VStack(spacing: 0) {
            // Header - Title and Settings
            HStack {
                HStack(spacing: 8) {
                    Image(systemName: "eye.circle.fill")
                        .font(.system(size: 16))
                        .foregroundStyle(Theme.Colors.accentGradient)
                    
                    Text("LookAway")
                        .font(Theme.Fonts.header(size: 14))
                        .foregroundStyle(Theme.Colors.textPrimary.opacity(0.9))
                }
                
                Spacer()
                
                // Settings Button
                Button(action: { bringSettingsToFront() }) {
                    Image(systemName: "gear")
                        .font(.system(size: 14))
                        .foregroundStyle(Theme.Colors.textSecondary)
                }
                .frame(width: 36, height: 36)
                .background(Theme.Colors.cardColor)
                .clipShape(RoundedRectangle(cornerRadius: 10))
                .overlay(
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(Color.white.opacity(0.15), lineWidth: 1)
                )
                .buttonStyle(ScaleButtonStyle())
                .focusable(false)
            }
            .padding(.horizontal, Theme.Layout.padding)
            .padding(.top, Theme.Layout.padding)
            .padding(.bottom, 15)

            // Main Timer Section
            VStack(spacing: 16) {
                // Status Pill - Centered above timer
                HStack(spacing: 6) {
                    Circle()
                        .fill(Theme.Colors.statusColor(for: timerManager.state))
                        .frame(width: 6, height: 6)
                        .shadow(color: Theme.Colors.statusColor(for: timerManager.state).opacity(0.5), radius: 4)
                    
                    Text(statusText)
                        .font(Theme.Fonts.body(size: 11))
                        .foregroundStyle(Theme.Colors.textSecondary)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(
                    Capsule()
                        .fill(Color.black.opacity(0.3))
                        .overlay(
                            Capsule().stroke(Color.white.opacity(0.1), lineWidth: 0.5)
                        )
                )
                
                // Timer Text
                Text(timerManager.formattedTime)
                    .font(Theme.Fonts.timer())
                    .monospacedDigit()
                    .foregroundStyle(Theme.Colors.textPrimary)
                    .contentTransition(.numericText())
                
                // Progress Bar
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.1))
                            .frame(height: 6)
                        
                        Capsule()
                            .fill(Theme.Colors.statusColor(for: timerManager.state))
                            .frame(width: geo.size.width * timerManager.progress, height: 6)
                            .shadow(color: Theme.Colors.statusColor(for: timerManager.state).opacity(0.4), radius: 6)
                            .animation(.spring(response: 0.6, dampingFraction: 0.7), value: timerManager.progress)
                    }
                }
                .frame(height: 6)
                .padding(.horizontal, 10)
                
                // Primary Controls
                HStack(spacing: 16) {
                    // Play/Pause Button - Circle
                    Button(action: toggleTimer) {
                        Image(systemName: timerManager.state == .paused ? "play.fill" : "pause.fill")
                            .font(.system(size: 20))
                            .frame(width: 50, height: 50)
                            .background(
                                Circle()
                                    .fill(Theme.Colors.statusColor(for: timerManager.state).opacity(0.2))
                                    .overlay(Circle().stroke(Theme.Colors.statusColor(for: timerManager.state).opacity(0.5), lineWidth: 1))
                            )
                            .foregroundStyle(Theme.Colors.statusColor(for: timerManager.state))
                    }
                    .buttonStyle(ScaleButtonStyle())
                    .focusable(false)
                    
                    // Secondary Action Button
                    // Show "Start Break" when working OR paused (during work session)
                    // Show "Skip" only when on break
                    if timerManager.state == .working || (timerManager.state == .paused && timerManager.totalDuration != timerManager.breakDuration) {
                        Button(action: { timerManager.startBreak() }) {
                            Label("Start Break", systemImage: "cup.and.saucer.fill")
                                .font(Theme.Fonts.body(size: 14))
                                .padding(.horizontal, 20)
                                .padding(.vertical, 14)
                                .background(Theme.Colors.cardColor)
                                .cornerRadius(25)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 25)
                                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                                )
                        }
                        .foregroundStyle(Theme.Colors.textPrimary)
                        .buttonStyle(ScaleButtonStyle())
                        .focusable(false)
                    } else if timerManager.state == .onBreak || (timerManager.state == .paused && timerManager.totalDuration == timerManager.breakDuration) {
                        // Skip button during break
                        Button(action: { timerManager.skipBreak() }) {
                            Label("Skip Break", systemImage: "forward.end.fill")
                                .font(Theme.Fonts.body(size: 14))
                                .padding(.horizontal, 20)
                                .padding(.vertical, 14)
                                .background(Theme.Colors.cardColor)
                                .cornerRadius(25)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 25)
                                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                                )
                        }
                        .foregroundStyle(Theme.Colors.textPrimary)
                        .buttonStyle(ScaleButtonStyle())
                        .focusable(false)
                    }
                }
            }
            .padding(.horizontal, 24)
            .padding(.bottom, 20)
                
                // Stats Grid
                LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                    StatCard(
                        title: "Breaks",
                        value: "\(timerManager.statisticsManager.todayStats.breaksCompleted)",
                        icon: "checkmark.circle.fill",
                        color: .green,
                        trend: nil
                    )
                    
                    StatCard(
                        title: "Rest Time",
                        value: formatDuration(timerManager.statisticsManager.todayStats.totalBreakTime),
                        icon: "clock.fill",
                        color: .blue,
                        trend: nil
                    )
                }
                .padding(.horizontal, Theme.Layout.padding)
                .padding(.bottom, Theme.Layout.padding)
                
                // Footer - Quit button only
                HStack {
                    Spacer()
                    
                    Button(action: { NSApplication.shared.terminate(nil) }) {
                        Image(systemName: "power")
                            .font(.system(size: 14))
                            .foregroundStyle(Color.red.opacity(0.8))
                    }
                    .frame(width: 36, height: 36)
                    .background(Theme.Colors.cardColor)
                    .clipShape(RoundedRectangle(cornerRadius: 10))
                    .overlay(
                        RoundedRectangle(cornerRadius: 10)
                            .stroke(Color.white.opacity(0.15), lineWidth: 1)
                    )
                    .buttonStyle(ScaleButtonStyle())
                    .focusable(false)
                }
                .padding(.horizontal, Theme.Layout.padding)
                .padding(.bottom, Theme.Layout.padding)
        }
        .frame(minWidth: 340, maxWidth: .infinity, minHeight: 450, maxHeight: .infinity)
        .background(
            Theme.Colors.bgGradient
                .edgesIgnoringSafeArea(.all)
        )
        .onAppear {
            isVisible = true
        }
        .preferredColorScheme(.dark)
    }
    
    var statusText: String {
        switch timerManager.state {
        case .working: return "Focusing"
        case .onBreak: return "On Break"
        case .paused: return "Paused"
        case .idle: return "Ready"
        }
    }
    
    func toggleTimer() {
        if timerManager.state == .paused {
            timerManager.resumeTimer()
        } else {
            timerManager.pauseTimer()
        }
    }

    func formatDuration(_ duration: TimeInterval) -> String {
        let minutes = Int(duration) / 60
        if minutes < 60 {
            return "\(minutes)m"
        } else {
            let hours = minutes / 60
            let remaining = minutes % 60
            return "\(hours)h \(remaining)m"
        }
    }
    
    func bringSettingsToFront() {
        // First, open settings using the standard method
        openSettings()
        
        // Then find the settings window and configure it to appear on current desktop
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            for window in NSApplication.shared.windows {
                // Settings window typically has "Settings" or "Preferences" in the title
                if window.title.contains("Settings") || window.title.contains("Preferences") || 
                   window.identifier?.rawValue.contains("settings") == true {
                    // Move to current space and bring to front
                    window.collectionBehavior = [.moveToActiveSpace, .managed, .fullScreenAuxiliary]
                    window.makeKeyAndOrderFront(nil)
                    NSApp.activate(ignoringOtherApps: true)
                    break
                }
            }
        }
    }
}

// Custom Visual Effect Blur for enhanced translucency - Native macOS glassmorphism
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

// Stat Card View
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
                    .font(.system(size: 14))
                    .foregroundStyle(color)
                    .frame(width: 32, height: 32)
                    .background(
                        Circle()
                            .fill(color.opacity(0.1))
                    )
                
                Spacer()
                
                if let trend = trend {
                    Text(trend)
                    .font(Theme.Fonts.body(size: 10).weight(.semibold))
                        .foregroundStyle(.green)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.green.opacity(0.1))
                        .clipShape(Capsule())
                }
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(value)
                    .font(Theme.Fonts.header(size: 20))
                    .foregroundStyle(Theme.Colors.textPrimary)
                
                Text(title)
                    .font(Theme.Fonts.body(size: 12))
                    .foregroundStyle(Theme.Colors.textTertiary)
            }
        }
        .padding(Theme.Layout.padding * 0.8)
        .background(
            RoundedRectangle(cornerRadius: Theme.Layout.cornerRadius)
                .fill(Theme.Colors.cardColor)
                .overlay(
                    RoundedRectangle(cornerRadius: Theme.Layout.cornerRadius)
                        .stroke(Color.white.opacity(0.1), lineWidth: 1)
                )
        )
    }
}
