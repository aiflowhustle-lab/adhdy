import SwiftUI

// The welcome's first three screens (owner, 2026-12-10, after another habit app's opening where
// you meet your pet before any question; the idea only, with our cat, our words and nothing to
// sign up for): wake Goj from his nap, give him a welcome gift, tell him your name.

/// A soft round stage so white Goj reads on the white page.
private struct MeetStage<Content: View>: View {
    var size: CGFloat = 250
    @ViewBuilder var content: Content
    var body: some View {
        ZStack {
            Circle()
                .fill(LinearGradient(colors: [GojoColor.catSky.opacity(0.55), GojoColor.catSky],
                                     startPoint: .top, endPoint: .bottom))
                .frame(width: size, height: size)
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
                    Circle()
                        .stroke(GojoColor.orange.opacity(ring ? 0 : 0.5), lineWidth: 5)
                        .frame(width: 270, height: 270)
                        .scaleEffect(ring ? 1.35 : 1)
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

// MARK: - 2. A welcome gift

struct WelcomeGiftScreen: View {
    @Binding var picked: OutfitID?
    var onNext: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pop = false

    static let choices: [OutfitID] = [.scarf, .beanie, .bowTie, .cap]

    var body: some View {
        VStack(spacing: 0) {
            Spacer(minLength: 0)
            MeetStage(size: 230) {
                GojHomeRig(eyes: picked == nil ? .open : .half, act: picked == nil ? .stand : .proud, wear: picked.map { [$0.layer] } ?? [], autoBlink: true)
                    .frame(width: 180, height: 190)
                    .scaleEffect(pop ? 1.06 : 1, anchor: .bottom)
            }
            MeetTitle(title: "Pick a welcome gift", line: "It's his to keep. He'll wear it at home.")
                .padding(.top, 22)
            HStack(spacing: 12) {
                ForEach(Self.choices) { piece in tile(piece) }
            }
            .padding(.horizontal, 24)
            .padding(.top, 24)
            Spacer(minLength: 0)
            PrimaryButton(title: "Give it to Goj", isEnabled: picked != nil, action: onNext)
                .padding(.horizontal, 24)
                .padding(.bottom, 28)
        }
        .padding(.top, 60)
    }

    private func tile(_ piece: OutfitID) -> some View {
        let on = picked == piece
        return Button {
            Haptics.tap()
            picked = piece
            GojSounds.shared.play(.outfitOn)
            guard !reduceMotion else { return }
            withAnimation(.spring(response: 0.22, dampingFraction: 0.5)) { pop = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
                withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { pop = false }
            }
        } label: {
            Image(piece.icon).resizable().scaledToFit()
                .padding(14)
                .frame(maxWidth: .infinity)
                .aspectRatio(1, contentMode: .fit)
                .background(ChunkyCard(fill: on ? GojoColor.selected : .white,
                                       edge: on ? GojoColor.orange : GojoColor.line, radius: 20))
                .padding(.bottom, 3)
        }
        .buttonStyle(PressableStyle())
        .accessibilityLabel(piece.name)
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
    }
}

// MARK: - 3. Your name

struct YourNameScreen: View {
    @Binding var name: String
    var wearing: OutfitID?
    var onNext: () -> Void
    @FocusState private var typing: Bool

    private var clean: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        VStack(spacing: 0) {
            Text("I'm Goj. What should I call you?")
                .font(Theme.font(21, .black, scales: false))
                .foregroundStyle(GojoColor.ink)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 22)
                .padding(.vertical, 18)
                .frame(maxWidth: .infinity)
                .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(GojoColor.option))
                .padding(.horizontal, 24)
            GojHomeRig(act: .wave, wear: wearing.map { [$0.layer] } ?? [], autoBlink: true)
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
