import Combine
import AVFoundation

/// Soft sounds for Sit with Mei, all made in code (filtered noise plus a few events), so there
/// are no audio files and no licences: rain (from the first Focus screen), café, keyboard and
/// fireplace (owner picked "focus sounds", 2026-12-15). Ambient session, so the silent switch
/// mutes them. The engine and nodes are only touched on `GojAudio.queue`.
final class FocusSound: ObservableObject {
    enum Kind: String, CaseIterable, Identifiable {
        case rain, cafe, keyboard, fire
        var id: String { rawValue }
        var title: String {
            switch self {
            case .rain: return "Rain"
            case .cafe: return "Café"
            case .keyboard: return "Typing"
            case .fire: return "Fire"
            }
        }
        var symbol: String {
            switch self {
            case .rain: return "cloud.rain.fill"
            case .cafe: return "cup.and.saucer.fill"
            case .keyboard: return "keyboard.fill"
            case .fire: return "flame.fill"
            }
        }
        /// Where the hiss is cut off.
        fileprivate var top: Float {
            switch self {
            case .rain: return 3_200
            case .cafe: return 1_600
            case .keyboard: return 5_000
            case .fire: return 2_400
            }
        }
    }

    static let shared = FocusSound()
    static let kindKey = "goj.focus.sound"

    @Published private(set) var playing: Kind?

    private let engine = AVAudioEngine()
    private var source: AVAudioSourceNode?
    private let eq = AVAudioUnitEQ(numberOfBands: 2)
    /// Read by the render block; a plain box so switching sounds needs no rebuild.
    private final class Box { var kind: Kind = .rain }
    private let box = Box()

    private init() {}

    /// Main-thread API: plays this sound, or stops it if it is the one playing.
    func toggle(_ kind: Kind) {
        if playing == kind { stop() } else { play(kind) }
    }

    func play(_ kind: Kind) {
        let wasOn = playing != nil
        playing = kind
        UserDefaults.standard.set(kind.rawValue, forKey: Self.kindKey)
        GojAudio.queue.async { [self] in
            GojAudio.prepareSession()
            try? AVAudioSession.sharedInstance().setActive(true)
            if source == nil { build() }
            box.kind = kind
            eq.bands[0].frequency = kind.top
            if !wasOn {
                engine.mainMixerNode.outputVolume = 0
                do { try engine.start() } catch {
                    DispatchQueue.main.async { self.playing = nil }
                    return
                }
            }
            fade(to: 0.55)
        }
    }

    func stop() {
        guard playing != nil else { return }
        playing = nil
        GojAudio.queue.async { [self] in
            fade(to: 0) { [weak self] in
                guard let self else { return }
                DispatchQueue.main.async {
                    guard self.playing == nil else { return }
                    GojAudio.queue.async { self.engine.pause() }
                }
            }
        }
    }

    private func build() {
        let format = engine.outputNode.inputFormat(forBus: 0)
        let sampleRate = format.sampleRate > 0 ? format.sampleRate : 44_100
        let mono = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        let sr = Float(sampleRate)
        let box = self.box

        var brown: Float = 0
        var pink: (Float, Float, Float) = (0, 0, 0)
        var hit: Float = 0, hitDecay: Float = 0.999      // drops, clicks, crackles
        var tone: Float = 0, tonePhase: Float = 0, toneStep: Float = 0   // a cup's soft clink
        var burst = 0                                    // keys left in a typing burst
        var gap = 0                                      // samples to the next key

        let node = AVAudioSourceNode(format: mono) { _, _, frameCount, bufferList -> OSStatus in
            let buffers = UnsafeMutableAudioBufferListPointer(bufferList)
            let kind = box.kind
            for frame in 0..<Int(frameCount) {
                let white = Float.random(in: -1...1)
                brown = (brown + white * 0.02) * 0.995
                pink.0 = 0.997 * pink.0 + white * 0.029591
                pink.1 = 0.985 * pink.1 + white * 0.032534
                pink.2 = 0.950 * pink.2 + white * 0.048056
                let pinkValue = pink.0 + pink.1 + pink.2 + white * 0.05
                var sample: Float = 0
                switch kind {
                case .rain:
                    if Float.random(in: 0...1) < 0.00025 {
                        hit = Float.random(in: 0.08...0.22); hitDecay = Float.random(in: 0.994...0.998)
                    }
                    hit *= hitDecay
                    sample = brown * 1.6 + pinkValue * 0.35 + white * hit
                case .cafe:
                    // A low murmur that swells, and now and then a cup set down.
                    if tone < 0.001, Float.random(in: 0...1) < 0.00004 {
                        tone = Float.random(in: 0.05...0.09)
                        toneStep = 2 * .pi * Float.random(in: 1_900...2_600) / sr
                    }
                    tonePhase += toneStep
                    if tonePhase > 2 * .pi { tonePhase -= 2 * .pi }
                    tone *= 0.9993
                    sample = brown * 2.2 + pinkValue * 0.25 + sin(tonePhase) * tone
                case .keyboard:
                    // Bursts of soft key taps with pauses between.
                    if gap > 0 { gap -= 1 } else {
                        if burst > 0 {
                            burst -= 1
                            hit = Float.random(in: 0.12...0.25); hitDecay = 0.985
                            gap = Int(sr * Float.random(in: 0.07...0.19))
                        } else {
                            burst = Int.random(in: 6...22)
                            gap = Int(sr * Float.random(in: 0.6...2.4))
                        }
                    }
                    hit *= hitDecay
                    sample = pinkValue * 0.12 + white * hit
                case .fire:
                    // A warm rumble with crackles, and a bigger pop once in a while.
                    let r = Float.random(in: 0...1)
                    if r < 0.0006 { hit = Float.random(in: 0.08...0.2); hitDecay = 0.97 }
                    else if r < 0.00062 { hit = 0.35; hitDecay = 0.985 }
                    hit *= hitDecay
                    sample = brown * 2.0 + pinkValue * 0.15 + white * hit
                }
                for buffer in buffers {
                    buffer.mData?.assumingMemoryBound(to: Float.self)[frame] = sample * 0.5
                }
            }
            return noErr
        }

        eq.bands[0].filterType = .lowPass
        eq.bands[0].frequency = box.kind.top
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
