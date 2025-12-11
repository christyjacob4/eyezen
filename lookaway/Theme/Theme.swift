import SwiftUI

struct Theme {
    struct Colors {
        static let bgGradient = LinearGradient(
            colors: [Color(nsColor: NSColor(white: 0.12, alpha: 1)), Color(nsColor: NSColor(white: 0.08, alpha: 1))],
            startPoint: .top,
            endPoint: .bottom
        )
        
        static let cardColor = Color(nsColor: NSColor(white: 0.18, alpha: 0.4))
        
        static let accentGradient = LinearGradient(
            colors: [.blue, .purple], 
            startPoint: .leading, 
            endPoint: .trailing
        )
        
        static let textPrimary = Color.white
        static let textSecondary = Color.white.opacity(0.8)
        static let textTertiary = Color.white.opacity(0.6)
        
        static func statusColor(for state: TimerState) -> Color {
            switch state {
            case .working: return Color(hex: 0x5E5CE6) // Indigo
            case .onBreak: return Color(hex: 0x30D158) // Green
            case .paused: return Color(hex: 0xFF9F0A) // Orange
            case .idle: return Color(hex: 0x8E8E93) // Gray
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
