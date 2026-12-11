import SwiftUI

// The welcome's first three screens (owner, 2026-12-10, after another habit app's opening where
// you meet your pet before any question; the idea only, with our cat, our words and nothing to
// sign up for): wake Goj from his nap, give him a welcome gift, tell him your name.

/// A soft round stage so white Goj reads on the white page.
private struct MeetStage<Content: View>: View {
    var size: CGFloat = 250
    @ViewBuilder var content: Content
    var body: some View {
        // No coloured circle behind him (owner, 2026-12-10): plain white page, as on the quiz.
        ZStack {
            content
        }
        .frame(height: size)
    }
}

private struct MeetTitle: View {
    var title: String
    var line: String
    var body: some View {
        VStack(spacing: 8) {
            Text(title)
                .font(Theme.font(28, .black, scales: false))
                .foregroundStyle(GojoColor.ink)
                .multilineTextAlignment(.center)
            Text(line)
                .font(Theme.font(17, .semibold, scales: false))
                .foregroundStyle(GojoColor.inkSoft)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 28)
    }
}

// MARK: - 1. Wake him up

struct WakeGojScreen: View {
    var onNext: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var act: GojHomeRig.Act = .sleep
    @State private var awake = false
    @State private var ring = false
    @State private var nudge = false

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            Button(action: wake) {
                MeetStage(size: 270) {
                    GojHomeRig(eyes: eyes, act: act, autoBlink: awake)
                        .frame(width: 208, height: 220)
                        .scaleEffect(nudge ? 1.03 : 1)
                }
            }
            .buttonStyle(.plain)
            .allowsHitTesting(!awake)
            .accessibilityLabel(awake ? "Goj, awake" : "Goj is napping. Tap to wake him up.")
            MeetTitle(title: awake ? "Goj's up!" : "Shh. Goj is napping.",
                      line: awake ? "He's your new habit buddy. Chill, and always on your side."
                                  : "Tap him to wake him up.")
                .padding(.top, 28)
                .id(awake)
                .transition(.opacity)
            Spacer(minLength: 0)
            PrimaryButton(title: "Say hi", action: onNext)
                .padding(.horizontal, 24)
                .padding(.bottom, 28)
                .opacity(awake ? 1 : 0)
                .disabled(!awake)
        }
        .padding(.top, 60)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 1.6).repeatForever(autoreverses: true)) { nudge = true }
        }
    }

    private var eyes: GojHomeRig.Eyes {
        switch act {
        case .sleep: return .closed
        case .surprised: return .wide
        case .stretch: return .happy
        default: return .open
        }
    }

    private func wake() {
        guard act == .sleep else { return }
        Haptics.tap()
        act = .surprised
        if !reduceMotion { withAnimation(.easeOut(duration: 0.7)) { ring = true } }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 900_000_000)
            act = .stretch
            try? await Task.sleep(nanoseconds: 1_200_000_000)
            act = .wave
            Haptics.success()
            GojSounds.shared.play(.moment)
            withAnimation(.easeOut(duration: 0.3)) { awake = true }
        }
    }
}

// MARK: - 2. His colour

/// Five cards, one per coat (owner, 2026-12-10, after a picture of collectable cards laid out on
/// a board; the layout idea only). The picked one is big in the middle and waves; the other four
/// sit smaller at the corners, a little tilted. A tap on a corner card swaps it into the middle.
struct GojColourScreen: View {
    var onNext: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(GojCoat.key) private var raw = GojCoat.white.rawValue

    @State private var dealt = false

    private var picked: GojCoat { GojCoat(rawValue: raw) ?? .white }
    private static let corners: [(x: CGFloat, y: CGFloat, tilt: Double)] =
        [(-118, -150, -5), (118, -150, 4), (-118, 150, 4), (118, 150, -5)]

    var body: some View {
        VStack(spacing: 0) {
            MeetTitle(title: "Pick your Goj", line: "You can change it any time.")
            Spacer(minLength: 0)
            ZStack {
                let others = GojCoat.allCases.filter { $0 != picked }
                ForEach(GojCoat.allCases) { coat in
                    let on = coat == picked
                    let slot = Self.corners[others.firstIndex(of: coat) ?? 0]
                    Button {
                        guard !on else { return }
                        Haptics.tap()
                        withAnimation(reduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.78)) { raw = coat.rawValue }
                    } label: {
                        CoatCard(coat: coat, on: on)
                            .modifier(Floating(seed: Double(GojCoat.allCases.firstIndex(of: coat) ?? 0), big: on))
                    }
                    .buttonStyle(PressableStyle())
                    .scaleEffect(dealt ? (on ? 1 : 0.66) : 0.3)
                    .rotationEffect(.degrees(!dealt ? slot.tilt * 5 : on ? 0 : slot.tilt))
                    .offset(x: on || !dealt ? 0 : slot.x, y: !dealt ? 40 : on ? 0 : slot.y)
                    .opacity(dealt ? 1 : 0)
                    // Dealt out from the middle one after another when the screen opens.
                    .animation(reduceMotion ? nil : .spring(response: 0.55, dampingFraction: 0.68)
                        .delay(on ? 0 : 0.12 + 0.08 * Double(others.firstIndex(of: coat) ?? 0)), value: dealt)
                    .zIndex(on ? 1 : 0)
                    .accessibilityLabel(coat.name)
                    .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
                }
            }
            .frame(height: 460)
            .onAppear { dealt = true }
            Spacer(minLength: 0)
            PrimaryButton(title: "That's my Goj", action: onNext)
                .padding(.horizontal, 24)
                .padding(.bottom, 28)
        }
        .padding(.top, 64)
    }
}

/// A card hanging in the air: it drifts up and down and rocks a little, each card on its own
/// beat. Still with Reduce Motion.
private struct Floating: ViewModifier {
    var seed: Double
    var big: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        TimelineView(.animation(minimumInterval: 1.0 / 30, paused: reduceMotion)) { tl in
            let t = reduceMotion ? 0 : tl.date.timeIntervalSinceReferenceDate
            let a = t / (3.1 + 0.37 * seed) * 2 * .pi + seed * 1.9
            let b = t / (4.3 + 0.29 * seed) * 2 * .pi + seed * 0.8
            content
                .rotationEffect(.degrees(reduceMotion ? 0 : (big ? 0.8 : 2.2) * sin(b)))
                .offset(x: reduceMotion ? 0 : (big ? 0 : 3) * cos(b), y: reduceMotion ? 0 : (big ? 5 : 9) * sin(a))
        }
    }
}

/// One coat's card: Goj on a pale panel (no name on it: the owner had the words taken off).
private struct CoatCard: View {
    var coat: GojCoat
    var on: Bool

    var body: some View {
        VStack(spacing: 0) {
            GojHomeRig(act: on ? .wave : .stand, moving: on, autoBlink: on, coat: coat)
                .frame(width: 140, height: 148)
                .padding(.top, 14)
                .padding(.bottom, 6)
                .frame(maxWidth: .infinity)
                .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(coat.card))
                .padding(8)
        }
        .frame(width: 176)
        // The shadow belongs to the white card's shape alone (speed pass, 2026-12-11): on the whole
        // card it was blurred again on every frame of the waving Goj inside it.
        .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(Color.white)
            .shadow(color: Color(hex: 0x3D5AD6).opacity(on ? 0.22 : 0.10), radius: on ? 22 : 10, y: on ? 12 : 6))
        .overlay(RoundedRectangle(cornerRadius: 26, style: .continuous)
            .strokeBorder(on ? GojoColor.orange : Color(hex: 0xE3E6EF), lineWidth: on ? 3.5 : 3))
    }
}

// MARK: - 3. Your name

struct YourNameScreen: View {
    @Binding var name: String
    var onNext: () -> Void
    @FocusState private var typing: Bool

    private var clean: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        VStack(spacing: 0) {
            Text("I'm Goj. What should I call you?")
                .font(Theme.font(21, .black, scales: false))
                .foregroundStyle(GojoColor.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 22)
                .padding(.vertical, 18)
                .frame(maxWidth: .infinity)
                .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(GojoColor.option))
                .padding(.horizontal, 24)
            GojHomeRig(act: .wave, autoBlink: true)
                .frame(width: 132, height: 140)
                .padding(.top, 10)
                .accessibilityHidden(true)
            TextField("Your name", text: $name)
                .font(Theme.font(20, .heavy, scales: false))
                .foregroundStyle(GojoColor.ink)
                .multilineTextAlignment(.center)
                .textContentType(.givenName)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .focused($typing)
                .onSubmit { if !clean.isEmpty { onNext() } }
                .onChange(of: name) { if name.count > 20 { name = String(name.prefix(20)) } }
                .frame(height: 60)
                .padding(.horizontal, 18)
                .background(ChunkyCard(fill: .white, edge: GojoColor.line, radius: 20))
                .padding(.horizontal, 24)
                .padding(.top, 14)
            Text("Stays on this phone. You can change it later.")
                .font(Theme.font(13, .semibold, scales: false))
                .foregroundStyle(GojoColor.inkSoft)
                .padding(.top, 12)
            PrimaryButton(title: "Next", isEnabled: !clean.isEmpty) { typing = false; onNext() }
                .padding(.horizontal, 24)
                .padding(.top, 18)
            Button { name = ""; typing = false; onNext() } label: {
                Text("Skip")
                    .font(Theme.font(16, .heavy, scales: false))
                    .foregroundStyle(GojoColor.inkSoft)
                    .frame(minWidth: 88, minHeight: 44)
            }
            .padding(.top, 4)
            Spacer(minLength: 0)
        }
        .padding(.top, 64)
        .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { typing = true } }
    }
}
