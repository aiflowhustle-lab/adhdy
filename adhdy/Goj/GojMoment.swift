import SwiftUI

/// A big moment gets its own screen (owner's nine scene pictures, 2026-12-09, design/goj-scenes):
/// the first habit ever, a finished trip with its gift and the new level, streak day 7 and 30,
/// a gift opened from the level bar, and coming back after a week. Shown by HomeView as a cover.
enum GojMoment: Identifiable, Equatable {
    case firstHabit
    case trip(level: Int, stars: Int, levelName: String, souvenir: Souvenir? = nil)   // the level that starts now
    case gift(stars: Int)
    case streak(Int)
    case hug

    /// The streak days that get a screen.
    static let streakDays = [3, 7, 14, 30, 50, 100]

    var id: String {
        switch self {
        case .firstHabit: return "first"
        case .trip(let level, _, _, _): return "trip\(level)"
        case .gift: return "gift"
        case .streak(let n): return "streak\(n)"
        case .hug: return "hug"
        }
    }

    struct Page {
        var image: String
        var title: String
        var line: String
        var button: String
        var opensGift = false      // leaving this page opens the gift in the store
        var keepsake: String? = nil   // a small picture under the line (the trip's souvenir)
        var postcard: Souvenir? = nil // the page shows this trip's postcard in place of a scene
    }

    var pages: [Page] {
        switch self {
        case .firstHabit:
            return [Page(image: "SceneHighFive", title: "High five", line: "Your first one. That's how it starts.", button: "Nice")]
        case .trip(let level, let stars, let name, let souvenir):
            return [
                Page(image: "SceneTripPack", title: "Trip \(level - 1) done", line: "25 paws. Goj is off exploring.", button: "Next"),
            ] + (souvenir.map { [Page(image: $0.postcard, title: "A postcard", line: "Goj says hi from \($0.place).", button: "Next", postcard: $0)] } ?? []) + [
                Page(image: "SceneTripBack", title: "He's back",
                     line: souvenir.map { "With a souvenir from \($0.place)." } ?? "And he brought you something.",
                     button: "Next", keepsake: souvenir?.asset),
            ] + Self.giftPages(stars: stars, last: "Next") + [
                Page(image: "SceneLevelUp", title: "Level \(level)", line: "\(name). A new trip starts.", button: "Let's go"),
            ]
        case .gift(let stars):
            return Self.giftPages(stars: stars, last: "Nice")
        case .streak(let n):
            let line: String
            switch n {
            case ..<7: line = "Three in a row. That's a streak."
            case ..<14: line = "A whole week. So cool."
            case ..<30: line = "Two weeks. It's a habit now."
            case ..<50: line = "A month of showing up. So cool."
            case ..<100: line = "Fifty days. Quietly legendary."
            default: line = "A hundred days. Goj is speechless."
            }
            return [Page(image: n >= 30 ? "SceneStreak30" : "SceneStreak7", title: "\(n) day streak", line: line, button: "Nice")]
        case .hug:
            return [Page(image: "SceneHug", title: "You're back", line: "No catching up. Just one thing.", button: "Okay")]
        }
    }

    private static func giftPages(stars: Int, last: String) -> [Page] {
        [
            Page(image: "SceneGiftHold", title: "A gift for you", line: "Goj wrapped it himself.", button: "Open", opensGift: true),
            Page(image: "SceneGiftOpen", title: "\(stars) stars", line: "Spend them in Goj's closet.", button: last),
        ]
    }

    /// Confetti on the happy ones; the comeback stays quiet.
    var celebrates: Bool { self != .hug }
}

struct GojMomentView: View {
    let moment: GojMoment
    var openGift: () -> Void
    var done: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var index = 0
    @State private var popped = false
    @State private var confetti = 0

    private var page: GojMoment.Page { moment.pages[min(index, moment.pages.count - 1)] }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.periLight, Theme.peri], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            VStack(spacing: 0) {
                Spacer(minLength: 20)
                Group {
                    if let card = page.postcard {
                        PostcardCard(souvenir: card)
                            .frame(maxWidth: 310)
                            .shadow(color: Color(hex: 0x1E2F7A).opacity(0.2), radius: 18, x: 0, y: 10)
                            .rotationEffect(.degrees(reduceMotion ? 0 : -3))
                            .padding(.vertical, 20)
                    } else {
                        Image(page.image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: 280, maxHeight: 300)
                            .accessibilityHidden(true)
                    }
                }
                .scaleEffect(popped || reduceMotion ? 1 : 0.7)
                .id(page.image)
                .transition(.opacity)
                Text(page.title)
                    .font(Theme.font(36, .black))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(.top, 22)
                    .accessibilityAddTraits(.isHeader)
                Text(page.line)
                    .font(Theme.font(18, .bold))
                    .foregroundStyle(.white.opacity(0.92))
                    .multilineTextAlignment(.center)
                    .padding(.top, 8)
                    .padding(.horizontal, 32)
                if let keepsake = page.keepsake {
                    Image(keepsake)
                        .resizable()
                        .scaledToFit()
                        .frame(width: 58, height: 58)
                        .frame(width: 84, height: 84)
                        .background(Circle().fill(.white.opacity(0.2)))     // frosted, so a white souvenir still shows
                        .overlay(Circle().strokeBorder(.white.opacity(0.3), lineWidth: 1))
                        .padding(.top, 16)
                        .scaleEffect(popped || reduceMotion ? 1 : 0.5)
                        .accessibilityHidden(true)
                }
                Spacer(minLength: 20)
                if moment.pages.count > 1 {
                    HStack(spacing: 7) {
                        ForEach(moment.pages.indices, id: \.self) { i in
                            Capsule()
                                .fill(.white.opacity(i == index ? 1 : 0.4))
                                .frame(width: i == index ? 20 : 8, height: 8)
                        }
                    }
                    .padding(.bottom, 18)
                    .accessibilityHidden(true)
                }
                Button(action: next) {
                    Text(page.button)
                        .font(Theme.font(19, .heavy))
                        .foregroundStyle(Theme.action)
                        .frame(maxWidth: .infinity)
                        .frame(height: 58)
                        .background(Capsule().fill(.white))
                }
                .buttonStyle(PressScale())
                .padding(.horizontal, 28)
                .padding(.bottom, 24)
            }
            .dynamicTypeSize(...DynamicTypeSize.xxLarge)
            if moment.celebrates { ConfettiBurst(trigger: confetti) }
        }
        .onAppear {
            pop()
            if moment.celebrates {
                Haptics.success()
                confetti += 1
                GojSounds.shared.play(.moment)
            }
        }
    }

    private func next() {
        Haptics.tap()
        if page.opensGift {
            openGift()
            Haptics.success()
            confetti += 1
            GojSounds.shared.play(.giftOpen)
        }
        guard index < moment.pages.count - 1 else { done(); return }
        popped = false
        withAnimation(.easeInOut(duration: 0.2)) { index += 1 }
        pop()
    }

    private func pop() {
        guard !reduceMotion else { return }
        DispatchQueue.main.async {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.6)) { popped = true }
        }
    }
}
