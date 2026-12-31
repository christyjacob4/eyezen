import SwiftUI

/// The button on the install and welcome windows, the same as on eyezen.dev: a flat block with an arrow that says
/// which way it goes. Always on ink.
struct SetupButton: View {
    let title: String
    /// Before the title, and after it.
    var leading: String?
    var symbol: String?
    /// The way forward is sky blue; the other way is an outline.
    var isMain = true
    let action: () -> Void

    @Environment(\.isEnabled) private var isEnabled
    @State private var hovering = false

    init(title: String, leading: String? = nil, symbol: String? = nil, isMain: Bool = true, action: @escaping () -> Void) {
        (self.title, self.leading, self.symbol, self.isMain, self.action) = (title, leading, symbol, isMain, action)
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                if let leading { arrow(leading, -3) }
                Text(title).font(.system(size: 15.5, weight: .medium))
                if let symbol { arrow(symbol, 3) }
            }
        }
        .buttonStyle(Block(isMain: isMain, hovering: hovering))
        .opacity(isEnabled ? 1 : 0.45)
        .onHover { hovering = $0 }
        .animation(.easeOut(duration: 0.15), value: hovering)
    }

    private func arrow(_ symbol: String, _ nudge: CGFloat) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 14, weight: .medium))
            .offset(x: hovering ? nudge : 0)
    }

    private struct Block: ButtonStyle {
        let isMain: Bool
        let hovering: Bool

        func makeBody(configuration: Configuration) -> some View {
            let shape = RoundedRectangle(cornerRadius: Theme.buttonRadius, style: .continuous)
            configuration.label
                .foregroundStyle(isMain ? Paint.ink : Paint.cream)
                .padding(.horizontal, 22)
                .frame(minWidth: 112)
                .frame(height: 46)
                .background(isMain ? (hovering ? Paint.pale : Paint.sky) : Paint.cream.opacity(hovering ? 0.12 : 0), in: shape)
                .overlay { if !isMain { shape.strokeBorder(Paint.cream.opacity(0.45), lineWidth: 1) } }
                .scaleEffect(configuration.isPressed ? 0.97 : 1)
                .contentShape(shape)
                .animation(.easeOut(duration: 0.12), value: configuration.isPressed)
        }
    }
}
