import SwiftUI

struct Theme {
    struct Colors {
        // Primary accent color matching website (#3DFF88)
        static let primary = Color(hex: 0x3DFF88)
        static let emerald = Color(hex: 0x10B981)

        // Primary glow variants
        static let primaryGlow = primary.opacity(0.30)
        static let primaryGlowStrong = primary.opacity(0.40)
        static let primaryGlowSubtle = primary.opacity(0.15)

        // Liquid Glass Colors - near-black with white-opacity glass
        static let glassBackground = Color(hex: 0x0B0D0F).opacity(0.92)
        static let glassBorder = Color.white.opacity(0.08)
        static let glassHighlight = Color.white.opacity(0.03)

        // Background gradient matching website (#0B0D0F)
        static let bgGradient = LinearGradient(
            colors: [
                Color(hex: 0x0B0D0F),
                Color(hex: 0x0A0C0E)
            ],
            startPoint: .top,
            endPoint: .bottom
        )

        // Solid background color - near-black matching website
        static let background = Color(hex: 0x0B0D0F)

        // Card background — adapts to light/dark
        static let cardColor = Color.primary.opacity(0.04)
        static let cardBorder = Color.primary.opacity(0.08)

        // Button pill background colors — adapts to light/dark
        static let pillBackground = Color.primary.opacity(0.06)
        static let pillActiveBackground = Color.primary.opacity(0.12)

        // Accent gradient using primary green
        static let accentGradient = LinearGradient(
            colors: [primary, emerald],
            startPoint: .leading,
            endPoint: .trailing
        )

        // Text colors — adaptive system colors (follow light/dark mode)
        static let textPrimary = Color(nsColor: .labelColor)
        static let textSecondary = Color(nsColor: .secondaryLabelColor)
        static let textTertiary = Color(nsColor: .tertiaryLabelColor)
        static let textMuted = Color(nsColor: .quaternaryLabelColor)
        
        // Icon colors for info rows
        static let iconYellow = Color(hex: 0xFFB800)
        static let iconPink = Color(hex: 0xE040FB)
        static let iconGray = Color(hex: 0x8E8E93)
        
        static func statusColor(for state: TimerState) -> Color {
            switch state {
            case .working: return primary // Green when working
            case .onBreak: return Color(hex: 0x30D158) // System green for break
            case .paused: return Color(hex: 0xFF9F0A) // Orange for paused
            case .idle: return Color(hex: 0x8E8E93) // Gray for idle
            }
        }
    }
    
    struct Fonts {
        static func header(size: CGFloat = 16) -> Font {
            .system(size: size, weight: .bold, design: .rounded)
        }

        static func body(size: CGFloat = 14) -> Font {
            .system(size: size, weight: .medium)
        }

        static func timer(size: CGFloat = 52) -> Font {
            .system(size: size, weight: .bold, design: .rounded)
        }

        // Satoshi custom font helpers
        static func satoshi(size: CGFloat, weight: SatoshiWeight = .medium) -> Font {
            .custom(weight.fontName, size: size)
        }

        enum SatoshiWeight {
            case regular, medium, bold, black

            var fontName: String {
                switch self {
                case .regular: return "Satoshi-Regular"
                case .medium: return "Satoshi-Medium"
                case .bold: return "Satoshi-Bold"
                case .black: return "Satoshi-Black"
                }
            }
        }
    }
    
    struct Layout {
        static let cornerRadius: CGFloat = 24
        static let padding: CGFloat = 20
    }
}

// Reusable Styles
struct ScaleButtonStyle: ButtonStyle {
    @State private var isHovered = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : (isHovered ? 1.02 : 1))
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isHovered)
            .animation(.spring(response: 0.2, dampingFraction: 0.7), value: configuration.isPressed)
            .onHover { hovering in
                withAnimation {
                    isHovered = hovering
                }
            }
    }
}

// Pill Button Style for action buttons
struct PillButtonStyle: ButtonStyle {
    var isActive: Bool = false
    
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .background(
                Capsule()
                    .fill(isActive ? Theme.Colors.pillActiveBackground : Theme.Colors.pillBackground)
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.spring(response: 0.2, dampingFraction: 0.7), value: configuration.isPressed)
    }
}

// Primary Button Style - green fill, dark text, green glow (matches website CTA)
struct PrimaryButtonStyle: ButtonStyle {
    @State private var isHovered = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(Theme.Fonts.satoshi(size: 12, weight: .bold))
            .foregroundStyle(Color(hex: 0x0B0D0F))
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(
                Capsule()
                    .fill(Theme.Colors.primary)
            )
            .contentShape(Capsule())
            .shadow(color: Theme.Colors.primaryGlow, radius: isHovered ? 12 : 8, y: 2)
            .scaleEffect(configuration.isPressed ? 0.95 : (isHovered ? 1.03 : 1))
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: isHovered)
            .animation(.spring(response: 0.2, dampingFraction: 0.7), value: configuration.isPressed)
            .onHover { hovering in
                withAnimation {
                    isHovered = hovering
                }
            }
    }
}

// Hover Button Style - subtle background highlight on hover (for icon buttons)
struct HoverButtonStyle: ButtonStyle {
    @State private var isHovered = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(isHovered ? Color.primary.opacity(0.08) : Color.clear)
            )
            .scaleEffect(configuration.isPressed ? 0.96 : 1)
            .animation(.easeInOut(duration: 0.15), value: isHovered)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
            .onHover { hovering in
                isHovered = hovering
            }
    }
}

// Hover Pill Button Style - pill with background highlight on hover (for +1m, +5m, +15m)
struct HoverPillButtonStyle: ButtonStyle {
    @State private var isHovered = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                Capsule()
                    .fill(isHovered ? Theme.Colors.pillActiveBackground : Theme.Colors.pillBackground)
            )
            .scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.easeInOut(duration: 0.15), value: isHovered)
            .animation(.easeInOut(duration: 0.1), value: configuration.isPressed)
            .onHover { hovering in
                isHovered = hovering
            }
    }
}

// Color Hex Extension (Moved here to be shared)
extension Color {
    init(hex: UInt, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xff) / 255,
            green: Double((hex >> 08) & 0xff) / 255,
            blue: Double((hex >> 00) & 0xff) / 255,
            opacity: alpha
        )
    }
}
