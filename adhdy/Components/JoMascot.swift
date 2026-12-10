import SwiftUI

/// Jo — adhdy's mascot: the white chibi "cool cat" with round black sunglasses
/// (blue anime eyes when the glasses come off). Every pose is a vector PDF in
/// JoMascot.xcassets, exported from the approved character design.
/// SwiftUI adds the life: a gentle bob, a sway, breathing and blinks.
struct JoMascot: View {
    enum Mood {
        case cool      // sunglasses on, big open smile: the signature look
        case excited   // sunglasses on, waving
        case happy     // glasses off, closed-eye ^ ^ smile (greetings & wins)
        case curious   // glasses off, blue eyes glancing sideways, head tilt, little "o" mouth
        case sleepy    // glasses off, slow half-lidded cat blink, :3
        case proud     // glasses held at the chest, smug slow blink, :3 (sincere moments)
    }

    var mood: Mood = .cool
    var size: CGFloat = 120
    var bobbing: Bool = true

    @State private var bob = false
    @State private var isBlinking = false

    var body: some View {
        Image(imageName)
            .resizable()
            .interpolation(.high).gojCoat()
            .scaledToFit()
            .frame(width: size, height: size)
            // breathing
            .scaleEffect(x: 1, y: bobbing ? (bob ? 1.012 : 0.992) : 1, anchor: .bottom)
            // sway from the feet
            .rotationEffect(.degrees(bobbing ? (bob ? 1.2 : -1.2) : 0), anchor: .bottom)
            // bob
            .offset(y: bobbing ? (bob ? -size * 0.015 : size * 0.015) : 0)
            .onAppear {
                guard bobbing else { return }
                withAnimation(.easeInOut(duration: 1.25).repeatForever(autoreverses: true)) { bob = true }
            }
            .task(id: mood) { await blinkLoop() }
            .accessibilityHidden(true)
    }

    private var imageName: String {
        switch mood {
        case .cool: return "jo_cool"
        case .excited: return "jo_excited"
        case .happy: return "jo_happy"
        case .curious: return isBlinking ? "jo_curious_blink" : "jo_curious"
        case .sleepy: return "jo_sleepy"
        case .proud: return isBlinking ? "jo_proud_blink" : "jo_proud"
        }
    }

    /// Blinks every 2–3.5 s for the moods where the eyes are visible and open.
    private func blinkLoop() async {
        isBlinking = false
        guard mood == .curious || mood == .proud else { return }
        while !Task.isCancelled {
            let wait = UInt64(Double.random(in: 2.0...3.5) * 1_000_000_000)
            try? await Task.sleep(nanoseconds: wait)
            if Task.isCancelled { return }
            isBlinking = true
            try? await Task.sleep(nanoseconds: 120_000_000)
            isBlinking = false
        }
    }
}

/// Jo with a speech bubble — used to give each screen a bit of personality.
struct JoSays: View {
    var mood: JoMascot.Mood = .cool
    var text: String
    var size: CGFloat = 84

    var body: some View {
        HStack(alignment: .center, spacing: 8) {
            JoMascot(mood: mood, size: size)
            Text(text)
                .font(GojoFont.body(15))
                .foregroundStyle(GojoColor.ink)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(
                    RoundedRectangle(cornerRadius: 16, style: .continuous)
                        .fill(Color.white)
                        .shadow(color: .black.opacity(0.06), radius: 8, y: 3)
                )
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
    }
}

#Preview {
    VStack {
        HStack {
            JoMascot(mood: .cool, size: 110)
            JoMascot(mood: .excited, size: 110)
            JoMascot(mood: .happy, size: 110)
        }
        HStack {
            JoMascot(mood: .curious, size: 110)
            JoMascot(mood: .sleepy, size: 110)
            JoMascot(mood: .proud, size: 110)
        }
    }
    .padding()
    .background(GojoColor.cream)
}
