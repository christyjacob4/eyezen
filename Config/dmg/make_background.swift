// Renders the DMG window background (660×400 pt) at 1x and 2x, in the look of eyezen.dev: a cream
// ground, ink, flat colour, dots and a Newsreader title.
//
//   swift Config/dmg/make_background.swift Config/dmg
//   tiffutil -cathidpicheck Config/dmg/background.png Config/dmg/background@2x.png -out Config/dmg/background.tiff
//   rm Config/dmg/background.png Config/dmg/background@2x.png    # only the TIFF is checked in
//
// Finder draws icon labels black in light mode and white in dark mode, so the
// band under the icons is a mid-tone leaf green that keeps both readable (~4.5:1).
import AppKit

let width: CGFloat = 660
let height: CGFloat = 400
/// Icon centres, matching `icon_locations` in settings.py (top-left origin).
let appCenter = CGPoint(x: 170, y: 200)
let applicationsCenter = CGPoint(x: 490, y: 200)

let ink: UInt32 = 0x17211C
let cream: UInt32 = 0xFFF9EC
/// Leaf, darkened until black and white labels are equally readable on it.
let band: UInt32 = 0x0E8641

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

/// Converts a top-left y to Quartz's bottom-left y.
func y(_ top: CGFloat) -> CGFloat { height - top }

/// The title face, from the app's own copy of Newsreader.
func newsreader(_ size: CGFloat) -> NSFont {
    let file = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appending(path: "../../eyezen/Resources/Fonts/Newsreader-Display.ttf")
    CTFontManagerRegisterFontsForURL(file as CFURL, .process, nil)
    return NSFont(name: "Newsreader-Display", size: size) ?? NSFont.systemFont(ofSize: size, weight: .semibold)
}

func render(scale: CGFloat) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(width * scale), pixelsHigh: Int(height * scale),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .calibratedRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = NSSize(width: width, height: height)
    NSGraphicsContext.saveGraphicsState()
    let context = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.current = context

    // Cream ground.
    color(cream).setFill()
    NSRect(x: 0, y: 0, width: width, height: height).fill()

    // The green comes up from the bottom as dots that grow until they join: flat colour, no gradient.
    let pitch: CGFloat = 9
    let edge: CGFloat = 214
    let solid: CGFloat = 262
    color(band).setFill()
    // The dots have joined by their last rows, so the flat band starts two rows above `solid`.
    NSRect(x: 0, y: 0, width: width, height: height - solid + pitch * 2).fill()
    for (index, row) in stride(from: solid - pitch / 2, to: edge, by: -pitch).enumerated() {
        let grow = min(1, max(0, 1.3 * (1 - (solid - pitch / 2 - row) / (solid - pitch / 2 - edge))))
        let radius = pitch * 0.75 * pow(grow, 0.7)
        guard radius > 0.3 else { continue }
        let shift = index % 2 == 0 ? 0 : pitch / 2
        for column in stride(from: shift, to: width + pitch, by: pitch) {
            NSBezierPath(ovalIn: NSRect(x: column - radius, y: y(row) - radius, width: radius * 2, height: radius * 2)).fill()
        }
    }

    // Dotted arc with an arrowhead, from the app towards Applications.
    let start = CGPoint(x: appCenter.x + 92, y: y(appCenter.y - 6))
    let end = CGPoint(x: applicationsCenter.x - 96, y: y(applicationsCenter.y - 6))
    let control = CGPoint(x: (start.x + end.x) / 2, y: y(appCenter.y - 36))
    let arc = NSBezierPath()
    arc.move(to: start)
    arc.curve(to: end, controlPoint1: control, controlPoint2: control)
    arc.lineWidth = 3.2
    arc.lineCapStyle = .round
    arc.setLineDash([0.1, 10], count: 2, phase: 0)
    color(ink).setStroke()
    arc.stroke()

    let head = NSBezierPath()
    // Point the head a little flatter than the curve's tangent; it reads better.
    let angle = atan2(end.y - control.y, end.x - control.x) * 0.55
    for side in [-1.0, 1.0] {
        let a = angle + .pi + side * 0.55
        head.move(to: CGPoint(x: end.x + 4 * cos(angle), y: end.y + 4 * sin(angle)))
        head.line(to: CGPoint(x: end.x + 4 * cos(angle) + 12 * cos(a), y: end.y + 4 * sin(angle) + 12 * sin(a)))
    }
    head.lineWidth = 3.2
    head.lineCapStyle = .round
    head.lineJoinStyle = .round
    head.stroke()

    // Title and hint.
    func draw(_ text: String, font: NSFont, alpha: CGFloat, top: CGFloat, tracking: CGFloat = 0) {
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        let attributes: [NSAttributedString.Key: Any] = [
            .font: font,
            .foregroundColor: color(ink, alpha),
            .paragraphStyle: style,
            .kern: tracking,
        ]
        let string = NSAttributedString(string: text, attributes: attributes)
        let bounds = string.boundingRect(with: NSSize(width: width, height: 100), options: [.usesLineFragmentOrigin])
        string.draw(in: NSRect(x: 0, y: y(top) - bounds.height, width: width, height: bounds.height))
    }
    draw("Drag Eyezen into Applications", font: newsreader(36), alpha: 1, top: 38, tracking: -1)
    draw("Then open it from Spotlight or your Applications folder.", font: .systemFont(ofSize: 13, weight: .regular), alpha: 0.72, top: 92)

    NSGraphicsContext.restoreGraphicsState()
    return rep
}

let directory = URL(fileURLWithPath: CommandLine.arguments.dropFirst().first ?? ".")
for (scale, name) in [(CGFloat(1), "background.png"), (2, "background@2x.png")] {
    let rep = render(scale: scale)
    try! rep.representation(using: .png, properties: [:])!.write(to: directory.appending(path: name))
    if scale == 2 {
        // Contrast check for Finder's labels, sampled just below each icon.
        func luminance(_ c: NSColor) -> CGFloat {
            func lin(_ v: CGFloat) -> CGFloat { v <= 0.03928 ? v / 12.92 : pow((v + 0.055) / 1.055, 2.4) }
            let s = c.usingColorSpace(.sRGB)!
            return 0.2126 * lin(s.redComponent) + 0.7152 * lin(s.greenComponent) + 0.0722 * lin(s.blueComponent)
        }
        for center in [appCenter, applicationsCenter] {
            let sample = rep.colorAt(x: Int(center.x * 2), y: Int((center.y + 82) * 2))!
            let l = luminance(sample)
            print(String(format: "label band at x=%.0f: vs white %.2f:1, vs black %.2f:1", center.x, 1.05 / (l + 0.05), (l + 0.05) / 0.05))
        }
    }
}
print("wrote \(directory.path)/background.png and background@2x.png")
