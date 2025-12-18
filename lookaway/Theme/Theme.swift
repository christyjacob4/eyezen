import SwiftUI

struct Theme {
    struct Colors {
        // Primary accent color matching website (#3DFF88)
        static let primary = Color(hex: 0x3DFF88)
        
        // Background gradient matching website (#0B0D0F)
        static let bgGradient = LinearGradient(
            colors: [
                Color(hex: 0x0B0D0F),
                Color(hex: 0x0B0D0F).opacity(0.95)
            ],
            startPoint: .top,
            endPoint: .bottom
        )
        
        // Solid background color
        static let background = Color(hex: 0x0B0D0F)
        
        // Card background with subtle transparency
        static let cardColor = Color.white.opacity(0.03)
        static let cardBorder = Color.white.opacity(0.05)
        
        // Accent gradient using primary green
        static let accentGradient = LinearGradient(
            colors: [primary, Color(hex: 0x2CE5A0)], 
            startPoint: .leading, 
            endPoint: .trailing
        )
        
        // Text colors matching website (#EDEFF2)
        static let textPrimary = Color(hex: 0xEDEFF2)
        static let textSecondary = Color(hex: 0xEDEFF2).opacity(0.6)
        static let textTertiary = Color(hex: 0xEDEFF2).opacity(0.4)
        static let textMuted = Color(hex: 0xEDEFF2).opacity(0.3)
        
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
    }
    
    struct Layout {
        static let cornerRadius: CGFloat = 20
        static let padding: CGFloat = 20
    }
}

// Reusable Styles
struct ScaleButtonStyle: ButtonStyle {
    @State private var isHovered = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .scaleEffect(configuration.isPressed ? 0.95 : (isHovered ? 1.05 : 1))
            .animation(.spring(response: 0.3, dampingFraction: 0.6), value: isHovered)
            .animation(.spring(response: 0.2, dampingFraction: 0.6), value: configuration.isPressed)
            .onHover { hovering in
                withAnimation {
                    isHovered = hovering
                }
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
