import SwiftUI

/// Jo holding a clipboard, drawn from one sprite sheet (journey_jo_sprite: 8 columns x 7 rows).
/// Frame 0 = idle, 1 = blink, 2...54 = writing clip at 24 fps.
/// Change `writeTrigger` (for example, the number of answers) and Jo writes a note, then goes back to idle.
struct JoClipboard: View {
    var writeTrigger: Int
    var width: CGFloat = 200

    private static let cols = 8
    private static let rows = 7
    private static let fps = 24.0
    private static let idle = 0
    private static let blink = 1
    private static let writeStart = 2
    private static let writeCount = 53
    private static let frameAspect: CGFloat = 400.0 / 377.0

    @State private var frame = 0
    @State private var isWriting = false
    @State private var bob = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var height: CGFloat { width / Self.frameAspect }

    var body: some View {
        let col = frame % Self.cols
        let row = frame / Self.cols
        Image("journey_jo_sprite")
            .resizable()
            .interpolation(.high).gojCoat()
            .frame(width: width * CGFloat(Self.cols), height: height * CGFloat(Self.rows))
            .offset(x: -width * CGFloat(col), y: -height * CGFloat(row))
            .frame(width: width, height: height, alignment: .topLeading)
            .clipped()
            .offset(y: reduceMotion ? 0 : (bob ? -2 : 2))
            .rotationEffect(.degrees(reduceMotion ? 0 : (bob ? 0.8 : -0.8)), anchor: .bottom)
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.easeInOut(duration: 1.25).repeatForever(autoreverses: true)) { bob = true }
            }
            .task(id: writeTrigger) { await write() }
            .task { await blinkLoop() }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    private func write() async {
        guard writeTrigger > 0 else { return }
        isWriting = true
        defer { isWriting = false }
        let start = Date()
        while !Task.isCancelled {
            let f = Int(Date().timeIntervalSince(start) * Self.fps)
            if f >= Self.writeCount {
                frame = Self.idle
                return
            }
            frame = Self.writeStart + f
            try? await Task.sleep(nanoseconds: UInt64(1_000_000_000 / Self.fps))
        }
    }

    private func blinkLoop() async {
        while !Task.isCancelled {
            try? await Task.sleep(nanoseconds: UInt64(Double.random(in: 2.2...3.8) * 1_000_000_000))
            guard !Task.isCancelled else { return }
            if !isWriting {
                frame = Self.blink
                try? await Task.sleep(nanoseconds: 120_000_000)
                if !isWriting { frame = Self.idle }
            }
        }
    }
}

#Preview {
    struct Demo: View {
        @State private var count = 0
        var body: some View {
            VStack(spacing: 24) {
                JoClipboard(writeTrigger: count, width: 220)
                Button("Answer") { count += 1 }
            }
        }
    }
    return Demo()
}
