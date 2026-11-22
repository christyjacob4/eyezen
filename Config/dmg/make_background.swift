// Renders the DMG window background (660×400 pt) at 1x and 2x.
//
//   swift Config/dmg/make_background.swift Config/dmg
//   tiffutil -cathidpicheck Config/dmg/background.png Config/dmg/background@2x.png -out Config/dmg/background.tiff
//   rm Config/dmg/background.png Config/dmg/background@2x.png    # only the TIFF is checked in
//
// Finder draws icon labels black in light mode and white in dark mode, so the
// band under the icons is a mid-tone green that keeps both readable (~4.5:1).
import AppKit

let width: CGFloat = 660
let height: CGFloat = 400
/// Icon centres, matching `icon_locations` in settings.py (top-left origin).
let appCenter = CGPoint(x: 170, y: 200)
let applicationsCenter = CGPoint(x: 490, y: 200)

func color(_ hex: UInt32, _ alpha: CGFloat = 1) -> NSColor {
    NSColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255, alpha: alpha)
}

/// Converts a top-left y to Quartz's bottom-left y.
func y(_ top: CGFloat) -> CGFloat { height - top }

func render(scale: CGFloat) -> NSBitmapImageRep {
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: Int(width * scale), pixelsHigh: Int(height * scale),
                               bitsPerSample: 8, samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .calibratedRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = NSSize(width: width, height: height)
    NSGraphicsContext.saveGraphicsState()
    let context = NSGraphicsContext(bitmapImageRep: rep)!
    NSGraphicsContext.current = context
    let cg = context.cgContext
    let space = CGColorSpace(name: CGColorSpace.sRGB)!

    // Base: deep emerald at the top easing to a mid-tone green behind the labels.
    let base = CGGradient(colorsSpace: space, colors: [color(0x123F2A).cgColor, color(0x1E6844).cgColor,
                                                       color(0x2A7F55).cgColor, color(0x23704A).cgColor] as CFArray,
                          locations: [0, 0.4, 0.75, 1])!
    cg.drawLinearGradient(base, start: CGPoint(x: 0, y: height), end: CGPoint(x: 0, y: 0), options: [])

    // Soft light from the top centre.
    let glow = CGGradient(colorsSpace: space, colors: [color(0x86EFAC, 0.28).cgColor, color(0x86EFAC, 0).cgColor] as CFArray,
                          locations: [0, 1])!
    cg.drawRadialGradient(glow, startCenter: CGPoint(x: width / 2, y: y(-40)), startRadius: 0,
                          endCenter: CGPoint(x: width / 2, y: y(-40)), endRadius: 330, options: [])

    // A faint dot grid that fades out towards the bottom.
    for row in stride(from: CGFloat(9), to: height, by: 18) {
        let fade = max(0, 1 - row / 300)
        guard fade > 0 else { continue }
        color(0xFFFFFF, 0.07 * fade).setFill()
        for column in stride(from: CGFloat(9), to: width, by: 18) {
            NSBezierPath(ovalIn: NSRect(x: column - 0.75, y: y(row) - 0.75, width: 1.5, height: 1.5)).fill()
        }
    }

    // Halos behind the two icons.
    for center in [appCenter, applicationsCenter] {
        let halo = CGGradient(colorsSpace: space, colors: [color(0xFFFFFF, 0.13).cgColor, color(0xFFFFFF, 0).cgColor] as CFArray,
                              locations: [0, 1])!
        let c = CGPoint(x: center.x, y: y(center.y))
        cg.drawRadialGradient(halo, startCenter: c, startRadius: 0, endCenter: c, endRadius: 96, options: [])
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
    color(0xFFFFFF, 0.9).setStroke()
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
    func draw(_ text: String, size: CGFloat, weight: NSFont.Weight, alpha: CGFloat, top: CGFloat, tracking: CGFloat = 0) {
        let style = NSMutableParagraphStyle()
        style.alignment = .center
        let attributes: [NSAttributedString.Key: Any] = [
            .font: NSFont.systemFont(ofSize: size, weight: weight),
            .foregroundColor: color(0xFFFFFF, alpha),
            .paragraphStyle: style,
            .kern: tracking,
        ]
        let string = NSAttributedString(string: text, attributes: attributes)
        let bounds = string.boundingRect(with: NSSize(width: width, height: 100), options: [.usesLineFragmentOrigin])
        string.draw(in: NSRect(x: 0, y: y(top) - bounds.height, width: width, height: bounds.height))
    }
    draw("Drag Eyezen into Applications", size: 22, weight: .semibold, alpha: 1, top: 40, tracking: -0.2)
    draw("Then open it from Spotlight or your Applications folder.", size: 12.5, weight: .regular, alpha: 0.78, top: 72)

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
