import AppKit
import Metal
import QuartzCore
import SwiftUI

/// Everything on a break screen that's made of dots: the scene, the exercise's guide in the middle
/// of it, and the row that fills as the time goes. Worked out from the time alone.
nonisolated struct BreakPicture: Sendable {
    /// Nil on the desktop and photo themes, where the dots lie over something else.
    var scene: BreakScene?
    /// The steps that have a guide of their own, and when they start and end. Looking into the distance has none: the scene is the view.
    var guides: [Guide] = []
    /// The whole break, in seconds.
    var length: Double
    /// Other displays show the scene and nothing else.
    var showsGuides = true

    struct Guide: Sendable {
        let style: GuideStyle
        let start: Double
        let duration: Double

        /// How present it is, from 0 to 1: a second and a half to arrive, and the same to go.
        func presence(at t: Double) -> Double {
            smooth((t - start) / 1.5) * (1 - smooth((t - start - duration + 1.2) / 1.2))
        }
    }

    var text: UInt32 { scene?.text ?? Ink.cream }

    /// A moment to hold when nothing should move.
    func still(at t: Double) -> Double { min(max(t, 0), length) }

    /// `pitch` is a cell's width in points.
    func draw(at t: Double, moves: Bool, pitch: Double, in field: inout DotField) {
        let guide = showsGuides ? guides.first { t >= $0.start && t < $0.start + $0.duration } : nil
        let presence = guide?.presence(at: t) ?? 0
        if let scene {
            // With Reduce Motion the scene holds still, while whatever tells the time goes on.
            var moment = BreakScene.Moment(t: t, length: length)
            if !moves {
                moment.t = min(9, length)
                moment.arrive = 1
                field.time = moment.t
            }
            if presence > 0 { field.quiet.append(DotField.Quiet(strength: 0.94 * presence)) }
            let size = (width: Double(field.columns) * pitch, height: Double(field.rows) * pitch)
            if showsGuides, isScreen(field, pitch) {
                // Behind the time left and its dots.
                field.quiet.append(DotField.Quiet(y: 1 - 54 / size.height, width: 260 / size.width, height: 78 / size.height, strength: 0.92 * smooth(t / 3)))
            }
            scene.draw(&field, moment)
            field.quiet = []
        }
        guard showsGuides else { return }
        if let guide, presence > 0.02 {
            let rows = Double(field.rows), columns = Double(field.columns)
            CalmGuides.draw(guide.style, at: moves ? t - guide.start : CalmGuides.stillMoment(guide.style),
                            centre: (columns / 2, rows * 0.4), unit: min(rows * 0.17, columns * 0.2),
                            inks: scene.map { $0.text == Ink.ink ? .onLight : .onDark } ?? .onDark, dim: presence, in: &field)
        }
        drawTime(t, pitch: pitch, in: &field)
    }

    /// A real screen, not a miniature of one.
    private func isScreen(_ field: DotField, _ pitch: Double) -> Bool { Double(field.rows) * pitch > 500 }

    /// Twenty small dots, low in the middle, that fill as the break goes.
    private func drawTime(_ t: Double, pitch: Double, in field: inout DotField) {
        let count = 20, gap = 2.0, rows = Double(field.rows)
        // On a real screen, just above the time left. In miniature there's nothing under it.
        let below = isScreen(field, pitch) ? 76 / pitch : rows * 0.115
        let left = ((Double(field.columns) - Double(count - 1) * gap) / 2).rounded(), low = (rows - below).rounded()
        let dim = smooth(t / 3), filled = min(1, t / max(length, 0.1)) * Double(count)
        for i in 0..<count {
            field.dot(left + Double(i) * gap, low, (0.2 + 0.36 * smooth(filled - Double(i))) * dim, text)
        }
    }
}

/// Draws a `BreakPicture` many times a second. The dots are worked out here and drawn by the graphics
/// chip, so a whole screen of them costs very little. Where there's no Metal, it holds a still frame a second.
struct DotScreen: View {
    let picture: BreakPicture
    /// When the break began.
    let began: Date

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        if let kit = MetalDots.shared, !reduceMotion {
            MetalDotScreen(picture: picture, began: began, kit: kit)
        } else {
            TimelineView(.periodic(from: began, by: 1)) { context in
                DotStill(picture: picture, at: context.date.timeIntervalSince(began), moves: false)
            }
        }
    }
}

/// One frame, drawn by SwiftUI: for the pictures in Settings, renders and Reduce Motion.
struct DotStill: View {
    let picture: BreakPicture
    let at: Double
    var moves = true
    /// A cell's width, or nil to suit the size.
    var pitch: CGFloat?

    var body: some View {
        Canvas(opaque: false) { context, size in
            let pitch = pitch ?? DotField.pitch(for: size)
            var field = DotField(columns: Int((size.width / pitch).rounded(.up)), rows: Int((size.height / pitch).rounded(.up)), time: at)
            picture.draw(at: at, moves: moves, pitch: pitch, in: &field)
            if let scene = picture.scene { context.fill(Path(CGRect(origin: .zero, size: size)), with: .color(Color(hex: UInt(scene.ground)))) }
            var paths: [UInt32: Path] = [:]
            var order: [UInt32] = []
            for dot in field.dots {
                if paths[dot.color] == nil { order.append(dot.color) }
                paths[dot.color, default: Path()].addDot(CGPoint(x: CGFloat(dot.x) * pitch, y: CGFloat(dot.y) * pitch), CGFloat(dot.size) * pitch)
            }
            for color in order { context.fill(paths[color]!, with: .color(Color(hex: UInt(color)))) }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Metal

/// The pipeline that draws round dots, made once.
final class MetalDots {
    static let shared = MetalDots()

    let device: any MTLDevice
    let queue: any MTLCommandQueue
    let pipeline: any MTLRenderPipelineState

    private init?() {
        // Compiled here, so building Eyezen doesn't need Xcode's separate Metal toolchain.
        guard let device = MTLCreateSystemDefaultDevice(), let queue = device.makeCommandQueue(),
              let library = try? device.makeLibrary(source: Self.source, options: nil) else { return nil }
        let descriptor = MTLRenderPipelineDescriptor()
        descriptor.vertexFunction = library.makeFunction(name: "corner")
        descriptor.fragmentFunction = library.makeFunction(name: "round")
        let target = descriptor.colorAttachments[0]!
        target.pixelFormat = .bgra8Unorm
        target.isBlendingEnabled = true
        target.sourceRGBBlendFactor = .one
        target.sourceAlphaBlendFactor = .one
        target.destinationRGBBlendFactor = .oneMinusSourceAlpha
        target.destinationAlphaBlendFactor = .oneMinusSourceAlpha
        guard let pipeline = try? device.makeRenderPipelineState(descriptor: descriptor) else { return nil }
        self.device = device
        self.queue = queue
        self.pipeline = pipeline
    }

    /// Draws a frame's dots over a flat ground, or over nothing. `size` is in pixels, and so is `pitch`.
    func encode(_ count: Int, from dots: (any MTLBuffer)?, on ground: UInt32?, size: CGSize, pitch: Double, into texture: any MTLTexture,
                with commands: any MTLCommandBuffer) {
        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = texture
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].storeAction = .store
        pass.colorAttachments[0].clearColor = ground.map { ground in
            MTLClearColor(red: Double((ground >> 16) & 255) / 255, green: Double((ground >> 8) & 255) / 255, blue: Double(ground & 255) / 255, alpha: 1)
        } ?? MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        guard let encoder = commands.makeRenderCommandEncoder(descriptor: pass) else { return }
        if count > 0, let dots {
            var grid = (SIMD2<Float>(Float(size.width), Float(size.height)), Float(pitch))
            encoder.setRenderPipelineState(pipeline)
            encoder.setVertexBuffer(dots, offset: 0, index: 0)
            encoder.setVertexBytes(&grid, length: MemoryLayout<(SIMD2<Float>, Float)>.stride, index: 1)
            encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4, instanceCount: count)
        }
        encoder.endEncoding()
    }

    /// Matches `DotField.Dot`.
    private static let source = """
    #include <metal_stdlib>
    using namespace metal;

    struct Dot { float x; float y; float size; uint color; };
    struct Grid { float2 size; float pitch; };
    struct Corner { float4 position [[position]]; float2 away; float radius [[flat]]; float3 color [[flat]]; };

    vertex Corner corner(uint v [[vertex_id]], uint i [[instance_id]], const device Dot *dots [[buffer(0)]], constant Grid &grid [[buffer(1)]]) {
        Dot dot = dots[i];
        float radius = dot.size * grid.pitch / 2;
        float2 away = (float2(v & 1, v >> 1) * 2 - 1) * (radius + 1);
        float2 place = (float2(dot.x, dot.y) * grid.pitch + away) / grid.size;
        Corner out;
        out.position = float4(place.x * 2 - 1, 1 - place.y * 2, 0, 1);
        out.away = away;
        out.radius = radius;
        out.color = float3((dot.color >> 16) & 255, (dot.color >> 8) & 255, dot.color & 255) / 255;
        return out;
    }

    fragment float4 round(Corner in [[stage_in]]) {
        float cover = saturate(in.radius - length(in.away) + 0.5);
        return float4(in.color * cover, cover);
    }
    """
}

private struct MetalDotScreen: NSViewRepresentable {
    let picture: BreakPicture
    let began: Date
    let kit: MetalDots

    func makeNSView(context: Context) -> DotLayerView { DotLayerView(kit: kit) }

    func updateNSView(_ view: DotLayerView, context: Context) {
        view.picture = picture
        view.began = began
    }

    static func dismantleNSView(_ view: DotLayerView, coordinator: ()) { view.stop() }
}

private final class DotLayerView: NSView {
    var picture: BreakPicture?
    var began = Date.now

    private let kit: MetalDots
    private let metal = CAMetalLayer()
    private var link: CADisplayLink?
    private var buffers: [any MTLBuffer] = []
    private var turn = 0

    init(kit: MetalDots) {
        self.kit = kit
        super.init(frame: .zero)
        metal.device = kit.device
        metal.pixelFormat = .bgra8Unorm
        metal.colorspace = CGColorSpace(name: CGColorSpace.sRGB)
        metal.isOpaque = false
        metal.framebufferOnly = true
        metal.maximumDrawableCount = 3
        wantsLayer = true
        layerContentsRedrawPolicy = .never
        setAccessibilityHidden(true)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("Not used") }

    override func makeBackingLayer() -> CALayer { metal }

    // Clicks and pointer moves belong to the views around it.
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    override func viewDidMoveToWindow() {
        super.viewDidMoveToWindow()
        stop()
        guard window != nil else { return }
        let link = displayLink(target: self, selector: #selector(tick))
        link.preferredFrameRateRange = CAFrameRateRange(minimum: 24, maximum: 30, preferred: 30)
        link.add(to: .main, forMode: .common)
        self.link = link
    }

    func stop() {
        link?.invalidate()
        link = nil
    }

    @objc private func tick() {
        let scale = window?.backingScaleFactor ?? 2
        let pixels = CGSize(width: (bounds.width * scale).rounded(), height: (bounds.height * scale).rounded())
        guard let picture, pixels.width > 0, pixels.height > 0 else { return }
        if metal.drawableSize != pixels {
            metal.contentsScale = scale
            metal.drawableSize = pixels
        }

        let pitch = DotField.pitch(for: bounds.size), t = Date.now.timeIntervalSince(began)
        var field = DotField(columns: Int((bounds.width / pitch).rounded(.up)), rows: Int((bounds.height / pitch).rounded(.up)), time: t)
        picture.draw(at: t, moves: true, pitch: pitch, in: &field)

        guard let drawable = metal.nextDrawable(), let commands = kit.queue.makeCommandBuffer() else { return }
        kit.encode(field.dots.count, from: field.dots.isEmpty ? nil : fill(with: field.dots), on: picture.scene?.ground,
                   size: pixels, pitch: pitch * scale, into: drawable.texture, with: commands)
        commands.present(drawable)
        commands.commit()
    }

    /// Three buffers take turns, so one is never written while it's being drawn.
    private func fill(with dots: [DotField.Dot]) -> (any MTLBuffer)? {
        let length = dots.count * MemoryLayout<DotField.Dot>.stride
        turn = (turn + 1) % 4
        while buffers.count <= turn {
            guard let buffer = kit.device.makeBuffer(length: max(length, 1 << 19), options: .storageModeShared) else { return nil }
            buffers.append(buffer)
        }
        if buffers[turn].length < length {
            guard let buffer = kit.device.makeBuffer(length: length * 3 / 2, options: .storageModeShared) else { return nil }
            buffers[turn] = buffer
        }
        dots.withUnsafeBytes { buffers[turn].contents().copyMemory(from: $0.baseAddress!, byteCount: length) }
        return buffers[turn]
    }
}
