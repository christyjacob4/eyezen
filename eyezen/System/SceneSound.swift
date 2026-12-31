import AVFoundation

/// A break scene's sound: a soft tone and its own loop, which fade in and out with it, and the small sounds that
/// belong to a moment, such as a drop landing in the pond.
final class SceneSound {
    let engine = AVAudioEngine()
    private let bed = AVAudioPlayerNode()
    private let tone = AVAudioPlayerNode()
    /// Enough for the drops that can still be heard at once.
    private let voices = (0..<6).map { _ in (player: AVAudioPlayerNode(), speed: AVAudioUnitVarispeed()) }
    private var turn = 0
    /// The sounds of the scene that's playing, and no others.
    private var buffers: [String: AVAudioPCMBuffer] = [:]
    private var work: Task<Void, Never>?
    private var fading: Task<Void, Never>?

    /// False on a Mac with nothing to play sound on, where the engine can't be set up at all.
    var hasOutput: Bool { engine.outputNode.outputFormat(forBus: 0).sampleRate > 0 }
    var isPlaying: Bool { engine.isRunning && bed.isPlaying }
    /// How many of a scene's small sounds have been played.
    private(set) var cuesPlayed = 0
    /// The sample rate the small sounds are played at, which has to be their own or they come out at the wrong pitch.
    var cueRate: Double { voices[0].player.outputFormat(forBus: 0).sampleRate }

    /// Plays a scene's sound for a break that began at `began`.
    func start(_ scene: BreakScene, volume: Double, withTone: Bool = true, began: Date) {
        stop(over: 0)
        buffers = [:]
        guard volume > 0 else { return }
        work = Task { [weak self] in
            // Reading a file takes a moment, so it's done off the main thread, while the scene is arriving.
            let names = [scene.loop, scene.tone.rawValue] + Set(scene.cues(0, 60).map(\.sound))
            for (i, name) in names.enumerated() {
                let read = await Self.read(name, loops: i < 2)
                guard !Task.isCancelled else { return }
                self?.buffers[name] = read?.buffer
            }
            let tone = withTone ? scene.tone.rawValue : nil
            guard !Task.isCancelled, let self, self.connect(loop: scene.loop, tone: tone) else { return }
            self.fade(to: Float(volume), over: 2.5)
            await self.follow(scene, began: began) {
                if self.connect(loop: scene.loop, tone: tone) { self.fade(to: Float(volume), over: 1) }
            }
        }
    }

    func stop(over seconds: Double = 1.4) {
        work?.cancel()
        work = nil
        guard engine.isRunning else { return }
        guard seconds > 0 else { return silence() }
        fade(to: 0, over: seconds) { [weak self] in self?.silence() }
    }

    // MARK: Playing

    private func connect(loop: String, tone toneName: String?) -> Bool {
        guard let sound = buffers[loop], hasOutput else { return false }
        let mixer = engine.mainMixerNode
        if bed.engine == nil {
            engine.attach(bed)
            engine.attach(tone)
            for voice in voices {
                engine.attach(voice.player)
                engine.attach(voice.speed)
            }
        }
        engine.connect(bed, to: mixer, format: sound.format)
        let hum = toneName.flatMap { buffers[$0] }
        if let hum { engine.connect(tone, to: mixer, format: hum.format) }
        for voice in voices {
            // The small sounds share a format of their own.
            let format = buffers.first { $0.key != loop && !$0.key.hasPrefix("tone") }?.value.format ?? sound.format
            engine.connect(voice.player, to: voice.speed, format: format)
            engine.connect(voice.speed, to: mixer, format: format)
        }
        mixer.outputVolume = 0
        do { try engine.start() } catch { return false }
        // Whatever was still waiting to be played, if the engine stopped by itself.
        bed.stop()
        tone.stop()
        bed.scheduleBuffer(sound, at: nil, options: .loops)
        bed.play()
        if let hum {
            tone.scheduleBuffer(hum, at: nil, options: .loops)
            tone.play()
        }
        return true
    }

    /// Plays each moment's sound as it comes, a little ahead so it lands on time. macOS stops the engine when the
    /// output changes, as when headphones are plugged in; `restart` is for picking the sound up again.
    private func follow(_ scene: BreakScene, began: Date, restart: () -> Void) async {
        var heard = Date.now.timeIntervalSince(began)
        while !Task.isCancelled {
            if !engine.isRunning { restart() }
            let now = Date.now.timeIntervalSince(began), ahead = now + 0.3
            for cue in scene.cues(heard, ahead) { play(cue, in: max(0, cue.at - now)) }
            heard = ahead
            try? await Task.sleep(for: .milliseconds(120))
        }
    }

    private func play(_ cue: BreakScene.Cue, in seconds: Double) {
        guard let sound = buffers[cue.sound], engine.isRunning else { return }
        let voice = voices[turn]
        turn = (turn + 1) % voices.count
        cuesPlayed += 1
        voice.player.stop()
        voice.speed.rate = Float(cue.rate)
        voice.player.volume = Float(cue.volume)
        voice.player.pan = Float(max(-1, min(1, cue.pan)))
        voice.player.scheduleBuffer(sound, at: nil)
        voice.player.play(at: AVAudioTime(hostTime: mach_absolute_time() + AVAudioTime.hostTime(forSeconds: seconds)))
    }

    private func fade(to volume: Float, over seconds: Double, then finish: (() -> Void)? = nil) {
        fading?.cancel()
        let mixer = engine.mainMixerNode, from = mixer.outputVolume
        fading = Task {
            let steps = max(1, Int(seconds * 40))
            for step in 1...steps {
                try? await Task.sleep(for: .milliseconds(25))
                if Task.isCancelled { return }
                let t = Double(step) / Double(steps)
                mixer.outputVolume = from + (volume - from) * Float(smooth(t))
            }
            finish?()
        }
    }

    private func silence() {
        fading?.cancel()
        bed.stop()
        tone.stop()
        for voice in voices { voice.player.stop() }
        engine.stop()
        buffers = [:]
    }

    // MARK: Files

    /// A buffer is filled once and only read afterwards, so it can cross threads.
    private nonisolated struct Sound: @unchecked Sendable { let buffer: AVAudioPCMBuffer }

    /// Seconds of itself a loop has again at each end, because compressing spoils the ends of a file and the join would
    /// click. The middle, a whole number of seconds, is what goes round, and its last moments fade into the copy before its start.
    nonisolated static let spare = 0.25

    @concurrent private nonisolated static func read(_ name: String, loops: Bool) async -> Sound? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "m4a"), let file = try? AVAudioFile(forReading: url),
              let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)),
              (try? file.read(into: buffer)) != nil
        else { return nil }
        return Sound(buffer: loops ? middle(of: buffer) ?? buffer : buffer)
    }
    nonisolated static func middle(of buffer: AVAudioPCMBuffer) -> AVAudioPCMBuffer? {
        let rate = buffer.format.sampleRate, start = Int(spare * rate)
        let length = Int((Double(buffer.frameLength) / rate).rounded(.down) * rate)
        guard length > 0, start + length <= Int(buffer.frameLength), let from = buffer.floatChannelData,
              let part = AVAudioPCMBuffer(pcmFormat: buffer.format, frameCapacity: AVAudioFrameCount(length)), let to = part.floatChannelData
        else { return nil }
        part.frameLength = AVAudioFrameCount(length)
        let blend = Int(0.05 * rate)
        for channel in 0..<Int(buffer.format.channelCount) {
            to[channel].update(from: from[channel] + start, count: length)
            for i in 0..<blend {
                let at = length - blend + i
                to[channel][at] += (from[channel][start - blend + i] - to[channel][at]) * Float(i) / Float(blend)
            }
        }
        return part
    }
}
