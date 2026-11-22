import AppKit
import CoreGraphics

// Renders the Eyezen app icon on the macOS icon grid (824pt squircle on a 1024 canvas).
func render(size px: Int) -> Data {
    let s = CGFloat(px) / 1024
    let cs = CGColorSpace(name: CGColorSpace.sRGB)!
    let ctx = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0, space: cs,
                        bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.scaleBy(x: s, y: s)
    func color(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
        CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255, alpha: a)
    }

    let tile = CGRect(x: 100, y: 100, width: 824, height: 824)
    let shape = CGPath(roundedRect: tile, cornerWidth: 186, cornerHeight: 186, transform: nil)

    // Drop shadow
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -12), blur: 28, color: color(0x000000, 0.28))
    ctx.addPath(shape); ctx.setFillColor(color(0x0F3B2B)); ctx.fillPath()
    ctx.restoreGState()

    ctx.saveGState()
    ctx.addPath(shape); ctx.clip()
    // Background: deep forest to emerald
    let bg = CGGradient(colorsSpace: cs, colors: [color(0x2BB673), color(0x157A50), color(0x0A3D2A)] as CFArray,
                        locations: [0, 0.55, 1])!
    ctx.drawLinearGradient(bg, start: CGPoint(x: 300, y: 924), end: CGPoint(x: 724, y: 100), options: [.drawsBeforeStartLocation, .drawsAfterEndLocation])
    // Soft mint glow behind the eye
    let glow = CGGradient(colorsSpace: cs, colors: [color(0x8BFFC0, 0.35), color(0x3DFF88, 0)] as CFArray, locations: [0, 1])!
    ctx.drawRadialGradient(glow, startCenter: CGPoint(x: 512, y: 500), startRadius: 0,
                           endCenter: CGPoint(x: 512, y: 500), endRadius: 420, options: [])
    // Distance rings
    for (r, a) in [(345.0, 0.07), (275.0, 0.11)] {
        ctx.addEllipse(in: CGRect(x: 512 - r, y: 512 - r, width: r * 2, height: r * 2))
        ctx.setStrokeColor(color(0xFFFFFF, a)); ctx.setLineWidth(6); ctx.strokePath()
    }
    // Top sheen
    let sheen = CGGradient(colorsSpace: cs, colors: [color(0xFFFFFF, 0.10), color(0xFFFFFF, 0)] as CFArray, locations: [0, 1])!
    ctx.drawLinearGradient(sheen, start: CGPoint(x: 512, y: 924), end: CGPoint(x: 512, y: 700), options: [])

    // Eye (almond)
    let left = CGPoint(x: 282, y: 512), right = CGPoint(x: 742, y: 512)
    let eye = CGMutablePath()
    eye.move(to: left)
    eye.addCurve(to: right, control1: CGPoint(x: 372, y: 512 + 190), control2: CGPoint(x: 652, y: 512 + 190))
    eye.addCurve(to: left, control1: CGPoint(x: 652, y: 512 - 190), control2: CGPoint(x: 372, y: 512 - 190))
    eye.closeSubpath()
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -10), blur: 30, color: color(0x032015, 0.35))
    ctx.addPath(eye); ctx.setFillColor(color(0xF2FFF7)); ctx.fillPath()
    ctx.restoreGState()
    // Round the corners of the lens with a matching stroke.
    ctx.addPath(eye); ctx.setStrokeColor(color(0xF2FFF7)); ctx.setLineWidth(26); ctx.setLineJoin(.round); ctx.strokePath()

    // Iris + pupil, clipped to the eye
    ctx.saveGState()
    ctx.addPath(eye); ctx.clip()
    let irisR: CGFloat = 104
    let iris = CGGradient(colorsSpace: cs, colors: [color(0x9BFFC8), color(0x34D27A), color(0x0F6B3E)] as CFArray,
                          locations: [0, 0.55, 1])!
    ctx.drawRadialGradient(iris, startCenter: CGPoint(x: 492, y: 540), startRadius: 0,
                           endCenter: CGPoint(x: 512, y: 512), endRadius: irisR, options: [])
    ctx.addEllipse(in: CGRect(x: 512 - 46, y: 512 - 46, width: 92, height: 92))
    ctx.setFillColor(color(0x07261A)); ctx.fillPath()
    ctx.addEllipse(in: CGRect(x: 534, y: 536, width: 28, height: 28))
    ctx.setFillColor(color(0xFFFFFF, 0.9)); ctx.fillPath()
    ctx.restoreGState()
    ctx.restoreGState()

    let image = ctx.makeImage()!
    let rep = NSBitmapImageRep(cgImage: image)
    return rep.representation(using: .png, properties: [:])!
}

let out = URL(fileURLWithPath: CommandLine.arguments[1])
var images: [[String: String]] = []
for (pt, scale) in [(16, 1), (16, 2), (32, 1), (32, 2), (128, 1), (128, 2), (256, 1), (256, 2), (512, 1), (512, 2)] {
    let name = "icon_\(pt)x\(pt)\(scale == 2 ? "@2x" : "").png"
    try! render(size: pt * scale).write(to: out.appendingPathComponent(name))
    images.append(["idiom": "mac", "scale": "\(scale)x", "size": "\(pt)x\(pt)", "filename": name])
}
let json: [String: Any] = ["images": images, "info": ["author": "xcode", "version": 1]]
let data = try! JSONSerialization.data(withJSONObject: json, options: [.prettyPrinted, .sortedKeys])
try! data.write(to: out.appendingPathComponent("Contents.json"))
print("ok")
