import SwiftUI
import Cocoa

struct OnboardingView: View {
    @Binding var isPresented: Bool
    @State private var currentPage = 0
    @State private var accessibilityGranted = false
    
    private let totalPages = 4
    
    var body: some View {
        ZStack {
            // Background gradient
            Theme.Colors.bgGradient
                .edgesIgnoringSafeArea(.all)
            
            VStack(spacing: 0) {
                // Content
                TabView(selection: $currentPage) {
                    WelcomePage()
                        .tag(0)
                    
                    HowItWorksPage()
                        .tag(1)
                    
                    FeaturesPage()
                        .tag(2)
                    
                    PermissionsPage(accessibilityGranted: $accessibilityGranted)
                        .tag(3)
                }
                .tabViewStyle(.automatic)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                
                // Bottom controls
                VStack(spacing: 20) {
                    // Page Indicator
                    HStack(spacing: 10) {
                        ForEach(0..<totalPages, id: \.self) { index in
                            Capsule()
                                .fill(currentPage == index ? Color.white : Color.white.opacity(0.3))
                                .frame(width: currentPage == index ? 24 : 8, height: 8)
                                .animation(.spring(response: 0.3), value: currentPage)
                        }
                    }
                    
                    // Navigation buttons
                    HStack(spacing: 16) {
                        if currentPage > 0 {
                            Button(action: {
                                withAnimation(.spring(response: 0.4)) {
                                    currentPage -= 1
                                }
                            }) {
                                Text("Back")
                                    .font(.system(size: 14, weight: .medium))
                                    .foregroundStyle(Theme.Colors.textSecondary)
                                    .padding(.horizontal, 24)
                                    .padding(.vertical, 12)
                                    .background(Theme.Colors.cardColor)
                                    .clipShape(Capsule())
                                    .overlay(
                                        Capsule()
                                            .stroke(Color.white.opacity(0.1), lineWidth: 1)
                                    )
                            }
                            .buttonStyle(ScaleButtonStyle())
                        }
                        
                        Button(action: {
                            if currentPage < totalPages - 1 {
                                withAnimation(.spring(response: 0.4)) {
                                    currentPage += 1
                                }
                            } else {
                                isPresented = false
                            }
                        }) {
                            Text(currentPage < totalPages - 1 ? "Continue" : "Get Started")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 32)
                                .padding(.vertical, 12)
                                .background(
                                    LinearGradient(
                                        colors: [Color(hex: 0x5E5CE6), Color(hex: 0x7B6CF6)],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .clipShape(Capsule())
                                .shadow(color: Color(hex: 0x5E5CE6).opacity(0.4), radius: 8, y: 4)
                        }
                        .buttonStyle(ScaleButtonStyle())
                    }
                }
                .padding(.bottom, 40)
            }
        }
        .frame(width: 600, height: 500)
        .preferredColorScheme(.dark)
        .onAppear {
            checkAccessibilityPermission()
        }
    }
    
    private func checkAccessibilityPermission() {
        accessibilityGranted = AXIsProcessTrusted()
    }
}

// MARK: - Page Views

struct WelcomePage: View {
    @State private var animate = false
    
    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            
            // Animated icon
            ZStack {
                Circle()
                    .fill(
                        RadialGradient(
                            colors: [Color(hex: 0x5E5CE6).opacity(0.3), .clear],
                            center: .center,
                            startRadius: 0,
                            endRadius: 80
                        )
                    )
                    .frame(width: 160, height: 160)
                    .scaleEffect(animate ? 1.1 : 0.9)
                    .animation(.easeInOut(duration: 2).repeatForever(autoreverses: true), value: animate)
                
                Image(systemName: "eyes")
                    .font(.system(size: 64))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [Color(hex: 0x5E5CE6), Color(hex: 0x30D158)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }
            
            Text("Welcome to Librelook")
                .font(.system(size: 32, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.Colors.textPrimary)
            
            Text("Your personal eye wellness companion.\nReduce eye strain with smart break reminders.")
                .font(.system(size: 16))
                .foregroundStyle(Theme.Colors.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
            
            Spacer()
        }
        .padding(.horizontal, 48)
        .onAppear { animate = true }
    }
}

struct HowItWorksPage: View {
    var body: some View {
        VStack(spacing: 32) {
            Spacer()
            
            Text("How It Works")
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.Colors.textPrimary)
            
            VStack(spacing: 20) {
                OnboardingFeatureRow(
                    icon: "clock.fill",
                    color: Color(hex: 0x5E5CE6),
                    title: "Work Timer",
                    description: "Focus for 20 minutes"
                )
                
                Image(systemName: "arrow.down")
                    .font(.system(size: 20))
                    .foregroundStyle(Theme.Colors.textTertiary)
                
                OnboardingFeatureRow(
                    icon: "bell.fill",
                    color: Color(hex: 0xFF9F0A),
                    title: "Gentle Reminder",
                    description: "Get notified before break"
                )
                
                Image(systemName: "arrow.down")
                    .font(.system(size: 20))
                    .foregroundStyle(Theme.Colors.textTertiary)
                
                OnboardingFeatureRow(
                    icon: "eye.fill",
                    color: Color(hex: 0x30D158),
                    title: "Take a Break",
                    description: "Look away for 20 seconds"
                )
            }
            .padding(.horizontal, 32)
            
            Spacer()
        }
        .padding(.horizontal, 48)
    }
}

struct FeaturesPage: View {
    let features = [
        ("pause.circle.fill", "Smart Pause", "Auto-pauses during meetings, videos, and games"),
        ("music.note", "Media Control", "Pauses your music during breaks"),
        ("chart.bar.fill", "Statistics", "Track your eye care habits"),
        ("keyboard.fill", "Shortcuts", "Control with keyboard shortcuts")
    ]
    
    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            
            Text("Packed with Features")
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.Colors.textPrimary)
            
            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 16) {
                ForEach(features, id: \.1) { icon, title, description in
                    FeatureCard(icon: icon, title: title, description: description)
                }
            }
            .padding(.horizontal, 24)
            
            Spacer()
        }
        .padding(.horizontal, 24)
    }
}

struct FeatureCard: View {
    let icon: String
    let title: String
    let description: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.system(size: 24))
                .foregroundStyle(Color(hex: 0x5E5CE6))
            
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Theme.Colors.textPrimary)
            
            Text(description)
                .font(.system(size: 12))
                .foregroundStyle(Theme.Colors.textSecondary)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(Theme.Colors.cardColor)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
    }
}

struct PermissionsPage: View {
    @Binding var accessibilityGranted: Bool
    
    var body: some View {
        VStack(spacing: 24) {
            Spacer()
            
            // Icon
            ZStack {
                Circle()
                    .fill(accessibilityGranted ? Color(hex: 0x30D158).opacity(0.2) : Color(hex: 0xFF9F0A).opacity(0.2))
                    .frame(width: 100, height: 100)
                
                Image(systemName: accessibilityGranted ? "checkmark.shield.fill" : "hand.raised.fill")
                    .font(.system(size: 48))
                    .foregroundStyle(accessibilityGranted ? Color(hex: 0x30D158) : Color(hex: 0xFF9F0A))
            }
            
            Text("Accessibility Permission")
                .font(.system(size: 28, weight: .bold, design: .rounded))
                .foregroundStyle(Theme.Colors.textPrimary)
            
            Text("Librelook needs accessibility access to:\n• Pause your media during breaks\n• Detect when you're in fullscreen apps")
                .font(.system(size: 14))
                .foregroundStyle(Theme.Colors.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(4)
            
            if accessibilityGranted {
                HStack(spacing: 8) {
                    Image(systemName: "checkmark.circle.fill")
                        .foregroundStyle(Color(hex: 0x30D158))
                    Text("Permission Granted")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(Color(hex: 0x30D158))
                }
                .padding(.vertical, 12)
                .padding(.horizontal, 24)
                .background(Color(hex: 0x30D158).opacity(0.15))
                .clipShape(Capsule())
            } else {
                Button(action: openAccessibilitySettings) {
                    HStack(spacing: 8) {
                        Image(systemName: "gearshape.fill")
                        Text("Open System Settings")
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(.white)
                    .padding(.vertical, 12)
                    .padding(.horizontal, 24)
                    .background(Color(hex: 0xFF9F0A))
                    .clipShape(Capsule())
                }
                .buttonStyle(ScaleButtonStyle())
                
                Text("You can also do this later in System Settings")
                    .font(.system(size: 12))
                    .foregroundStyle(Theme.Colors.textTertiary)
            }
            
            Spacer()
        }
        .padding(.horizontal, 48)
        .onAppear {
            // Check permission status periodically
            Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { timer in
                accessibilityGranted = AXIsProcessTrusted()
                if accessibilityGranted {
                    timer.invalidate()
                }
            }
        }
    }
    
    private func openAccessibilitySettings() {
        // Request accessibility permission (this will prompt if not already trusted)
        let options = [kAXTrustedCheckOptionPrompt.takeRetainedValue() as String: true]
        AXIsProcessTrustedWithOptions(options as CFDictionary)
    }
}

struct OnboardingFeatureRow: View {
    let icon: String
    let color: Color
    let title: String
    let description: String
    
    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 24))
                .foregroundStyle(color)
                .frame(width: 50, height: 50)
                .background(color.opacity(0.2))
                .clipShape(Circle())
            
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(Theme.Colors.textPrimary)
                
                Text(description)
                    .font(.system(size: 13))
                    .foregroundStyle(Theme.Colors.textSecondary)
            }
            
            Spacer()
        }
        .padding(16)
        .background(Theme.Colors.cardColor)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .overlay(
            RoundedRectangle(cornerRadius: 12)
                .stroke(Color.white.opacity(0.1), lineWidth: 1)
        )
    }
}
