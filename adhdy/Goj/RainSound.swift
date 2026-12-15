import Combine
import AVFoundation

/// Soft rain for Focus. The sound is made in code (filtered noise plus a few drops),
/// so there's no audio file and no licence to worry about.
/// It follows the silent switch, like the chime.
final class RainSound: ObservableObject {
    static let shared = RainSound()

    @Published private(set) var isPlaying = false

    // The engine and its nodes are only touched on GojAudio.queue (off the main thread).
    private let engine = AVAudioEngine()
    private var source: AVAudioSourceNode?
    private let eq = AVAudioUnitEQ(numberOfBands: 2)

    private init() {}

    func toggle() { isPlaying ? stop() : start() }

    /// Main-thread API. The button flips at once; the audio work happens on GojAudio.queue.
    func start() {
        guard !isPlaying else { return }
        isPlaying = true
        GojAudio.queue.async { [self] in
            GojAudio.prepareSession()
            try? AVAudioSession.sharedInstance().setActive(true)
            if source == nil { build() }
            engine.mainMixerNode.outputVolume = 0
            do {
                try engine.start()
            } catch {
                DispatchQueue.main.async { self.isPlaying = false }
                return
            }
            fade(to: 0.55)
        }
    }

    func stop() {
        guard isPlaying else { return }
        isPlaying = false
        GojAudio.queue.async { [self] in
            fade(to: 0) { [weak self] in
                guard let self else { return }
                DispatchQueue.main.async {
                    guard !self.isPlaying else { return }
                    GojAudio.queue.async { self.engine.pause() }
                }
            }
        }
    }

    private func build() {
        let format = engine.outputNode.inputFormat(forBus: 0)
        let sampleRate = format.sampleRate > 0 ? format.sampleRate : 44_100
        let mono = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!

        // Noise state lives in the render block.
        var brown: Float = 0
        var pink: (Float, Float, Float) = (0, 0, 0)
        var drop: Float = 0
        var dropDecay: Float = 0.999

        let node = AVAudioSourceNode(format: mono) { _, _, frameCount, bufferList -> OSStatus in
            let buffers = UnsafeMutableAudioBufferListPointer(bufferList)
            for frame in 0..<Int(frameCount) {
                let white = Float.random(in: -1...1)
                brown = (brown + white * 0.02) * 0.995
                pink.0 = 0.997 * pink.0 + white * 0.029591
                pink.1 = 0.985 * pink.1 + white * 0.032534
                pink.2 = 0.950 * pink.2 + white * 0.048056
                let pinkValue = pink.0 + pink.1 + pink.2 + white * 0.05
                // Now and then a soft drop.
                if Float.random(in: 0...1) < 0.00025 {
                    drop = Float.random(in: 0.08...0.22)
                    dropDecay = Float.random(in: 0.994...0.998)
                }
                drop *= dropDecay
                let sample = brown * 1.6 + pinkValue * 0.35 + white * drop
                for buffer in buffers {
                    buffer.mData?.assumingMemoryBound(to: Float.self)[frame] = sample * 0.5
                }
            }
            return noErr
        }

        // Take the hiss off the top and the rumble off the bottom.
        eq.bands[0].filterType = .lowPass
        eq.bands[0].frequency = 3_200
        eq.bands[0].bypass = false
        eq.bands[1].filterType = .highPass
        eq.bands[1].frequency = 120
        eq.bands[1].bypass = false

        engine.attach(node)
        engine.attach(eq)
        engine.connect(node, to: eq, format: mono)
        engine.connect(eq, to: engine.mainMixerNode, format: mono)
        source = node
    }

    private func fade(to target: Float, then done: (() -> Void)? = nil) {
        let start = engine.mainMixerNode.outputVolume
        let steps = 20
        for i in 1...steps {
            GojAudio.queue.asyncAfter(deadline: .now() + 0.04 * Double(i)) { [weak self] in
                guard let self else { return }
                self.engine.mainMixerNode.outputVolume = start + (target - start) * Float(i) / Float(steps)
                if i == steps { done?() }
            }
        }
    }
}
