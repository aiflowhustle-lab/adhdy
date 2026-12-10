import SwiftUI

/// The peeking Goj on Me's profile card and the streak screen's hill, alive: four frames of the same
/// size (design/goj-peek) stacked and swapped by opacity. He rests on happy closed eyes; now and then
/// he opens his eyes for a look or waves. `greeting` is what he does once when the screen opens.
/// Runs only while on screen and the app is in front.
struct PeekGoj: View {
    enum Face: String, CaseIterable {
        case rest = "GojPeek", open = "GojPeekOpen", wave = "GojPeekWave", cheer = "GojPeekCheer"
    }

    var greeting: Face = .wave

    @Environment(\.scenePhase) private var scenePhase
    @State private var face: Face = .rest
    @State private var onScreen = false
    @State private var greeted = false

    private var active: Bool { onScreen && scenePhase == .active }

    var body: some View {
        ZStack {
            ForEach(Face.allCases, id: \.self) { f in
                Image(f.rawValue)
                    .resizable().gojCoat()
                    .scaledToFit()
                    .opacity(f == face ? 1 : 0)
            }
        }
        .accessibilityHidden(true)
        .onAppear { onScreen = true }
        .onDisappear { onScreen = false; face = .rest }
        .task(id: active) {
            guard active else { return }
            await loop()
        }
    }

    private func loop() async {
        if !greeted {
            greeted = true
            await pause(0.5)
            await hold(greeting, 1.6)
        }
        while !Task.isCancelled {
            await pause(Double.random(in: 3...6))
            if Task.isCancelled { return }
            switch Double.random(in: 0..<1) {
            case ..<0.6: await hold(.open, 1.5)
            case ..<0.8: await hold(.wave, 1.2)
            default: break
            }
        }
    }

    private func hold(_ f: Face, _ seconds: Double) async {
        guard !Task.isCancelled else { return }
        face = f
        await pause(seconds)
        face = .rest
    }

    private func pause(_ seconds: Double) async {
        try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
    }
}
