import SwiftUI

enum BreakBackgroundType: String, CaseIterable {
    case gradient = "Gradient"
    case solidColor = "Solid Color"
    case image = "Custom Image"

    var id: String { rawValue }
}

struct BreakView: View {
    @ObservedObject var timerManager: TimerManager
    @AppStorage(StorageKeys.breakBackgroundType) private var backgroundType: String = BreakBackgroundType.gradient.rawValue
    @AppStorage(StorageKeys.breakBackgroundColor) private var backgroundColor: String = "blue"
    @AppStorage(StorageKeys.breakBackgroundOpacity) private var backgroundOpacity: Double = 0.8

    var body: some View {
        ZStack {
            // Background
            breakBackground
                .ignoresSafeArea()
            
            VStack(spacing: 40) {
                Spacer()
                
                // Icon with glow effect
                Image(systemName: "eyes")
                    .font(.system(size: 80))
                    .foregroundStyle(Theme.Colors.primary)
                    .shadow(color: Theme.Colors.primary.opacity(0.5), radius: 20)
                    .symbolEffect(.bounce, value: timerManager.timeRemaining)
                
                // Message
                Text("Look Away")
                    .font(Theme.Fonts.header(size: 48))
                    .foregroundStyle(Theme.Colors.textPrimary)
                
                Text("Rest your eyes for a moment.")
                    .font(Theme.Fonts.body(size: 28))
                    .foregroundStyle(Theme.Colors.textSecondary)
                
                // Timer
                Text(timerManager.formattedTime)
                    .font(.system(size: 96, weight: .thin, design: .monospaced))
                    .foregroundStyle(Theme.Colors.primary)
                    .contentTransition(.numericText())
                
                Spacer()
                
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
                        .background(.white)
                        .foregroundStyle(.black)
                        .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.bottom, 60)
            }
        }
        .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private var breakBackground: some View {
        let type = BreakBackgroundType(rawValue: backgroundType) ?? .gradient

        switch type {
        case .gradient:
            ZStack {
                // Fully opaque base layer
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
                // Ensure there's always an opaque base
                Color.black
                colorFromString(backgroundColor)
                    .opacity(backgroundOpacity)
            }
        case .image:
            if let imagePath = UserDefaults.standard.string(forKey: StorageKeys.breakBackgroundImagePath),
               let nsImage = NSImage(contentsOfFile: imagePath) {
                ZStack {
                    // Fully opaque base layer
                    Color.black
                    Image(nsImage: nsImage)
                        .resizable()
                        .aspectRatio(contentMode: .fill)
                        .opacity(backgroundOpacity)
                }
            } else {
                // Fallback to gradient if image not found
                ZStack {
                    Color.black
                    LinearGradient(
                        colors: [.blue, .purple],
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
        case "blue":
            return [.blue, .purple]
        case "green":
            return [Theme.Colors.primary, Color(hex: 0x2CE5A0)] // Theme green gradient
        case "orange":
            return [.orange, .pink]
        case "purple":
            return [.purple, .indigo]
        default:
            return [Theme.Colors.primary.opacity(0.6), Color(hex: 0x2CE5A0).opacity(0.4)] // Default to theme green
        }
    }

    private func colorFromString(_ colorName: String) -> Color {
        switch colorName {
        case "blue": return .blue
        case "green": return .green
        case "orange": return .orange
        case "purple": return .purple
        case "red": return .red
        case "black": return .black
        default: return .blue
        }
    }
}
