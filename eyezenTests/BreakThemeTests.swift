import AVFoundation
import CoreGraphics
import Foundation
import Metal
import Testing
@testable import eyezen

@MainActor
struct BreakThemeTests {
    private struct Dice: RandomNumberGenerator {
        var state: UInt64
        mutating func next() -> UInt64 {
            state = state &* 6_364_136_223_846_793_005 &+ 1_442_695_040_888_963_407
            return state
        }
    }

    // MARK: Taking turns

    @Test(arguments: [1, 2, 3, 4, 5] as [UInt64])
    func shuffledThemesAllShowBeforeAnyComesBack(seed: UInt64) {
        var dice = Dice(state: seed), rotation = ThemeRotation()
        var last: BreakTheme?
        for _ in 0..<6 {
            var round: Set<BreakTheme> = []
            for _ in BreakTheme.scenes {
                let theme = rotation.next(from: BreakTheme.scenes, shuffled: true, using: &dice)
                #expect(theme != last)
                last = theme
                round.insert(theme)
            }
            #expect(round == Set(BreakTheme.scenes))
        }
    }

    @Test func inOrderTheyFollowEachOtherAndGoRound() {
        var dice = Dice(state: 1), rotation = ThemeRotation()
        let chosen: [BreakTheme] = [.pond, .rain, .night]
        let shown = (0..<5).map { _ in rotation.next(from: chosen, shuffled: false, using: &dice) }
        #expect(shown == [.pond, .rain, .night, .pond, .rain])
    }

    @Test func aThemeYouTurnOffStopsShowing() {
        var dice = Dice(state: 7), rotation = ThemeRotation()
        _ = rotation.next(from: BreakTheme.scenes, shuffled: true, using: &dice)
        for _ in 0..<20 { #expect([.pond, .snow].contains(rotation.next(from: [.pond, .snow], shuffled: true, using: &dice))) }
        // With only one, it's that one every time.
        for _ in 0..<3 { #expect(rotation.next(from: [.rain], shuffled: true, using: &dice) == .rain) }
    }

    // MARK: What was chosen before

    @Test func anOldBackdropBecomesThemes() throws {
        let name = "eyezen.themes.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defer { defaults.removePersistentDomain(forName: name) }
        #expect(Preferences(defaults: defaults).breakThemes == BreakTheme.scenes)
        defaults.set("forest", forKey: "breakBackdrop")
        #expect(Preferences(defaults: defaults).breakThemes == BreakTheme.scenes)
        defaults.set("frosted", forKey: "breakBackdrop")
        #expect(Preferences(defaults: defaults).breakThemes == [.frosted])
        // What's chosen now wins, and a photo that's gone doesn't get a turn.
        let prefs = Preferences(defaults: defaults)
        prefs.breakThemes = [.photo, .deep]
        #expect(Preferences(defaults: defaults).breakThemes == [.photo, .deep])
        #expect(prefs.activeThemes == [.deep])
    }

    // MARK: Scenes

    /// Laptop, tall and very wide.
    private nonisolated static let grids = [(182, 114), (90, 150), (300, 110)]

    @Test(arguments: BreakTheme.scenes)
    @concurrent nonisolated func aSceneFillsTheScreenForAsLongAsItLasts(theme: BreakTheme) async throws {
        let scene = try #require(BreakScene.scene(theme))
        for (columns, rows) in Self.grids {
            for (t, length) in [(6.0, 20.0), (19, 20), (10, 900), (450, 900), (899, 900)] {
                let dots = draw(scene, columns, rows, t, length)
                #expect(dots.count > 60, "\(theme) at \(t) of \(length)")
                #expect(dots.count < 50_000, "\(theme) at \(t) of \(length)")
                #expect(dots.allSatisfy { $0.x.isFinite && $0.y.isFinite && $0.size.isFinite && $0.size < 6 })
            }
        }
    }

    /// Nothing jumps: from one frame to the next, the picture changes by very little of the most it ever lights.
    @Test(arguments: BreakTheme.scenes)
    @concurrent nonisolated func aSceneMovesSoftly(theme: BreakTheme) async throws {
        let scene = try #require(BreakScene.scene(theme))
        func lit(_ t: Double) -> Double { draw(scene, 182, 114, t, 20).reduce(0) { $0 + Double($1.size * $1.size) } }
        let most = stride(from: 3.0, to: 20, by: 1).map(lit).max() ?? 0
        for t in stride(from: 3.0, to: 20, by: 0.4) {
            #expect(abs(lit(t + 1 / 30) - lit(t)) < most * 0.012, "\(theme) at \(t)")
        }
    }

    @Test(arguments: BreakTheme.scenes)
    @concurrent nonisolated func aSceneArrivesAndLeavesLikeADimmer(theme: BreakTheme) async throws {
        let scene = try #require(BreakScene.scene(theme))
        #expect(draw(scene, 182, 114, 0, 20).isEmpty)
        #expect(draw(scene, 182, 114, 22.5, 20).isEmpty)
    }

    @Test(arguments: BreakTheme.scenes)
    func aSceneHasItsSound(theme: BreakTheme) throws {
        let scene = try #require(BreakScene.scene(theme))
        #expect(Bundle.main.url(forResource: scene.loop, withExtension: "m4a") != nil)
        #expect(Bundle.main.url(forResource: scene.tone.rawValue, withExtension: "m4a") != nil)
        for cue in scene.cues(0, 120) {
            #expect(Bundle.main.url(forResource: cue.sound, withExtension: "m4a") != nil)
            #expect((0...1).contains(cue.volume) && (-1...1).contains(cue.pan) && (0.5...2).contains(cue.rate))
        }
        #expect(Bundle.main.url(forResource: "bell", withExtension: "m4a") != nil)
    }

    /// Every loop goes round without a click, and nothing in it is loud enough to hurt with headphones on.
    @Test(arguments: BreakTheme.scenes)
    @concurrent nonisolated func aSceneIsGentleOnTheEars(theme: BreakTheme) async throws {
        let scene = try #require(BreakScene.scene(theme))
        for name in [scene.loop, scene.tone.rawValue] {
            let url = try #require(Bundle.main.url(forResource: name, withExtension: "m4a"))
            let file = try AVAudioFile(forReading: url)
            let whole = try #require(AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)))
            try file.read(into: whole)
            let loop = try #require(SceneSound.middle(of: whole))
            #expect((Double(loop.frameLength) / loop.format.sampleRate).truncatingRemainder(dividingBy: 1) == 0)
            for channel in 0..<Int(loop.format.channelCount) {
                let x = UnsafeBufferPointer(start: try #require(loop.floatChannelData)[channel], count: Int(loop.frameLength))
                #expect(x.allSatisfy { abs($0) < 0.2 })
                let steps = zip(x, x.dropFirst()).lazy.map { abs($0 - $1) }.max() ?? 0
                #expect(abs(x[0] - x[x.count - 1]) <= steps)
            }
        }
    }

    /// However the time is cut up, each drop is heard exactly once.
    @Test func everyDropIsHeardOnce() {
        let all = BreakScene.pond.cues(0, 60)
        #expect((24...34).contains(all.count))
        var pieces: [BreakScene.Cue] = []
        var t = 0.0
        while t < 60 {
            pieces += BreakScene.pond.cues(t, min(60, t + 0.12))
            t += 0.12
        }
        #expect(pieces == all)
    }

    // MARK: Sound

    /// Plugging headphones in stops the engine, which mustn't leave the rest of the break silent.
    @Test func aSceneCarriesOnWhenTheOutputChanges() async throws {
        let sound = SceneSound()
        guard sound.hasOutput else { return } // Some test machines have no sound.
        sound.start(.breath, volume: 0.0005, began: .now)
        for _ in 0..<80 where !sound.isPlaying { try await Task.sleep(for: .milliseconds(50)) }
        #expect(sound.isPlaying)
        sound.engine.stop()
        #expect(!sound.isPlaying)
        for _ in 0..<80 where !sound.isPlaying { try await Task.sleep(for: .milliseconds(50)) }
        #expect(sound.isPlaying)
        // And once the break is over, it stays quiet.
        sound.stop(over: 0)
        try await Task.sleep(for: .milliseconds(400))
        #expect(!sound.isPlaying)
    }

    /// One player lasts as long as the app, so a drop has to sound the same after any number of other scenes.
    @Test func dropsKeepTheirPitchAfterOtherScenes() async throws {
        let sound = SceneSound()
        guard sound.hasOutput else { return } // Some test machines have no sound.
        let url = try #require(Bundle.main.url(forResource: "drop-1", withExtension: "m4a"))
        let rate = try AVAudioFile(forReading: url).processingFormat.sampleRate
        for theme in BreakTheme.scenes.filter({ $0 != .pond }) + [.pond] {
            sound.start(try #require(BreakScene.scene(theme)), volume: 0.0005, began: .now)
            for _ in 0..<80 where !sound.isPlaying { try await Task.sleep(for: .milliseconds(50)) }
            #expect(sound.isPlaying)
        }
        #expect(sound.cueRate == rate)
        sound.stop(over: 0)
    }

    // MARK: On the graphics chip

    /// Draws a few dots the way the break screen does, and looks at the pixels.
    @Test func theGraphicsChipDrawsRoundDotsWhereTheyBelong() throws {
        guard let kit = MetalDots.shared else { return } // Some test machines have no graphics chip.
        let dots = [DotField.Dot(x: 2, y: 3, size: 1, color: 0xFFDC3D), DotField.Dot(x: 7.5, y: 1.5, size: 0.5, color: 0x25B35F)]
        let side = 100, pitch = 10.0
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .bgra8Unorm, width: side, height: side, mipmapped: false)
        descriptor.usage = [.renderTarget, .shaderRead]
        descriptor.storageMode = .shared
        let texture = try #require(kit.device.makeTexture(descriptor: descriptor))
        let buffer = try #require(kit.device.makeBuffer(bytes: dots, length: dots.count * MemoryLayout<DotField.Dot>.stride))
        let commands = try #require(kit.queue.makeCommandBuffer())
        kit.encode(dots.count, from: buffer, on: 0x17211C, size: CGSize(width: side, height: side), pitch: pitch, into: texture, with: commands)
        commands.commit()
        commands.waitUntilCompleted()
        #expect(commands.status == .completed)

        var pixels = [UInt8](repeating: 0, count: side * side * 4)
        texture.getBytes(&pixels, bytesPerRow: side * 4, from: MTLRegionMake2D(0, 0, side, side), mipmapLevel: 0)
        func color(_ x: Int, _ y: Int) -> UInt32 {
            let i = (y * side + x) * 4
            return UInt32(pixels[i + 2]) << 16 | UInt32(pixels[i + 1]) << 8 | UInt32(pixels[i])
        }
        #expect(color(20, 30) == 0xFFDC3D && color(23, 30) == 0xFFDC3D)
        #expect(color(75, 15) == 0x25B35F)
        // Round, not square, and nothing anywhere else.
        #expect(color(24, 34) == 0x17211C)
        #expect(color(75, 19) == 0x17211C && color(50, 50) == 0x17211C && color(20, 70) == 0x17211C)
    }

    // MARK: The heads-up

    @Test func theHeadsUpSaysHowLongInWords() {
        func wait(_ seconds: TimeInterval) -> String {
            HeadsUp(breakTitle: "Break", next: "", deadline: .now, length: seconds, snoozeMinutes: 5, colors: HeadsUpLook.cream.colors(for: .pond)).wait
        }
        #expect(wait(60) == "1 minute" && wait(120) == "2 minutes" && wait(30) == "30 seconds" && wait(90) == "90 seconds" && wait(1) == "1 second")
    }

    /// Whatever look or scene, its words can be read, and matching the scene means the scene's own colours.
    @Test func everyLookCanBeRead() {
        for look in HeadsUpLook.allCases {
            for theme in BreakTheme.allCases {
                let colors = look.colors(for: theme)
                #expect(contrast(colors.text, colors.ground) >= 4.5, "\(look) for \(theme)")
                if look == .scene, let scene = BreakScene.scene(theme) { #expect(colors.ground == scene.ground && colors.text == scene.text) }
            }
        }
    }

    private func contrast(_ a: UInt32, _ b: UInt32) -> Double {
        func light(_ color: UInt32) -> Double {
            let parts = [16, 8, 0].map { shift -> Double in
                let c = Double((color >> UInt32(shift)) & 255) / 255
                return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4)
            }
            return 0.2126 * parts[0] + 0.7152 * parts[1] + 0.0722 * parts[2]
        }
        let (x, y) = (light(a), light(b))
        return (max(x, y) + 0.05) / (min(x, y) + 0.05)
    }

    // MARK: Room for the guide

    @Test func aGuideHasTheMiddleToItself() {
        var field = DotField(columns: 100, rows: 60, time: 5)
        field.quiet = [DotField.Quiet(strength: 1)]
        for y in 0..<60 { for x in 0..<100 { field.dot(Double(x), Double(y), 0.5, Ink.cream) } }
        #expect(!field.dots.contains { abs($0.x - 50) < 10 && abs($0.y - 30) < 8 })
        #expect(field.dots.contains { $0.x < 5 && $0.size == 0.5 })
    }

    private nonisolated func draw(_ scene: BreakScene, _ columns: Int, _ rows: Int, _ t: Double, _ length: Double) -> [DotField.Dot] {
        var field = DotField(columns: columns, rows: rows, time: t)
        scene.draw(&field, BreakScene.Moment(t: t, length: length))
        return field.dots
    }
}
