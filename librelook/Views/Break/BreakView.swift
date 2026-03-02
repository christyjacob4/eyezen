import SwiftUI

enum BreakBackgroundType: String, CaseIterable {
    case gradient = "Gradient"
    case solidColor = "Solid Color"
    case image = "Custom Image"

    var id: String { rawValue }
}

private let wellnessQuotes: [String] = [
    "Rest your eyes for a moment.",
    "Look at something 20 feet away.",
    "Blink slowly a few times.",
    "Roll your shoulders back gently.",
    "Take a deep breath in... and out.",
    "Stretch your neck side to side.",
    "Relax your jaw and unclench.",
    "Stand up and stretch if you can.",
    "Give your eyes a well-deserved rest.",
    "Focus on a distant object for a moment.",
    "Close your eyes and breathe deeply.",
    "Wiggle your fingers and toes.",
    "Drop your shoulders away from your ears.",
    "Let your eyes rest on something green.",
    "Hydrate! Take a sip of water.",
]

struct BreakView: View {
    @ObservedObject var timerManager: TimerManager
    @AppStorage(StorageKeys.breakBackgroundType) private var backgroundType: String = BreakBackgroundType.gradient.rawValue
    @AppStorage(StorageKeys.breakBackgroundColor) private var backgroundColor: String = "blue"
    @AppStorage(StorageKeys.breakBackgroundOpacity) private var backgroundOpacity: Double = 0.8
    @AppStorage(StorageKeys.strictModeEnabled) private var strictMode = false
    @AppStorage(StorageKeys.customBreakMessage) private var customBreakMessage: String = ""
    @AppStorage(StorageKeys.reduceMotion) private var reduceMotion = false

    @State private var fadeIn = false
    @State private var currentQuote: String
    @State private var breatheIn = false

    init(timerManager: TimerManager) {
        self.timerManager = timerManager
        _currentQuote = State(initialValue: wellnessQuotes.randomElement() ?? "Rest your eyes for a moment.")
    }

    private var displayMessage: String {
        customBreakMessage.isEmpty ? currentQuote : customBreakMessage
    }

    var body: some View {
        ZStack {
            // Background
            breakBackground
                .ignoresSafeArea()

            VStack(spacing: 0) {
                // Top bar: clock + break count
                HStack {
                    Text(currentTimeString)
                        .font(.system(size: 14, weight: .medium, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.5))

                    Spacer()

                    Text("Break #\(timerManager.breaksTakenToday + 1) today")
                        .font(.system(size: 14, weight: .medium))
                        .foregroundStyle(.white.opacity(0.5))
                }
                .padding(.horizontal, 40)
                .padding(.top, 30)

                Spacer()

                // Icon with glow + pulse
                Image(systemName: "eyes")
                    .font(.system(size: 80))
                    .foregroundStyle(Theme.Colors.primary)
                    .shadow(color: Theme.Colors.primary.opacity(0.5), radius: 20)
                    .scaleEffect(reduceMotion ? 1.0 : (breatheIn ? 1.05 : 1.0))
                    .animation(
                        reduceMotion ? nil : .easeInOut(duration: 3).repeatForever(autoreverses: true),
                        value: breatheIn
                    )

                Spacer().frame(height: 24)

                // Title
                Text("Look Away")
                    .font(Theme.Fonts.header(size: 48))
                    .foregroundStyle(Theme.Colors.textPrimary)

                Spacer().frame(height: 12)

                // Wellness message
                Text(displayMessage)
                    .font(Theme.Fonts.body(size: 24))
                    .foregroundStyle(Theme.Colors.textSecondary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: 500)

                Spacer().frame(height: 32)

                // Progress ring + Timer
                ZStack {
                    // Progress ring
                    Circle()
                        .stroke(.white.opacity(0.1), lineWidth: 4)
                        .frame(width: 180, height: 180)

                    Circle()
                        .trim(from: 0, to: timerManager.progress)
                        .stroke(Theme.Colors.primary, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                        .frame(width: 180, height: 180)
                        .rotationEffect(.degrees(-90))
                        .animation(reduceMotion ? nil : .linear(duration: 1), value: timerManager.progress)

                    Text(timerManager.formattedTime)
                        .font(.system(size: 64, weight: .thin, design: .monospaced))
                        .foregroundStyle(Theme.Colors.primary)
                        .contentTransition(.numericText())
                }

                Spacer().frame(height: 16)

                // Breathing guide
                Text(breatheIn ? "Breathe in..." : "Breathe out...")
                    .font(.system(size: 16, weight: .medium))
                    .foregroundStyle(.white.opacity(0.35))
                    .animation(reduceMotion ? nil : .easeInOut(duration: 3), value: breatheIn)

                Spacer()

                // Snoozes remaining
                if timerManager.snoozesRemaining > 0 {
                    Text("\(timerManager.snoozesRemaining) snooze\(timerManager.snoozesRemaining == 1 ? "" : "s") remaining")
                        .font(.system(size: 13))
                        .foregroundStyle(.white.opacity(0.4))
                        .padding(.bottom, 8)
                }

                // Actions
                HStack(spacing: 30) {
                    Button(action: {
                        timerManager.delayBreak(by: 60)
                    }) {
                        VStack {
                            Image(systemName: "goforward.60")
                                .font(.title)
                            Text("+1 Min")
                                .font(.caption)
                        }
                        .frame(width: 80, height: 80)
                        .background(.ultraThinMaterial)
                        .clipShape(Circle())
                    }
                    .buttonStyle(.plain)

                    if !strictMode {
                        Button(action: {
                            timerManager.skipBreak()
                        }) {
                            VStack {
                                Image(systemName: "play.fill")
                                    .font(.title)
                                Text("Skip")
                                    .font(.caption)
                            }
                            .frame(width: 80, height: 80)
                            .background(Theme.Colors.primary)
                            .foregroundStyle(Color(hex: 0x0B0D0F))
                            .clipShape(Circle())
                            .shadow(color: Theme.Colors.primaryGlow, radius: 12, y: 2)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.bottom, 12)

                // Keyboard shortcut hints
                HStack(spacing: 20) {
                    Label("Skip", systemImage: "command")
                        .font(.system(size: 11))
                    Text("\u{21E7}S")
                        .font(.system(size: 11, design: .monospaced))
                    Text("  ")
                    Label("Delay", systemImage: "command")
                        .font(.system(size: 11))
                    Text("\u{21E7}D")
                        .font(.system(size: 11, design: .monospaced))
                }
                .foregroundStyle(.white.opacity(0.25))
                .padding(.bottom, 30)
            }
        }
        .opacity(fadeIn ? 1 : 0)
        .preferredColorScheme(.dark)
        .onAppear {
            if reduceMotion {
                fadeIn = true
            } else {
                withAnimation(.easeIn(duration: 0.8)) {
                    fadeIn = true
                }
            }
            breatheIn = true
        }
    }

    private var currentTimeString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        return formatter.string(from: Date())
    }

    @ViewBuilder
    private var breakBackground: some View {
        let type = BreakBackgroundType(rawValue: backgroundType) ?? .gradient

        switch type {
        case .gradient:
            ZStack {
                Color.black
                LinearGradient(
                    colors: gradientColors,
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
                .opacity(0.5)
            }
        case .solidColor:
            ZStack {
                Color.black
                colorFromString(backgroundColor)
                    .opacity(backgroundOpacity)
            }
        case .image:
            if let imagePath = UserDefaults.standard.string(forKey: StorageKeys.breakBackgroundImagePath),
               let nsImage = NSImage(contentsOfFile: imagePath) {
                ZStack {
                    Color.black
                    Image(nsImage: nsImage)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .opacity(backgroundOpacity)
                }
            } else {
                ZStack {
                    Color.black
                    LinearGradient(
                        colors: [Theme.Colors.primary, Theme.Colors.emerald],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                    .opacity(0.5)
                }
            }
        }
    }

    private var gradientColors: [Color] {
        switch backgroundColor {
        case "aurora", "blue", "green":
            return [Theme.Colors.primary, Theme.Colors.emerald]
        case "ocean":
            return [.blue, .cyan]
        case "sunset", "orange":
            return [.orange, .pink]
        case "twilight", "purple":
            return [.purple, .indigo]
        case "rose":
            return [.pink, .red]
        case "midnight":
            return [Color(hex: 0x191970), Color(hex: 0x000033)]
        case "ember":
            return [.red, .orange]
        case "forest":
            return [Color(hex: 0x228B22), Theme.Colors.emerald]
        default:
            return [Theme.Colors.primary.opacity(0.6), Theme.Colors.emerald.opacity(0.4)]
        }
    }

    private func colorFromString(_ colorName: String) -> Color {
        if colorName.hasPrefix("hex:") {
            let hex = String(colorName.dropFirst(4))
            if let value = UInt(hex, radix: 16) {
                return Color(hex: value)
            }
            return .blue
        }
        switch colorName {
        case "blue": return .blue
        case "cyan": return .cyan
        case "teal": return .teal
        case "green": return .green
        case "mint": return .mint
        case "yellow": return .yellow
        case "orange": return .orange
        case "red": return .red
        case "pink": return .pink
        case "purple": return .purple
        case "indigo": return .indigo
        case "gray": return .gray
        case "black": return .black
        default: return .blue
        }
    }
}
