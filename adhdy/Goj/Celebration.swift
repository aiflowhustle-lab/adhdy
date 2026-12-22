import SwiftUI
import AVFoundation
import UIKit

// MARK: - Audio

/// All audio session and player work runs here, off the main thread, so it can't freeze the UI.
enum GojAudio {
    static let queue = DispatchQueue(label: "goj.audio", qos: .userInitiated)

    private static var sessionReady = false

    /// Sets the ambient category once (follows the silent switch, mixes with other audio). Call on `queue`.
    static func prepareSession() {
        dispatchPrecondition(condition: .onQueue(queue))
        guard !sessionReady else { return }
        try? AVAudioSession.sharedInstance().setCategory(.ambient, options: [.mixWithOthers])
        sessionReady = true
    }
}

// MARK: - Chime

/// Plays the soft two-note chime (Sounds/chime.wav). Respects the silent switch.
final class Chime {
    static let shared = Chime()
    private var player: AVAudioPlayer?     // only touched on GojAudio.queue

    private init() {
        GojAudio.queue.async { [self] in
            GojAudio.prepareSession()
            if let url = Bundle.main.url(forResource: "chime", withExtension: "wav") {
                player = try? AVAudioPlayer(contentsOf: url)
                player?.volume = 0.6
                player?.prepareToPlay()
            }
        }
    }

    func play() {
        guard GojPrefs.soundsOn else { return }
        GojAudio.queue.async { [self] in
            guard let player else { return }
            player.currentTime = 0
            player.play()
        }
    }
}

// MARK: - Chore Wheel sounds

/// The Chore Wheel's tick (one per slice passing the pointer) and landing chime
/// (Sounds/wheel_tick.wav, wheel_land.wav, synthesized by design/chore-wheel/sounds/make_wheel_sounds.py).
/// Ticks rotate through a few players so fast ticks overlap instead of cutting each other off.
/// Respects the silent switch (ambient session).
final class WheelSounds {
    static let shared = WheelSounds()
    private var ticks: [AVAudioPlayer] = []      // only touched on GojAudio.queue
    private var next = 0
    private var land: AVAudioPlayer?
    private var scratches: [AVAudioPlayer] = []  // Lucky Paw card
    private var nextScratch = 0

    private init() {
        GojAudio.queue.async { [self] in
            GojAudio.prepareSession()
            if let url = Bundle.main.url(forResource: "wheel_tick", withExtension: "wav") {
                ticks = (0..<4).compactMap { _ in
                    let p = try? AVAudioPlayer(contentsOf: url)
                    p?.volume = 0.15
                    p?.prepareToPlay()
                    return p
                }
            }
            if let url = Bundle.main.url(forResource: "scratch_soft", withExtension: "wav") {
                scratches = (0..<4).compactMap { _ in
                    let p = try? AVAudioPlayer(contentsOf: url)
                    p?.volume = 0.2
                    p?.prepareToPlay()
                    return p
                }
            }
            if let url = Bundle.main.url(forResource: "wheel_land", withExtension: "wav") {
                land = try? AVAudioPlayer(contentsOf: url)
                land?.volume = 0.25
                land?.prepareToPlay()
            }
        }
    }

    /// Call once when the wheel screen appears, so the first tick isn't late.
    func warmUp() { _ = WheelSounds.shared }

    func tick() {
        guard GojPrefs.soundsOn else { return }
        GojAudio.queue.async { [self] in
            guard !ticks.isEmpty else { return }
            let p = ticks[next % ticks.count]
            next += 1
            p.currentTime = 0
            p.play()
        }
    }

    /// The soft "shh" of the Lucky Paw card being scratched.
    func scratch() {
        guard GojPrefs.soundsOn else { return }
        GojAudio.queue.async { [self] in
            guard !scratches.isEmpty else { return }
            let p = scratches[nextScratch % scratches.count]
            nextScratch += 1
            p.currentTime = 0
            p.play()
        }
    }

    func landed() {
        guard GojPrefs.soundsOn else { return }
        GojAudio.queue.async { [self] in
            guard let land else { return }
            land.currentTime = 0
            land.play()
        }
    }
}

// MARK: - Moment sounds

/// The small sounds of big moments (Sounds/moment.wav, gift_open.wav, outfit_on.wav, synthesized by
/// design/sounds/make_goj_sounds.py): sine only and quiet, like the rest. Respects the silent switch.
final class GojSounds {
    static let shared = GojSounds()
    enum Sound: String, CaseIterable {
        case moment, giftOpen = "gift_open", outfitOn = "outfit_on"
        // The streak celebration (StreakPush.swift; owner asked for light sounds there, 2026-12-16).
        case peep = "streak_peep", nudge = "streak_nudge", fall = "streak_fall", streakLand = "streak_land", shades = "streak_shades"
        var volume: Float {
            switch self {
            case .moment: return 0.3
            case .giftOpen: return 0.22
            case .outfitOn: return 0.2
            case .peep: return 0.12
            case .nudge: return 0.2
            case .fall: return 0.12
            case .streakLand: return 0.28
            case .shades: return 0.12
            }
        }
    }
    private var players: [Sound: AVAudioPlayer] = [:]     // only touched on GojAudio.queue

    private init() {
        GojAudio.queue.async { [self] in
            GojAudio.prepareSession()
            for sound in Sound.allCases {
                guard let url = Bundle.main.url(forResource: sound.rawValue, withExtension: "wav"),
                      let p = try? AVAudioPlayer(contentsOf: url) else { continue }
                p.volume = sound.volume
                p.prepareToPlay()
                players[sound] = p
            }
        }
    }

    func play(_ sound: Sound) {
        guard GojPrefs.soundsOn else { return }
        GojAudio.queue.async { [self] in
            guard let p = players[sound] else { return }
            p.currentTime = 0
            p.play()
        }
    }
}

// Haptics lives in OnboardingTheme.swift.

// MARK: - Confetti

/// A one-shot confetti burst. Change `trigger` to fire it again.
struct ConfettiBurst: View {
    var trigger: Int
    var count = 36

    var body: some View {
        GeometryReader { geo in
            ZStack {
                if trigger > 0 {
                    ConfettiPieces(size: geo.size, count: count)
                        .id(trigger)        // new id = new burst
                }
            }
        }
        .allowsHitTesting(false)
    }
}

/// Thrown up from behind the middle, turning as they come down (2026-12-21; before, every piece waited
/// on one line first, which showed as a coloured stripe). A piece's place follows from the time alone.
private struct ConfettiPieces: View {
    let size: CGSize
    let count: Int
    @State private var start = Date()
    @State private var over = false
    @State private var pieces: [Piece] = []
    private static let life = 1.5

    struct Piece {
        let x: CGFloat, y: CGFloat          // where it starts
        let vx: CGFloat, vy: CGFloat        // points a second
        let delay: Double, spin: Double, flip: Double, phase: Double
        let color: Color
        let w: CGFloat, h: CGFloat
    }

    private static let colors: [Color] = [
        Color(hex: 0xFFD66B), Color(hex: 0xFF9F8A), Color(hex: 0x9BE3C9),
        Color(hex: 0xC9B6F0), Color(hex: 0x3FA9F5), Color(hex: 0xFFB3C6),
    ]

    var body: some View {
        let thrown = pieces      // read here: a canvas alone does not notice when they are made
        return TimelineView(Beat(fps: 60, paused: over)) { tl in
            let now = tl.date.timeIntervalSince(start)
            Canvas { ctx, sz in
                for p in thrown {
                    let t = now - p.delay
                    guard t > 0, t < Self.life else { continue }
                    // The air slows the throw; then the piece sinks.
                    let drag = (1 - exp(-3.2 * t)) / 3.2
                    let x = p.x + p.vx * drag + 7 * sin(t * 5 + p.phase)
                    let y = p.y + p.vy * drag + size.height * 0.24 * t * t
                    var c = ctx
                    c.opacity = min(1, t / 0.06) * min(1, (Self.life - t) / 0.55)
                    c.translateBy(x: x, y: y)
                    c.rotate(by: .degrees(p.spin * t))
                    let grow = min(1, 0.3 + t / 0.12)
                    c.scaleBy(x: grow, y: grow * max(0.15, abs(cos(p.flip * t + p.phase))))
                    c.fill(Path(roundedRect: CGRect(x: -p.w / 2, y: -p.h / 2, width: p.w, height: p.h), cornerRadius: 2),
                           with: .color(p.color))
                }
            }
        }
        .task {
            pieces = (0..<count).map { _ in
                let angle = Double.random(in: -80...80) * .pi / 180          // from straight up
                let force = size.height * CGFloat.random(in: 0.9...2.3)
                return Piece(x: size.width * .random(in: 0.42...0.58), y: size.height * .random(in: 0.5...0.62),
                             vx: sin(angle) * force * 1.25, vy: -cos(angle) * force,
                             delay: .random(in: 0...0.1), spin: .random(in: -260...260), flip: .random(in: 5...10),
                             phase: .random(in: 0...6.28), color: Self.colors.randomElement()!,
                             w: .random(in: 7...11), h: .random(in: 5...8))
            }
            start = Date()
            try? await Task.sleep(for: .seconds(Self.life + 0.2))
            over = true
        }
    }
}

// MARK: - "+5 paws" badge

struct PawsBadge: View {
    var amount: Int

    var body: some View {
        HStack(spacing: 4) {
            Image("icon-paw").resizable().frame(width: 22, height: 22)
            Text("+\(amount) paws").font(Theme.font(15, .heavy))
        }
        .foregroundStyle(Theme.link)
        .padding(.leading, 6)
        .padding(.trailing, 10)
        .padding(.vertical, 4)
        .background(Capsule().fill(Color.white).shadow(color: Theme.shadow, radius: 8, x: 0, y: 4))
    }
}
