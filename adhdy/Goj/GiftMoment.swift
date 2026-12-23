import SwiftUI

/// Mei brings a box: hops in shaking it, one tap opens it, and what is inside drops out under Mei.
/// Used by Mei's gift of Plus days (`PlusTasteView`) and the monthly keepsakes. Vibration only.
struct GiftMomentView<Inside: View>: View {
    var title = "I have a gift for you"
    var line: String
    var openTitle: String
    var openLine: String
    var button: String
    /// How many things drop out, one after another; `inside` gets how many are out by now.
    var count: Int
    /// Debug: the name of the filmed scene, whose cues tap for the camera.
    var cue: String
    var open: () -> Void
    var go: () -> Void
    var later: () -> Void
    @ViewBuilder var inside: (Int) -> Inside

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var meiIn = false
    @State private var textIn = false
    @State private var buttonIn = false
    @State private var opened = false
    @State private var out = 0
    @State private var burst = false
    @State private var confetti = 0

    var body: some View {
        GeometryReader { geo in
            let k = Phone.small ? 0.74 : min(1, max(0.74, geo.size.height / 740))
            ZStack {
                momentBackground
                VStack(spacing: 0) {
                    Spacer(minLength: 4)
                    mei(k)
                    words
                    if opened { inside(out).padding(.top, 18) }
                    Spacer(minLength: 10)
                    VStack(spacing: 2) {
                        MomentButton(title: opened ? button : "Open") {
                            if opened { Haptics.tap(); go() } else { unwrap() }
                        }
                        Button { Haptics.tap(); later() } label: {
                            Text("Later")
                                .font(Theme.font(16, .heavy, scales: false))
                                .foregroundStyle(.white)
                                .frame(minWidth: 88, minHeight: 44)
                                .contentShape(Rectangle())
                        }
                        .padding(.top, -18)
                        .opacity(opened ? 1 : 0)
                        .disabled(!opened)
                        .accessibilityHidden(!opened)
                    }
                    .opacity(buttonIn ? 1 : 0)
                    .allowsHitTesting(buttonIn)
                }
                ConfettiBurst(trigger: confetti)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .onAppear(perform: arrive)
    }

    private func mei(_ k: CGFloat) -> some View {
        Button(action: unwrap) {
            GojRig(pose: .gift(opened: opened), delay: 0.2)
                .frame(height: 270 * k * (opened ? 1 : 1.12))
        }
        .buttonStyle(QuietPress())
        .allowsHitTesting(!opened)
        .offset(y: meiIn ? 0 : 420)
        .opacity(meiIn ? 1 : 0)
        .background { ZStack { MomentRays(); BurstRing(fired: burst) }.opacity(meiIn ? 1 : 0) }
        .overlay { MomentSparkles().opacity(opened ? 1 : 0) }
        .accessibilityLabel(opened ? "\(MeiName.shown) with the open gift" : "Open the gift")
    }

    private var words: some View {
        VStack(spacing: 6) {
            Text(opened ? openTitle : title)
                .font(Theme.font(32, .black))
                .minimumScaleFactor(0.8)
                .lineLimit(1)
                .accessibilityAddTraits(.isHeader)
            Text(opened ? openLine : line)
                .font(Theme.font(17, .heavy))
                .minimumScaleFactor(0.8)
                .multilineTextAlignment(.center)
                .lineLimit(2)
        }
        .id(opened)
        .transition(.opacity)
        .foregroundStyle(.white)
        .padding(.top, 14)
        .padding(.horizontal, 24)
        .opacity(textIn ? 1 : 0)
        .offset(y: textIn ? 0 : 14)
    }

    private func arrive() {
        #if DEBUG
        if FilmCue.name == cue { FilmCue.wait { if opened { go() } else { unwrap() } } }
        #endif
        guard !reduceMotion else { meiIn = true; textIn = true; buttonIn = true; return }
        after(0.25) {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.58)) { meiIn = true }
            Haptics.tap()
        }
        after(0.6) { withAnimation(.easeOut(duration: 0.35)) { textIn = true } }
        after(0.95) { withAnimation(.easeOut(duration: 0.3)) { buttonIn = true } }
    }

    private func unwrap() {
        guard !opened else { return }
        open()
        Haptics.success()
        confetti += 1
        burst = true
        withAnimation(.easeOut(duration: 0.15)) { buttonIn = false }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { opened = true }
        for i in 0..<count {
            after(0.4 + (reduceMotion ? 0.1 : 0.26) * Double(i)) {
                withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.42, dampingFraction: 0.62)) { out = i + 1 }
                Haptics.slice()
            }
        }
        after(0.6 + 0.26 * Double(count)) { withAnimation(.easeOut(duration: 0.3)) { buttonIn = true } }
    }

    private func after(_ s: Double, _ run: @escaping () -> Void) {
        DispatchQueue.main.asyncAfter(deadline: .now() + s, execute: run)
    }
}

extension View {
    /// Drops out of the box above, or waits in it.
    func leavesBox(_ out: Bool) -> some View {
        scaleEffect(out ? 1 : 0.3).offset(y: out ? 0 : -70).opacity(out ? 1 : 0)
    }
}
