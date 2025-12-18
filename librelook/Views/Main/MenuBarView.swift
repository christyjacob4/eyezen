import SwiftUI

struct MenuBarView: View {
    @ObservedObject var timerManager: TimerManager
    @Environment(\.openWindow) var openWindow
    @Environment(\.openSettings) var openSettings
    @State private var isVisible = false

    var body: some View {
        VStack(spacing: 0) {
            // Header
            HStack(alignment: .center) {
                // App Logo and Name
                HStack(spacing: 10) {
                    Image(systemName: "eyes")
                        .font(.system(size: 22))
                        .foregroundStyle(Theme.Colors.primary)
                        .shadow(color: Theme.Colors.primary.opacity(0.4), radius: 8)
                    
                    Text("Librelook")
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(Theme.Colors.textPrimary)
                }
                
                Spacer()
                
                // Settings Button - with text like reference image
                Button(action: { bringSettingsToFront() }) {
                    HStack(spacing: 6) {
                        Image(systemName: "gearshape")
                            .font(.system(size: 13))
                        Text("Settings")
                            .font(.system(size: 13))
                    }
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.white.opacity(0.0001)) // Invisible but captures clicks
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(ScaleButtonStyle())
                .focusable(false)
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 16)
            
            // Divider
            Rectangle()
                .fill(Color.white.opacity(0.08))
                .frame(height: 1)
                .padding(.horizontal, 20)
            
            // Timer Section
            VStack(spacing: 20) {
                // Status Badge
                HStack(spacing: 8) {
                    Circle()
                        .fill(Theme.Colors.statusColor(for: timerManager.state))
                        .frame(width: 8, height: 8)
                        .shadow(color: Theme.Colors.statusColor(for: timerManager.state).opacity(0.6), radius: 4)
                    
                    Text(statusText)
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Theme.Colors.textSecondary)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(
                    Capsule()
                        .fill(Color.white.opacity(0.06))
                        .overlay(
                            Capsule().stroke(Color.white.opacity(0.1), lineWidth: 1)
                        )
                )
                .padding(.top, 24)
                
                // Timer Display with Logo - Flip clock style
                HStack(spacing: 16) {
                    // Small logo icon
                    Image(systemName: "eyes")
                        .font(.system(size: 28))
                        .foregroundStyle(Theme.Colors.primary)
                        .shadow(color: Theme.Colors.primary.opacity(0.3), radius: 6)
                    
                    // Timer with flip animation
                    Text(timerManager.formattedTime)
                        .font(.system(size: 64, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(Theme.Colors.textPrimary)
                        .contentTransition(.numericText(countsDown: true))
                        .animation(.spring(response: 0.4, dampingFraction: 0.8), value: timerManager.formattedTime)
                }
                
                // Progress Bar
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.white.opacity(0.1))
                            .frame(height: 6)
                        
                        Capsule()
                            .fill(Theme.Colors.statusColor(for: timerManager.state))
                            .frame(width: max(6, geo.size.width * timerManager.progress), height: 6)
                            .shadow(color: Theme.Colors.statusColor(for: timerManager.state).opacity(0.5), radius: 8)
                            .animation(.spring(response: 0.5, dampingFraction: 0.8), value: timerManager.progress)
                    }
                }
                .frame(height: 6)
                .padding(.horizontal, 40)
                
                // Action Buttons
                HStack(spacing: 12) {
                    // Play/Pause Button
                    Button(action: toggleTimer) {
                        Image(systemName: timerManager.state == .paused ? "play.fill" : "pause.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(Theme.Colors.statusColor(for: timerManager.state))
                            .frame(width: 56, height: 56)
                            .background(
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(Theme.Colors.statusColor(for: timerManager.state).opacity(0.15))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16)
                                            .stroke(Theme.Colors.statusColor(for: timerManager.state).opacity(0.3), lineWidth: 1)
                                    )
                            )
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(ScaleButtonStyle())
                    .focusable(false)
                    
                    // Secondary Action Button
                    if timerManager.state == .working || (timerManager.state == .paused && timerManager.totalDuration != timerManager.breakDuration) {
                        Button(action: { timerManager.startBreak() }) {
                            HStack(spacing: 8) {
                                Image(systemName: "cup.and.saucer.fill")
                                    .font(.system(size: 14))
                                Text("Start Break")
                                    .font(.system(size: 14, weight: .medium))
                            }
                            .foregroundStyle(Theme.Colors.textPrimary)
                            .padding(.horizontal, 24)
                            .frame(height: 56)
                            .background(
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(Theme.Colors.cardColor)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16)
                                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                                    )
                            )
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(ScaleButtonStyle())
                        .focusable(false)
                    } else if timerManager.state == .onBreak || (timerManager.state == .paused && timerManager.totalDuration == timerManager.breakDuration) {
                        Button(action: { timerManager.skipBreak() }) {
                            HStack(spacing: 8) {
                                Image(systemName: "forward.end.fill")
                                    .font(.system(size: 14))
                                Text("Skip Break")
                                    .font(.system(size: 14, weight: .medium))
                            }
                            .foregroundStyle(Theme.Colors.textPrimary)
                            .padding(.horizontal, 24)
                            .frame(height: 56)
                            .background(
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(Theme.Colors.cardColor)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 16)
                                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                                    )
                            )
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(ScaleButtonStyle())
                        .focusable(false)
                    }
                }
                .padding(.top, 8)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
            
            // Divider before footer
            Rectangle()
                .fill(Color.white.opacity(0.08))
                .frame(height: 1)
                .padding(.horizontal, 20)
                .padding(.bottom, 12)
            
            // Footer
            HStack {
                Spacer()
                
                Button(action: { NSApplication.shared.terminate(nil) }) {
                    HStack(spacing: 6) {
                        Image(systemName: "power")
                            .font(.system(size: 12))
                        Text("Quit")
                            .font(.system(size: 12))
                    }
                    .foregroundStyle(Color.red.opacity(0.7))
                    .padding(.horizontal, 12)
                    .padding(.vertical, 8)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color.white.opacity(0.0001)) // Invisible but captures clicks
                    )
                    .contentShape(Rectangle())
                }
                .buttonStyle(ScaleButtonStyle())
                .focusable(false)
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 16)
        }
        .frame(width: 400)
        .background(
            RoundedRectangle(cornerRadius: 20)
                .fill(Theme.Colors.background)
                .overlay(
                    RoundedRectangle(cornerRadius: 20)
                        .stroke(Theme.Colors.cardBorder, lineWidth: 1)
                )
        )
        .scaleEffect(isVisible ? 1 : 0.95)
        .opacity(isVisible ? 1 : 0)
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: isVisible)
        .onAppear {
            withAnimation {
                isVisible = true
            }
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
        openSettings()
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            for window in NSApplication.shared.windows {
                if window.title.contains("Settings") || window.title.contains("Preferences") || 
                   window.identifier?.rawValue.contains("settings") == true {
                    window.collectionBehavior = [.moveToActiveSpace, .managed, .fullScreenAuxiliary]
                    window.makeKeyAndOrderFront(nil)
                    NSApp.activate(ignoringOtherApps: true)
                    break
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
            RoundedRectangle(cornerRadius: 14)
                .fill(Theme.Colors.cardColor)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(Color.white.opacity(0.08), lineWidth: 1)
                )
        )
    }
}
