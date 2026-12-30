import AppKit
import CoreGraphics

// Renders the Eyezen app icon on the macOS icon grid (824pt squircle on a 1024 canvas): the sun
// in a ring of twenty dots, one for each second of a break. It's also an iris and its pupil.
func render(size px: Int) -> Data {
    let s = CGFloat(px) / 1024
    let ctx = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    ctx.scaleBy(x: s, y: s)
    func color(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
        CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255, alpha: a)
    }
    func disc(_ x: CGFloat, _ y: CGFloat, _ r: CGFloat, _ fill: CGColor) {
        ctx.setFillColor(fill)
        ctx.fillEllipse(in: CGRect(x: x - r, y: y - r, width: r * 2, height: r * 2))
    }
    let ink = color(0x17211C), leaf = color(0x25B35F), sun = color(0xFFDC3D)

    let tile = CGPath(roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824), cornerWidth: 186, cornerHeight: 186, transform: nil)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -10 * s), blur: 24 * s, color: color(0x000000, 0.22))
    ctx.addPath(tile); ctx.setFillColor(leaf); ctx.fillPath()
    ctx.restoreGState()

    if px <= 32 {
        // Twenty dots would blur together this small, so the ring is drawn whole.
        ctx.setStrokeColor(ink)
        ctx.setLineWidth(px <= 16 ? 118 : 96)
        ctx.strokeEllipse(in: CGRect(x: 512 - 248, y: 512 - 248, width: 496, height: 496))
        disc(512, 512, px <= 16 ? 112 : 118, sun)
    } else {
        for index in 0..<20 {
            let angle = CGFloat(index) / 20 * 2 * .pi
            disc(512 + 288 * sin(angle), 512 + 288 * cos(angle), 34, ink)
        }
        disc(512, 512, 150, sun)
    }
    return NSBitmapImageRep(cgImage: ctx.makeImage()!).representation(using: .png, properties: [:])!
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
