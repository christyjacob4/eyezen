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
    @AppStorage(StorageKeys.strictModeEnabled) private var strictMode = false
    @AppStorage(StorageKeys.reduceMotion) private var reduceMotion = false

    @State private var appeared = false
    @State private var delayHovered = false
    @State private var skipHovered = false

    var body: some View {
        ZStack {
            breakBackground.ignoresSafeArea()

            VStack(spacing: 0) {
                // Top bar — time and break counter
                HStack {
                    Text(currentTimeString)
                        .font(.system(size: 13, weight: .medium, design: .monospaced))
                        .foregroundStyle(.white.opacity(0.3))
                    Spacer()
                    Text("Break #\(timerManager.breaksTakenToday + 1)")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(.white.opacity(0.3))
                }
                .padding(.horizontal, 48)
                .padding(.top, 36)

                Spacer()

                // Center — large flip timer (same style as menubar)
                Text(timerManager.formattedTime)
                    .font(.system(size: 96, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .shadow(color: Theme.Colors.primary.opacity(0.3), radius: 20)
                    .contentTransition(.numericText(countsDown: true))
                    .animation(.spring(response: 0.4, dampingFraction: 0.8), value: timerManager.formattedTime)

                Spacer()

                // Bottom — actions
                HStack(spacing: 14) {
                    Button(action: { timerManager.delayBreak(by: 60) }) {
                        HStack(spacing: 6) {
                            Image(systemName: "plus")
                                .font(.system(size: 12, weight: .semibold))
                            Text("1 min")
                                .font(.system(size: 14, weight: .medium))
                        }
                        .foregroundStyle(.white.opacity(delayHovered ? 0.95 : 0.7))
                        .padding(.horizontal, 24)
                        .padding(.vertical, 12)
                        .background(.ultraThinMaterial, in: Capsule())
                        .overlay(Capsule().strokeBorder(.white.opacity(delayHovered ? 0.15 : 0.06), lineWidth: 1))
                        .scaleEffect(delayHovered ? 1.04 : 1.0)
                    }
                    .buttonStyle(.plain)
                    .onHover { h in withAnimation(.easeOut(duration: 0.2)) { delayHovered = h } }

                    if !strictMode {
                        Button(action: { timerManager.skipBreak() }) {
                            HStack(spacing: 6) {
                                Text("Skip")
                                    .font(.system(size: 14, weight: .semibold))
                                Image(systemName: "arrow.right")
                                    .font(.system(size: 12, weight: .semibold))
                            }
                            .foregroundStyle(Color(hex: 0x0B0D0F))
                            .padding(.horizontal, 28)
                            .padding(.vertical, 12)
                            .background(Theme.Colors.primary, in: Capsule())
                            .shadow(color: Theme.Colors.primary.opacity(skipHovered ? 0.5 : 0.25), radius: skipHovered ? 20 : 12, y: 4)
                            .scaleEffect(skipHovered ? 1.04 : 1.0)
                        }
                        .buttonStyle(.plain)
                        .onHover { h in withAnimation(.easeOut(duration: 0.2)) { skipHovered = h } }
                    }
                }
                .padding(.bottom, 56)
            }
        }
        .opacity(appeared ? 1 : 0)
        .preferredColorScheme(.dark)
        .onAppear {
            withAnimation(reduceMotion ? nil : .easeOut(duration: 1.0)) {
                appeared = true
            }
        }
    }

    // MARK: - Helpers

    private var currentTimeString: String {
        let f = DateFormatter()
        f.dateFormat = "h:mm a"
        return f.string(from: Date())
    }

    // MARK: - Background

    @ViewBuilder
    private var breakBackground: some View {
        let type = BreakBackgroundType(rawValue: backgroundType) ?? .gradient

        switch type {
        case .gradient:
            ZStack {
                Color.black
                LinearGradient(colors: gradientColors, startPoint: .topLeading, endPoint: .bottomTrailing)
                    .opacity(0.5)
            }
        case .solidColor:
            ZStack {
                Color.black
                colorFromString(backgroundColor).opacity(backgroundOpacity)
            }
        case .image:
            if let imagePath = UserDefaults.standard.string(forKey: StorageKeys.breakBackgroundImagePath),
               let nsImage = NSImage(contentsOfFile: imagePath) {
                ZStack {
                    Color.black
                    Image(nsImage: nsImage).resizable().aspectRatio(contentMode: .fill).opacity(backgroundOpacity)
                }
            } else {
                ZStack {
                    Color.black
                    LinearGradient(colors: [Theme.Colors.primary, Theme.Colors.emerald], startPoint: .topLeading, endPoint: .bottomTrailing)
                        .opacity(0.5)
                }
            }
        }
    }

    private var gradientColors: [Color] {
        switch backgroundColor {
        case "aurora", "blue", "green": return [Theme.Colors.primary, Theme.Colors.emerald]
        case "ocean": return [.blue, .cyan]
        case "sunset", "orange": return [.orange, .pink]
        case "twilight", "purple": return [.purple, .indigo]
        case "rose": return [.pink, .red]
        case "midnight": return [Color(hex: 0x191970), Color(hex: 0x000033)]
        case "ember": return [.red, .orange]
        case "forest": return [Color(hex: 0x228B22), Theme.Colors.emerald]
        default: return [Theme.Colors.primary.opacity(0.6), Theme.Colors.emerald.opacity(0.4)]
        }
    }

    private func colorFromString(_ colorName: String) -> Color {
        if colorName.hasPrefix("hex:") {
            let hex = String(colorName.dropFirst(4))
            if let value = UInt(hex, radix: 16) { return Color(hex: value) }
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
