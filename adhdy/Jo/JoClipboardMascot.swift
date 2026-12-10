import SwiftUI
import UIKit
import Observation

// MARK: - Jo mascot (white cat with a black clipboard)
//
// Frames: `JoClipboard/*.webp` (51 transparent, lossless WebP files, 600×611 px).
// Identical frames are stored once; `JoFrameTable` maps every frame of every clip to a file.
// iOS 14+ decodes WebP natively.

// MARK: - Reaction controller

/// Plays Jo's reactions. Every clip starts and ends on the same neutral pose,
/// and the idle loop only blinks / twitches an ear / glances, so switching
/// from idle to a reaction at any moment is a clean cut (no double images).
@MainActor
@Observable
final class JoController {
    enum Clip: String {
        case idle, tilt, write

        var fps: Double { self == .idle ? 12 : 24 }
        var frames: [String] {
            switch self {
            case .idle: return JoFrameTable.idle
            case .tilt: return JoFrameTable.tilt
            case .write: return JoFrameTable.write
            }
        }
        var duration: Double { Double(frames.count) / fps }
    }

    private(set) var clip: Clip = .idle
    private(set) var clipStart = Date()
    private var endTask: Task<Void, Never>?
    /// A still pose shown in place of the clips for a moment (owner's four quiz pictures, 2026-12-09:
    /// QuizThink, QuizNod, QuizHeart, QuizWow; same canvas as the frames).
    private(set) var pose: String?
    private var poseTask: Task<Void, Never>?

    /// Holds a pose, then goes back to the idle loop. Skipped while a clip plays if `onlyIfIdle`.
    func hold(_ asset: String, seconds: Double, onlyIfIdle: Bool = false) {
        if onlyIfIdle && (clip != .idle || pose != nil) { return }
        poseTask?.cancel()
        pose = asset
        poseTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            guard let self, !Task.isCancelled else { return }
            self.pose = nil
            self.clipStart = Date()
        }
    }

    /// - Parameter onlyIfIdle: skip if Jo is busy (used for the "new question" tilt).
    func play(_ newClip: Clip, onlyIfIdle: Bool = false) {
        if onlyIfIdle && (clip != .idle || pose != nil) { return }
        poseTask?.cancel()
        pose = nil
        clip = newClip
        clipStart = Date()
        if newClip == .write { UIImpactFeedbackGenerator(style: .light).impactOccurred() }   // light tap, no sound

        endTask?.cancel()
        guard newClip != .idle else { return }
        let seconds = newClip.duration
        endTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
            guard let self, !Task.isCancelled else { return }
            self.clip = .idle            // clips end on idle frame 0, so this is seamless
            self.clipStart = Date()
        }
    }

    func frameName(at date: Date) -> String {
        if UIAccessibility.isReduceMotionEnabled { return JoFrameTable.idle[0] }
        let frames = clip.frames
        let f = Int(date.timeIntervalSince(clipStart) * clip.fps)
        let index = clip == .idle
            ? ((f % frames.count) + frames.count) % frames.count
            : min(max(f, 0), frames.count - 1)
        return frames[index]
    }
}

// MARK: - View

/// Jo, full body, holding a black clipboard with its back to the user.
/// Use ONE instance in the container that hosts the questions.
struct JoClipboardHeader: View {
    let jo: JoController

    var body: some View {
        TimelineView(.animation(minimumInterval: 1.0 / 24.0)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            let still = UIAccessibility.isReduceMotionEnabled
            // gentle bob + sway computed from the clock (no repeatForever animation to fight with screen transitions)
            let phase = sin(2 * .pi * t / 2.5)
            Group {
                if let pose = jo.pose {
                    Image(pose)
                        .resizable()
                        .interpolation(.high)
                        .gojCoat()
                        .scaledToFit()
                } else if let image = JoFrames.image(jo.frameName(at: context.date)) {
                    Image(uiImage: image)
                        .resizable()
                        .interpolation(.high)
                        .gojCoat()
                        .scaledToFit()
                }
            }
            .rotationEffect(.degrees(still ? 0 : 0.6 * phase), anchor: .bottom)
            .offset(y: still ? 0 : -2 * phase)
        }
        .transaction { $0.animation = nil }   // never let outside animations interpolate between frames
        .accessibilityHidden(true)
    }
}

// MARK: - Frame loading

@MainActor
enum JoFrames {
    /// Idle frames are tiny in number (9 unique) and shown constantly, so they're cached.
    /// Reaction frames are decoded on demand to keep memory low.
    private static var cache: [String: UIImage] = [:]
    private static let cachedNames = Set(JoFrameTable.idle)

    static func image(_ name: String) -> UIImage? {
        if let hit = cache[name] { return hit }
        let path = Bundle.main.path(forResource: name, ofType: "webp")
            ?? Bundle.main.path(forResource: name, ofType: "webp", inDirectory: "JoClipboard")
        guard let path, let image = UIImage(contentsOfFile: path) else { return nil }
        if cachedNames.contains(name) {
            let decoded = image.preparingForDisplay() ?? image
            cache[name] = decoded
            return decoded
        }
        return image
    }
}

// MARK: - Frame table (generated, do not edit by hand)

enum JoFrameTable {
    static let idle: [String] = [
        "jo_idle_000", "jo_idle_000", "jo_idle_000", "jo_idle_000", "jo_idle_000", "jo_idle_000",
        "jo_idle_000", "jo_idle_000", "jo_idle_000", "jo_idle_000", "jo_idle_000", "jo_idle_000",
        "jo_idle_000", "jo_idle_000", "jo_idle_000", "jo_idle_015", "jo_idle_016", "jo_idle_000",
        "jo_idle_000", "jo_idle_000", "jo_idle_000", "jo_idle_000", "jo_idle_000", "jo_idle_000",
        "jo_idle_000", "jo_idle_025", "jo_idle_026", "jo_idle_026", "jo_idle_026", "jo_idle_026",
        "jo_idle_026", "jo_idle_031", "jo_idle_032", "jo_idle_033", "jo_idle_000", "jo_idle_000",
        "jo_idle_000", "jo_idle_000", "jo_idle_000", "jo_idle_000", "jo_idle_000", "jo_idle_016",
        "jo_idle_042", "jo_idle_000", "jo_idle_000", "jo_idle_000", "jo_idle_000", "jo_idle_000"
    ]
    static let tilt: [String] = [
        "jo_idle_000", "jo_tilt_001", "jo_tilt_002", "jo_tilt_003", "jo_tilt_004", "jo_tilt_005",
        "jo_tilt_006", "jo_tilt_007", "jo_tilt_008", "jo_tilt_009", "jo_tilt_010", "jo_tilt_011",
        "jo_tilt_012", "jo_tilt_013", "jo_tilt_014", "jo_tilt_015", "jo_tilt_016", "jo_tilt_017",
        "jo_tilt_018", "jo_tilt_019", "jo_tilt_020", "jo_tilt_021"
    ]
    static let write: [String] = [
        "jo_idle_000", "jo_write_001", "jo_write_002", "jo_write_003", "jo_write_004", "jo_write_005",
        "jo_write_006", "jo_write_007", "jo_write_008", "jo_write_009", "jo_write_010", "jo_write_011",
        "jo_write_012", "jo_write_013", "jo_write_014", "jo_write_015", "jo_write_016", "jo_write_017",
        "jo_write_018", "jo_write_019", "jo_write_020", "jo_write_021"
    ]
}

#Preview {
    struct Demo: View {
        @State private var jo = JoController()
        var body: some View {
            VStack(spacing: 16) {
                JoClipboardHeader(jo: jo)
                    .frame(width: 200, height: 204)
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
