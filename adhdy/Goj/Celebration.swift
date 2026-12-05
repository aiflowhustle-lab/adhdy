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
        GojAudio.queue.async { [self] in
            guard let player else { return }
            player.currentTime = 0
            player.play()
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

private struct ConfettiPieces: View {
    let size: CGSize
    let count: Int
    @State private var fired = false
    @State private var pieces: [Piece] = []

    struct Piece: Identifiable {
        let id = UUID()
        let startX: CGFloat, endX: CGFloat, endY: CGFloat
        let spin: Double, delay: Double
        let color: Color
        let w: CGFloat, h: CGFloat
    }

    private static let colors: [Color] = [
        Color(hex: 0xFFD66B), Color(hex: 0xFF9F8A), Color(hex: 0x9BE3C9),
        Color(hex: 0xC9B6F0), Color(hex: 0x3FA9F5), Color(hex: 0xFFB3C6),
    ]

    var body: some View {
        ZStack {
            ForEach(pieces) { p in
                RoundedRectangle(cornerRadius: 2)
                    .fill(p.color)
                    .frame(width: p.w, height: p.h)
                    .rotationEffect(.degrees(fired ? p.spin : 0))
                    .position(x: fired ? p.endX : p.startX, y: fired ? p.endY : size.height * 0.55)
                    .opacity(fired ? 0 : 1)
                    .animation(.easeOut(duration: 1.3).delay(p.delay), value: fired)
            }
        }
        .onAppear {
            pieces = (0..<count).map { _ in
                let start = size.width * CGFloat.random(in: 0.35...0.65)
                return Piece(startX: start,
                             endX: start + CGFloat.random(in: -size.width * 0.55...size.width * 0.55),
                             endY: CGFloat.random(in: size.height * 0.05...size.height * 0.75),
                             spin: Double.random(in: 180...720),
                             delay: Double.random(in: 0...0.12),
                             color: Self.colors.randomElement()!,
                             w: CGFloat.random(in: 7...11), h: CGFloat.random(in: 5...8))
            }
            DispatchQueue.main.async { fired = true }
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
