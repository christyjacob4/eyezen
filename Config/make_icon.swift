import AppKit
import CoreGraphics

// Renders the Eyezen app icon on the macOS icon grid (824pt squircle on a 1024 canvas): lines,
// like text on a screen, that loosen into dots. `website/lib/mark.ts` draws the same shape.
func render(size px: Int) -> Data {
    let s = CGFloat(px) / 1024
    let ctx = CGContext(data: nil, width: px, height: px, bitsPerComponent: 8, bytesPerRow: 0,
                        space: CGColorSpace(name: CGColorSpace.sRGB)!, bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue)!
    // From the top left, as the website draws it.
    ctx.translateBy(x: 0, y: CGFloat(px))
    ctx.scaleBy(x: s, y: -s)
    func color(_ hex: UInt32, _ a: CGFloat = 1) -> CGColor {
        CGColor(srgbRed: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                blue: CGFloat(hex & 0xFF) / 255, alpha: a)
    }
    let ink = color(0x17211C), cream = color(0xFFF9EC)

    let tile = CGPath(roundedRect: CGRect(x: 100, y: 100, width: 824, height: 824), cornerWidth: 186, cornerHeight: 186, transform: nil)
    ctx.saveGState()
    ctx.setShadow(offset: CGSize(width: 0, height: -10 * s), blur: 24 * s, color: color(0x000000, 0.22))
    ctx.addPath(tile); ctx.setFillColor(ink); ctx.fillPath()
    ctx.restoreGState()

    // Fewer, bolder lines the smaller it's shown.
    let small = px <= 32
    let rows = small ? 5 : px <= 64 ? 7 : 11
    let radius: CGFloat = small ? 330 : 304
    let pitch = radius * 2 / CGFloat(rows)
    let r = pitch * (small ? 0.36 : 0.34)
    ctx.setFillColor(cream); ctx.setStrokeColor(cream)
    ctx.setLineWidth(r * 2); ctx.setLineCap(.round)
    for row in 0..<rows {
        let up = (CGFloat(row) + 0.5) * pitch - radius
        let half = sqrt(radius * radius - up * up)
        // Where this line lets go of its end.
        let go = -radius * 0.12 + sin(CGFloat(row) * 1.9) * radius * 0.1
        let from = r - half, to = min(go, half - r)
        if to > from {
            ctx.move(to: CGPoint(x: 512 + from, y: 512 + up))
            ctx.addLine(to: CGPoint(x: 512 + to, y: 512 + up))
            ctx.strokePath()
        }
        var x = to > from ? to + pitch : from
        while x < half - r * 0.3 {
            let size = r * (1.18 - 0.86 * min(1, max(0, (x - go) / (radius * 1.15))))
            ctx.fillEllipse(in: CGRect(x: 512 + x - size, y: 512 + up - size, width: size * 2, height: size * 2))
            x += pitch
        }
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
