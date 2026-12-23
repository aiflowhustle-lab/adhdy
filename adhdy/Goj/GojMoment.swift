import SwiftUI

/// A big moment gets its own screen (owner's scene pictures, 2026-12-09, design/goj-scenes): the
/// first habit ever, a finished trip, a streak day, and coming back after a week. Shown by HomeView
/// as a cover.
///
/// Rebuilt 2026-12-09 after the owner found the trip "too many steps" and the still pictures cheap:
/// every moment is ONE screen that moves by itself (turning rays, twinkles, the picture hopping in
/// and breathing, numbers counting up). The trip was six pages; now the postcard flies in, Goj hops
/// in with the gift, one tap opens it and the rewards pop out.
enum GojMoment: Identifiable, Equatable {
    case firstHabit
    case trip(trips: Int, stars: Int, souvenir: Souvenir? = nil)   // trips done, with this one
    case streak(Int)
    case hug
    /// The first tick after a lost streak (owner, 2026-12-18): never the loss, only the new start.
    case freshStart

    /// The streak days that get a screen: 3, 7, 14, 30, 50, 100, then every 50 days and every full year.
    static func isStreakDay(_ n: Int) -> Bool {
        [3, 7, 14, 30, 50].contains(n) || (n >= 100 && n % 50 == 0) || (n > 0 && n % 365 == 0)
    }

    var id: String {
        switch self {
        case .firstHabit: return "first"
        case .trip(let trips, _, _): return "trip\(trips)"
        case .streak(let n): return "streak\(n)"
        case .hug: return "hug"
        case .freshStart: return "fresh"
        }
    }

    /// The one-picture moments (everything but the trip).
    struct Card {
        var pose: GojRig.Pose
        var count: Int? = nil      // a number that counts up in front of the title
        var title: String
        var line: String
        var button: String
    }

    var card: Card? {
        switch self {
        case .firstHabit:
            return Card(pose: .highFive, title: "High five", line: "Your first one. That's how it starts.", button: "Nice")
        case .streak(let n):
            let line: String
            switch n {
            case ..<7: line = "Three in a row. That's a streak."
            case ..<14: line = "A whole week. So cool."
            case ..<30: line = "Two weeks. Look at us go."
            case ..<50: line = "A month of showing up. So cool."
            case ..<100: line = "Fifty days. Quietly legendary."
            case ..<150: line = "A hundred days. \(MeiName.shown) is speechless."
            case 365: line = "One whole year. \(MeiName.shown) is so proud of you."
            default: line = "\(n) days. \(MeiName.shown) is so proud of you."
            }
            return Card(pose: .cheer(coin: n >= 30), count: n, title: "days in a row", line: line, button: "Nice")
        case .hug:
            return Card(pose: .hug, title: "You're back", line: "No catching up. Just one thing.", button: "Okay")
        case .trip, .freshStart:
            return nil
        }
    }

    /// Confetti and rays on the happy ones; the comeback stays quiet.
    var celebrates: Bool { self != .hug }
}

struct GojMomentView: View {
    let moment: GojMoment
    var openGift: () -> Void
    var done: () -> Void

    var body: some View {
        Group {
            if case .trip(let trips, let stars, let souvenir) = moment {
                TripRevealView(trips: trips, stars: stars, souvenir: souvenir, openGift: openGift, done: done)
            } else if case .streak(let days) = moment, let card = moment.card {
                StreakPushView(days: days, line: card.line, done: done)
            } else if moment == .freshStart {
                StreakPushView(days: 1, line: "Day 1. Here we go.", fresh: true, done: done)
            } else if let card = moment.card {
                CardMomentView(card: card, celebrates: moment.celebrates, done: done)
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }
}

// MARK: - Shared moving pieces

private func after(_ seconds: Double, _ work: @escaping () -> Void) {
    DispatchQueue.main.asyncAfter(deadline: .now() + seconds, execute: work)
}

/// Soft white rays that turn slowly behind the picture.
struct MomentRays: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var turning = false

    private struct Rays: Shape {
        func path(in r: CGRect) -> Path {
            var p = Path()
            let c = CGPoint(x: r.midX, y: r.midY), radius = min(r.width, r.height) / 2
            for i in 0..<12 {
                let a = Double(i) * .pi / 6
                p.move(to: c)
                p.addArc(center: c, radius: radius, startAngle: .radians(a - 0.11), endAngle: .radians(a + 0.11), clockwise: false)
                p.closeSubpath()
            }
            return p
        }
    }

    var body: some View {
        Rays()
            .fill(RadialGradient(colors: [.white.opacity(0.2), .white.opacity(0.07), .white.opacity(0)],
                                 center: .center, startRadius: 30, endRadius: 270))
            .frame(width: 540, height: 540)
            .rotationEffect(.degrees(turning ? 360 : 0))
            .onAppear {
                guard !reduceMotion else { return }
                withAnimation(.linear(duration: 40).repeatForever(autoreverses: false)) { turning = true }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// A few twinkling sparkles around the picture.
struct MomentSparkles: View {
    private let spots: [(x: CGFloat, y: CGFloat, size: CGFloat, delay: Double)] = [
        (-150, -120, 16, 0), (148, -96, 20, 0.5), (-128, 70, 12, 0.9), (156, 60, 14, 0.3), (-40, -168, 10, 1.2), (92, -176, 12, 0.7),
    ]
    var body: some View {
        ZStack {
            ForEach(spots.indices, id: \.self) { i in
                Sparkle()
                    .fill(.white.opacity(0.9))
                    .frame(width: spots[i].size, height: spots[i].size)
                    .twinkle(delay: spots[i].delay)
                    .offset(x: spots[i].x, y: spots[i].y)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// A white ring that bursts outward once.
struct BurstRing: View {
    var fired: Bool
    var body: some View {
        Circle()
            .strokeBorder(.white.opacity(0.8), lineWidth: 9)
            .frame(width: 150, height: 150)
            .scaleEffect(fired ? 2.8 : 0.2)
            .opacity(fired ? 0 : 0.9)
            .animation(.easeOut(duration: 0.7), value: fired)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// A button that looks the same when pressed: Goj squashes by himself.
struct QuietPress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { configuration.label }
}

struct MomentButton: View {
    var title: String
    var action: () -> Void
    var body: some View {
        Button(action: action) {
            Text(title)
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
}

var momentBackground: some View {
    LinearGradient(colors: [Theme.periLight, Theme.peri], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
}

// MARK: - One-picture moments

private struct CardMomentView: View {
    let card: GojMoment.Card
    var celebrates: Bool
    var done: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var pictureIn = false
    @State private var textIn = false
    @State private var buttonIn = false
    @State private var shown = 0
    @State private var confetti = 0
    @State private var burst = false

    var body: some View {
        ZStack {
            momentBackground
            VStack(spacing: 0) {
                Spacer(minLength: 20)
                Group {
                    if card.pose == .highFive {
                        // Home's Mei with the chubby raised paw (owner, 2026-12-18: the moments'
                        // long thin paw looked ugly). In the coat, without clothes: a scarf covers the
                        // raised paw, and the other moments show Mei without clothes too.
                        GojHomeRig(eyes: .happy, act: .wave, happy: true)
                            .compositingGroup()
                            .frame(width: 250, height: 265)
                            .frame(maxWidth: 280, maxHeight: 300, alignment: .bottom)
                    } else {
                        GojRig(pose: card.pose, delay: 0.3)
                            .frame(maxWidth: 280, maxHeight: 300)
                    }
                }
                    .scaleEffect(pictureIn ? 1 : 0.5, anchor: .bottom)
                    .offset(y: pictureIn ? 0 : 120)
                    .opacity(pictureIn ? 1 : 0)
                    .background { if celebrates { ZStack { MomentRays(); BurstRing(fired: burst) }.opacity(pictureIn ? 1 : 0) } }
                    .overlay { if celebrates { MomentSparkles().opacity(pictureIn ? 1 : 0) } }
                    .accessibilityHidden(true)
                Group {
                    if let count = card.count {
                        Text("\(shown) \(card.title)")
                            .contentTransition(.numericText())
                            .accessibilityLabel("\(count) \(card.title)")
                    } else {
                        Text(card.title)
                    }
                }
                .font(Theme.font(36, .black))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .padding(.top, 22)
                .opacity(textIn ? 1 : 0)
                .offset(y: textIn ? 0 : 14)
                .accessibilityAddTraits(.isHeader)
                Text(card.line)
                    .font(Theme.font(18, .bold))
                    .foregroundStyle(.white.opacity(0.92))
                    .multilineTextAlignment(.center)
                    .padding(.top, 8)
                    .padding(.horizontal, 32)
                    .opacity(textIn ? 1 : 0)
                    .offset(y: textIn ? 0 : 14)
                Spacer(minLength: 20)
                MomentButton(title: card.button) {
                    Haptics.tap()
                    done()
                }
                .opacity(buttonIn ? 1 : 0)
            }
            if celebrates { ConfettiBurst(trigger: confetti) }
        }
        .onAppear(perform: play)
    }

    private func play() {
        let count = card.count ?? 0
        guard !reduceMotion else {
            pictureIn = true; textIn = true; buttonIn = true; shown = count
            if celebrates { Haptics.success(); confetti += 1; GojSounds.shared.play(.moment) }
            return
        }
        after(0.15) {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.6)) { pictureIn = true }
            if celebrates {
                burst = true
                Haptics.success()
                confetti += 1
                GojSounds.shared.play(.moment)
            }
        }
        after(0.55) {
            withAnimation(.easeOut(duration: 0.35)) { textIn = true }
            // The number runs up to the streak.
            let steps = min(count, 12)
            for step in stride(from: 1, through: max(steps, 1), by: 1) where count > 0 {
                after(Double(step) * 0.05) {
                    withAnimation(.easeOut(duration: 0.12)) { shown = count * step / steps }
                }
            }
        }
        after(1.2) { withAnimation(.easeOut(duration: 0.3)) { buttonIn = true } }
    }
}

// MARK: - The trip: one screen, one tap

/// Goj comes back from a trip. Plays by itself: the postcard flies in, Goj hops in holding the gift
/// and wiggles it now and then. One tap (on him or the button) opens it: the stars count up and the
/// souvenir and the next stop pop out as three chips. Then "Let's go".
private struct TripRevealView: View {
    let trips: Int
    let stars: Int
    let souvenir: Souvenir?
    var openGift: () -> Void
    var done: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var cardIn = false
    @State private var gojIn = false
    @State private var textIn = false
    @State private var buttonIn = false
    @State private var opened = false
    @State private var chips = 0             // how many reward chips are out
    @State private var shownStars = 0
    @State private var sway = false
    @State private var burst = false
    @State private var confetti = 0

    private var chipCount: Int { souvenir == nil ? 2 : 3 }
    /// Where Mei walks now, by its name; home again once every place is reached.
    private var next: String { Souvenir.all.indices.contains(trips) ? Souvenir.all[trips].place : "Home" }
    private var reached: String { souvenir.map { "\(MeiName.shown) reached\n\($0.place)" } ?? "Home again" }

    var body: some View {
        GeometryReader { geo in
            // Everything is sized for a 740 pt tall page and shrinks together on a smaller phone.
            let k = Phone.small ? 0.68 : min(1, max(0.7, geo.size.height / 740))
            ZStack {
                momentBackground
                VStack(spacing: 0) {
                    Spacer(minLength: 4)
                    if let souvenir {
                        PostcardCard(souvenir: souvenir)
                            .frame(width: 208 * k)
                            .fixedSize(horizontal: false, vertical: true)     // or a small phone squeezes the picture
                            .shadow(color: Color(hex: 0x1E2F7A).opacity(0.22), radius: 16, x: 0, y: 9)
                            .rotationEffect(.degrees(cardIn ? (sway ? -2.5 : -5.5) : 16))
                            .offset(x: cardIn ? -34 * k : 260, y: cardIn ? 0 : -260)
                            .opacity(cardIn ? 1 : 0)
                            .zIndex(1)
                    }
                    goj(k, page: geo.size.width)
                        .padding(.top, souvenir == nil ? 0 : -10 * k)
                    texts
                    // Before the gift opens the scene sits in the middle of the page; the chips
                    // make their room as they drop out (owner, 2026-12-18: the bottom looked empty).
                    if opened {
                        chipRow
                            .padding(.top, 16)
                            .padding(.horizontal, 22)
                    }
                    Spacer(minLength: 10)
                    MomentButton(title: opened ? "Let's go" : "Open") {
                        if opened { Haptics.tap(); done() } else { open() }
                    }
                    .opacity(buttonIn ? 1 : 0)
                    .allowsHitTesting(buttonIn)
                }
                ConfettiBurst(trigger: confetti)
            }
        }
        .onAppear(perform: arrive)
    }

    // MARK: Goj

    private func goj(_ k: CGFloat, page: CGFloat) -> some View {
        let height = (souvenir == nil ? 290 : 232) * k * (opened ? 1 : 1.14)
        return Button(action: open) {
            GojRig(pose: .gift(opened: opened), delay: 0.55)
                .frame(height: height)
        }
        .buttonStyle(QuietPress())          // the plain style greys him for a moment when pressed
        .allowsHitTesting(!opened)          // not .disabled: that would grey him out
        .offset(x: souvenir == nil ? 0 : 22 * k, y: gojIn ? 0 : 420)
        .opacity(gojIn ? 1 : 0)
        .background { ZStack { MomentRays(); BurstRing(fired: burst) }.opacity(gojIn ? 1 : 0) }
        .overlay { MomentSparkles().opacity(opened ? 1 : 0) }
        .overlay(alignment: .topTrailing) {
            storyBubble(k, room: (page - height * GojRig.canvas.width / GojRig.canvas.height) / 2 - 14)
        }
        .accessibilityLabel(opened ? "\(MeiName.shown) with the open gift" : "Open the gift")
    }

    /// "Mei's back!" in the welcome's speech bubble at her right, tail toward her (owner, 2026-12-18:
    /// one font; the story stands alone under her). Gone once the gift is open. `room` is how far it may
    /// reach past her picture's right side: it moves left rather than leave the screen, and a longer
    /// nickname takes two lines so it does not cover her face.
    private func storyBubble(_ k: CGFloat, room: CGFloat) -> some View {
        let long = MeiName.shown.count > 5
        let beside = (souvenir == nil ? 60 : 35) * k          // how far in from her picture's right side it starts
        return Text("\(MeiName.shown)'s\(long ? "\n" : " ")back!")
            .font(Theme.font(MeiName.shown.count > 10 ? 15 : 17, .black, scales: false))
            .foregroundStyle(GojoColor.ink)
            .multilineTextAlignment(.center)
            .lineSpacing(1)
            .fixedSize()
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .padding(.bottom, QuizLayout.tail)
            .background(
                QuizBubbleShape(tail: QuizLayout.tail, tailAt: 0.18, corner: 20)
                    .fill(Color.white)
                    .shadow(color: Color(hex: 0x1E2F7A).opacity(0.16), radius: 12, y: 6)
            )
            .scaleEffect(k * (textIn && !opened ? 1 : 0.6), anchor: .bottomLeading)
            .opacity(textIn && !opened ? 1 : 0)
            .alignmentGuide(.trailing) { max(beside, $0.width * k - room) }
            .offset(y: (souvenir == nil ? 22 : 24) * k)
            .allowsHitTesting(false)
            .accessibilityLabel("\(MeiName.shown)'s back!")
            .accessibilityAddTraits(.isHeader)
            .animation(.spring(response: 0.45, dampingFraction: 0.72), value: textIn)
            .animation(.easeOut(duration: 0.25), value: opened)
    }

    // MARK: Words

    private var texts: some View {
        VStack(spacing: 6) {
            if opened {
                Text(reached)
                    .font(Theme.font(souvenir == nil ? 34 : 30, .black))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .minimumScaleFactor(0.7)
                    .transition(.scale(scale: 0.6).combined(with: .opacity))
                    .accessibilityAddTraits(.isHeader)
                Text("A new trip starts.")
                    .font(Theme.font(17, .bold))
                    .foregroundStyle(.white.opacity(0.92))
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .transition(.opacity)
            } else {
                // The story alone under Mei (owner, 2026-12-18); "Mei's back" is in her bubble.
                Text(BalancedLines.split(souvenir?.story ?? Souvenir.homeStory(trip: trips), maxPerLine: 26))
                    .font(Theme.font(22, .heavy))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
                    .transition(.opacity)
            }
        }
        .padding(.top, 14)
        .padding(.horizontal, 28)
        .opacity(textIn ? 1 : 0)
        .offset(y: textIn ? 0 : 14)
    }

    // MARK: Rewards

    private var chipRow: some View {
        HStack(spacing: 10) {
            chip(0, value: "+\(shownStars)", caption: stars == 1 ? "star" : "stars", numeric: true) {
                GlossyIcon(name: "glossy-star", size: 40)
            }
            if let souvenir {
                chip(1, value: souvenir.place, caption: "souvenir") {
                    Image(souvenir.asset).resizable().scaledToFit().frame(width: 46, height: 46)
                }
            }
            chip(chipCount - 1, value: next, caption: "next stop") {
                Image("glossy-paw").renderingMode(.template).resizable().scaledToFit()
                    .foregroundStyle(.white)
                    .padding(9)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(LinearGradient(colors: [Color(hex: 0xFFC95C), Theme.paw], startPoint: .top, endPoint: .bottom)))
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(opened ? "\(stars) stars\(souvenir.map { ", a souvenir from \($0.place)" } ?? ""), next stop \(next)" : "")
        .accessibilityHidden(!opened)
    }

    private func chip<Icon: View>(_ index: Int, value: String, caption: String, numeric: Bool = false,
                                  @ViewBuilder icon: () -> Icon) -> some View {
        let out = chips > index
        return VStack(spacing: 3) {
            icon().frame(height: 46)
            Text(value)
                .font(Theme.font(16, .heavy, scales: false))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.65)
                .contentTransition(numeric ? .numericText() : .identity)
            Text(caption)
                .font(Theme.font(12, .bold, scales: false))
                .foregroundStyle(Theme.muted)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(.white))
        .scaleEffect(out ? 1 : 0.3)
        .offset(y: out ? 0 : -70)          // they come out of the gift above
        .opacity(out ? 1 : 0)
    }

    // MARK: The show

    private func arrive() {
        GojSounds.shared.play(.moment)
        guard !reduceMotion else {
            cardIn = true; gojIn = true; textIn = true; buttonIn = true
            return
        }
        after(0.15) {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.7)) { cardIn = true }
        }
        after(0.55) {
            withAnimation(.spring(response: 0.5, dampingFraction: 0.58)) { gojIn = true }
            Haptics.tap()
        }
        after(0.9) {
            withAnimation(.easeInOut(duration: 3.2).repeatForever(autoreverses: true)) { sway = true }
            withAnimation(.easeOut(duration: 0.35)) { textIn = true }
        }
        after(1.25) {
            withAnimation(.easeOut(duration: 0.3)) { buttonIn = true }
        }
    }

    private func open() {
        guard !opened else { return }
        openGift()
        Haptics.success()
        GojSounds.shared.play(.giftOpen)
        confetti += 1
        burst = true
        withAnimation(.easeOut(duration: 0.2)) { buttonIn = false }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.7)) { opened = true }

        let gap = reduceMotion ? 0.12 : 0.3
        for i in 0..<chipCount {
            after(0.4 + gap * Double(i)) {
                withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.42, dampingFraction: 0.62)) { chips = i + 1 }
                Haptics.slice()
                WheelSounds.shared.tick()
            }
        }
        // The stars run up as their chip lands.
        for step in 1...10 {
            after(0.45 + Double(step) * 0.05) {
                withAnimation(.easeOut(duration: 0.1)) { shownStars = stars * step / 10 }
            }
        }
        after(0.4 + gap * Double(chipCount) + 0.3) {
            withAnimation(.easeOut(duration: 0.3)) { buttonIn = true }
        }
    }
}
