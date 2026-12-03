import SwiftUI
import UIKit
import Observation

// MARK: - Reaction controller (a tiny "state machine" for Jo)

/// Plays Jo's reactions. Every clip starts and ends on the same neutral pose,
/// so idle → reaction → idle flows without jumps; switches also cross-fade.
///
/// Frames live in `Resources/JoClipboard/` as transparent PNGs:
///   jo_idle_000…047      (12 fps, 4 s loop: tail swish, blinks, ear twitch, glance)
///   jo_tilt_000…021      (24 fps, curious head tilt when a new question appears)
///   jo_write_000…021     (24 fps, 0.9 s: a quick private scribble on the black clipboard)
@MainActor
@Observable
final class JoController {
    enum Clip: String {
        case idle, tilt, write

        var fps: Double { self == .idle ? 12 : 24 }
        var frameCount: Int {
            switch self {
            case .idle: return 48
            case .tilt: return 22
            case .write: return 22
            }
        }
        var duration: Double { Double(frameCount) / fps }
    }

    private(set) var clip: Clip = .idle
    private(set) var clipStart = Date()
    private(set) var fadeFrom: String?
    private(set) var fadeStart = Date()
    private var endTask: Task<Void, Never>?

    static let fadeDuration = 0.12

    /// - Parameter onlyIfIdle: skip if Jo is busy (used for the small "new question" tilt).
    func play(_ newClip: Clip, onlyIfIdle: Bool = false) {
        if onlyIfIdle && clip != .idle { return }
        let now = Date()
        fadeFrom = frameName(at: now)
        fadeStart = now
        clip = newClip
        clipStart = now
        feedback(for: newClip)

        endTask?.cancel()
        guard newClip != .idle else { return }
        let seconds = newClip.duration
        endTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            guard let self, !Task.isCancelled else { return }
            // clips end on the neutral pose = idle frame 0, so no fade needed
            self.fadeFrom = nil
            self.clip = .idle
            self.clipStart = Date()
        }
    }

    func frameName(at date: Date) -> String {
        if UIAccessibility.isReduceMotionEnabled { return "jo_idle_000" }
        let f = Int(date.timeIntervalSince(clipStart) * clip.fps)
        let index: Int
        if clip == .idle {
            index = ((f % clip.frameCount) + clip.frameCount) % clip.frameCount
        } else {
            index = min(max(f, 0), clip.frameCount - 1)
        }
        return "jo_\(clip.rawValue)_" + String(format: "%03d", index)
    }

    private func feedback(for clip: Clip) {
        if clip == .write { UIImpactFeedbackGenerator(style: .light).impactOccurred() }   // light tap, no sound
    }
}

// MARK: - Header view

/// Jo peeking above the quiz sheet with a clipboard (back facing the user).
struct JoClipboardHeader: View {
    let jo: JoController
    @State private var bob = false

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { context in
            let name = jo.frameName(at: context.date)
            ZStack {
                if let image = JoFrames.image(name) {
                    Image(uiImage: image).resizable().interpolation(.high).scaledToFit()
                }
                // short cross-fade from whatever was on screen when a reaction started
                if let from = jo.fadeFrom {
                    let progress = context.date.timeIntervalSince(jo.fadeStart) / JoController.fadeDuration
                    if progress < 1, let image = JoFrames.image(from) {
                        Image(uiImage: image).resizable().interpolation(.high).scaledToFit()
                            .opacity(1 - progress)
                    }
                }
            }
        }
        .offset(y: bob ? -2 : 2)
        .rotationEffect(.degrees(bob ? 0.6 : -0.6), anchor: .bottom)
        .onAppear {
            guard !UIAccessibility.isReduceMotionEnabled else { return }
            withAnimation(.easeInOut(duration: 1.25).repeatForever(autoreverses: true)) { bob = true }
        }
        .accessibilityHidden(true)
    }
}

// MARK: - Frame loading

/// Frames are decoded on demand and never cached, so memory stays low
/// (one decoded frame is ~1.8 MB; the whole set would be ~290 MB).
@MainActor
enum JoFrames {
    static func image(_ name: String) -> UIImage? {
        let path = Bundle.main.path(forResource: name, ofType: "png")
            ?? Bundle.main.path(forResource: name, ofType: "png", inDirectory: "JoClipboard")
        guard let path else { return nil }
        return UIImage(contentsOfFile: path)
    }
}

#Preview {
    struct Demo: View {
        @State private var jo = JoController()
        var body: some View {
            VStack(spacing: 16) {
                JoClipboardHeader(jo: jo)
                    .frame(width: 200, height: 203)
                HStack {
                    Button("Tilt") { jo.play(.tilt) }
                    Button("Write") { jo.play(.write) }
                }
            }
            .padding()
        }
    }
    return Demo()
}
