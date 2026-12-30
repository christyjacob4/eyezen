import AppKit
import CoreText
import SwiftUI

/// Eyezen's seven flat inks, the same ones as on eyezen.dev.
enum Paint {
    static let ink = Color(hex: 0x17211C)
    static let cream = Color(hex: 0xFFF9EC)
    static let sky = Color(hex: 0xBBD4FF)
    static let pale = Color(hex: 0xDFE9FF)
    static let leaf = Color(hex: 0x25B35F)
    static let leafDeep = Color(hex: 0x119149)
    static let sun = Color(hex: 0xFFDC3D)
    /// Leaf, dark enough to read as small text on cream or to carry white text.
    static let leafText = Color(hex: 0x0C7F3E)

    /// A colour with a light and a dark version.
    static func pair(_ light: UInt, _ dark: UInt, light lightAlpha: Double = 1, dark darkAlpha: Double = 1) -> Color {
        Color(nsColor: NSColor(name: nil) { appearance in
            let isDark = appearance.bestMatch(from: [.aqua, .darkAqua]) == .darkAqua
            return NSColor(Color(hex: isDark ? dark : light, alpha: isDark ? darkAlpha : lightAlpha))
        })
    }
}

/// The page's own colours: cream by day, ink by night.
enum Theme {
    /// Links, selected things and small green text. `Paint.leaf` is the green for fills.
    static let accent = Color.accentColor
    /// Breaks, wherever they're marked: yellow on ink, a deeper gold on light grounds.
    static let calm = Paint.pair(0xC79400, 0xFFDC3D)
    static let warning = Paint.pair(0xB45309, 0xFFB454)

    static let ground = Paint.pair(0xFFF9EC, 0x17211C)
    static let text = Paint.pair(0x17211C, 0xFFF9EC)
    /// The text colour, thinned, where a plain colour is needed.
    static let quiet = Paint.pair(0x17211C, 0xFFF9EC, light: QuietInk.softStrength, dark: QuietInk.softStrength)
    static let cardFill = Paint.pair(0xFFFFFF, 0x222E28)
    static let cardStroke = Paint.pair(0x17211C, 0xFFF9EC, light: 0.1, dark: 0.1)
    /// The dark display that pictures of your day sit on, in both appearances.
    static let display = Paint.pair(0x17211C, 0x0C1310)
    /// A dot that isn't lit.
    static let unlit = Paint.pair(0x17211C, 0xFFF9EC, light: 0.2, dark: 0.22)
    static let sidebar = Paint.pair(0x17211C, 0x0C1310)

    static let cornerRadius: CGFloat = 10
    static let buttonRadius: CGFloat = 7
}

// MARK: - Type

/// Newsreader, for titles and the big numbers. Everything else is the system font.
enum Typeface {
    /// Loads the app's own fonts. Safe to call more than once.
    static let register: Void = {
        let fonts = ["Newsreader-Display", "Newsreader-Heading"]
            .compactMap { Bundle.main.url(forResource: $0, withExtension: "ttf") }
        CTFontManagerRegisterFontURLs(fonts as CFArray, .process, true, nil)
    }()
}

extension Font {
    /// Titles and big numbers, from about 24 points up: light and fine.
    static func display(_ size: CGFloat) -> Font {
        _ = Typeface.register
        return .custom("Newsreader-Display", fixedSize: size)
    }

    /// Headings from 15 to 24 points: the same face, cut sturdier for the size.
    static func heading(_ size: CGFloat) -> Font {
        _ = Typeface.register
        return .custom("Newsreader-Heading", fixedSize: size)
    }
}

extension Text {
    /// A title or a number set large, close together the way the face likes it.
    func title(_ size: CGFloat) -> Text {
        font(size < 24 ? .heading(size) : .display(size)).tracking(-size * (size < 24 ? 0.012 : 0.028))
    }
}

// MARK: - Grounds

nonisolated extension EnvironmentValues {
    /// The colour of plain text here; quieter text is this, thinned.
    @Entry var textInk: Color = .primary
}

/// Text a step or two quieter than the ink around it, and still easy to read on any ground.
nonisolated struct QuietInk: ShapeStyle {
    static let softStrength = 0.84, faintStrength = 0.7

    let strength: Double

    func resolve(in environment: EnvironmentValues) -> Color {
        environment.textInk.opacity(strength)
    }
}

extension ShapeStyle where Self == QuietInk {
    /// Supporting text, at least 4.5:1 on every ground it's used on, green included.
    static var soft: QuietInk { QuietInk(strength: QuietInk.softStrength) }
    /// Hints and details, the quietest text there is. Too quiet for green.
    static var faint: QuietInk { QuietInk(strength: QuietInk.faintStrength) }
}

/// A hairline between things, in the ink of whatever it's on.
struct Hairline: View {
    var vertical = false

    var body: some View {
        Rectangle().fill(QuietInk(strength: 0.17))
            .frame(width: vertical ? 1 : nil, height: vertical ? nil : 1)
    }
}

extension View {
    private func text(_ ink: Color) -> some View {
        foregroundStyle(ink).environment(\.textInk, ink)
    }

    /// Text in this page's ink.
    func pageText() -> some View { text(Theme.text) }

    /// Dark text, for anything that sits on sky, leaf, sun, pale or cream.
    func onPaint() -> some View { text(Paint.ink).environment(\.colorScheme, .light) }

    /// Light text, for the dark displays.
    func onDisplay() -> some View { text(Paint.cream).environment(\.colorScheme, .dark) }

    /// A dark display, the same in light and dark mode, for pictures made of dots.
    func display(padding: CGFloat = 20) -> some View {
        self.padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .onDisplay()
            .background(Theme.display, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
    }

    /// A block of one flat ink with dark text on it, the same in light and dark mode.
    func block(_ paint: Color, padding: CGFloat = 16) -> some View {
        self.padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .onPaint()
            .background(paint, in: RoundedRectangle(cornerRadius: Theme.cornerRadius, style: .continuous))
    }
}

// MARK: - Buttons

/// A flat block with small corners.
struct FlatButtonStyle: ButtonStyle {
    enum Kind {
        /// Ink on light grounds, cream on dark ones.
        case solid
        /// The page's text colour, thinned.
        case quiet
        /// Always this ink, with dark text.
        case paint(Color)
        /// Always dark, for coloured blocks.
        case ink
        /// A faint dark wash, for coloured blocks.
        case wash
    }

    var kind: Kind = .solid
    var height: CGFloat = 36
    var fills = false

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.colorScheme) private var scheme
    @State private var hovering = false

    func makeBody(configuration: Configuration) -> some View {
        let shape = RoundedRectangle(cornerRadius: height > 30 ? Theme.buttonRadius : 6, style: .continuous)
        configuration.label
            .font(.system(size: height > 34 ? 13.5 : 12.5, weight: .medium))
            .lineLimit(1)
            .foregroundStyle(configuration.role == .destructive ? Paint.pair(0xB3261E, 0xFF9A8F) : text)
            .padding(.horizontal, height > 34 ? 16 : 11)
            .frame(maxWidth: fills ? .infinity : nil)
            .frame(height: height)
            .background(fill, in: shape)
            .overlay { shape.fill(shade.opacity(configuration.isPressed ? 0.18 : hovering && isEnabled ? 0.1 : 0)) }
            .contentShape(shape)
            .opacity(isEnabled ? 1 : 0.45)
            .onHover { hovering = $0 }
            .animation(.easeOut(duration: 0.12), value: hovering)
    }

    private var fill: Color {
        switch kind {
        case .solid: Theme.text
        case .quiet: Theme.text.opacity(0.09)
        case .paint(let paint): paint
        case .ink: Paint.ink
        case .wash: Paint.ink.opacity(0.12)
        }
    }

    private var text: Color {
        switch kind {
        case .solid: Theme.ground
        case .quiet: Theme.text
        case .paint, .wash: Paint.ink
        case .ink: Paint.cream
        }
    }

    /// What a hover or a press adds.
    private var shade: Color {
        switch kind {
        case .solid: scheme == .dark ? .black : .white
        case .ink: .white
        default: .black
        }
    }
}
