import SwiftUI

// MARK: - Tiny friends (owner, 2026-12-15)

/// Small visitors who turn up at Mei's place after good days (a day whose first three habits got
/// ticked). Nobody ever leaves: there is no way to lose one, and nothing counts missed days.
/// Pictures: `Friend<Name>` and `Friend<Name>Happy`, 600 px squares (pack 27). Until a friend's
/// picture is in the app it is left out everywhere, and with none the whole feature is hidden.
struct Friend: Identifiable, Equatable {
    enum Spot { case floor, air }
    let id: String
    let name: String
    let kind: String
    let line: String
    var spot: Spot = .floor

    var art: String { "Friend" + id }
    var happyArt: String { UIImage(named: art + "Happy") != nil ? art + "Happy" : art }

    /// In the order they come.
    static let all: [Friend] = [
        Friend(id: "Pip", name: "Pip", kind: "a snail with a teacup shell", line: "Took three days to cross the rug. No regrets."),
        Friend(id: "Lumi", name: "Lumi", kind: "a moth who loves the lantern", line: "Came for the light. Stayed for you.", spot: .air),
        Friend(id: "Dusty", name: "Dusty", kind: "a dust bunny", line: "Lives under the bed. Says it's cosy."),
        Friend(id: "Biscuit", name: "Biscuit", kind: "a mouse in a tiny scarf", line: "Brought one crumb. It's the good kind."),
        Friend(id: "Comet", name: "Comet", kind: "a firefly", line: "Blinks twice when you tick something.", spot: .air),
        Friend(id: "Moss", name: "Moss", kind: "a frog with a leaf hat", line: "Sits very still. Very good at it."),
        Friend(id: "Button", name: "Button", kind: "a ladybird", line: "Counts her spots when it gets loud."),
        Friend(id: "Hush", name: "Hush", kind: "a baby owl", line: "Up all night. Doesn't judge.", spot: .air),
        Friend(id: "Pebble", name: "Pebble", kind: "a small turtle", line: "Slow is a speed too."),
        Friend(id: "Thimble", name: "Thimble", kind: "a hedgehog", line: "A bit prickly before breakfast."),
        Friend(id: "Puddle", name: "Puddle", kind: "a duckling in rain boots", line: "Rain plans are still plans."),
        Friend(id: "Nimbus", name: "Nimbus", kind: "a little cloud", line: "Followed Mei home from a trip.", spot: .air),
    ]
    static let ready: [Friend] = all.filter { UIImage(named: $0.art) != nil }

    /// Good days to the next visit, by how many have come: the first comes on the first good day.
    static func gap(after met: Int) -> Int { [1, 1, 2, 2, 3, 3, 3, 4, 4, 5, 5, 6][min(met, 11)] }
}

struct FriendMet: Codable, Equatable {
    var id: String
    var date: Date
    var greeted: Bool? = nil       // true once the "someone's here" screen was shown
}

/// A friend, breathing a little. `happy` swaps in the happy picture.
struct FriendFigure: View {
    var friend: Friend
    var size: CGFloat
    var happy = false
    var shape = false             // only the pale outline shape, for one not met yet
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var up = false

    var body: some View {
        ZStack {
            if shape {
                Image(friend.art).renderingMode(.template).resizable().scaledToFit()
                    .foregroundStyle(Color(hex: 0xD5DDF8))
            } else {
                Image(friend.art).resizable().scaledToFit().opacity(happy ? 0 : 1)
                if happy { Image(friend.happyArt).resizable().scaledToFit() }
            }
        }
        .frame(width: size, height: size)
        .scaleEffect(x: 1, y: friend.spot == .floor && up ? 1.03 : 1, anchor: .bottom)
        .offset(y: friend.spot == .air && up ? -size * 0.07 : 0)
        .onAppear {
            guard !reduceMotion, !shape else { return }
            withAnimation(.easeInOut(duration: friend.spot == .air ? 1.7 : 1.3).repeatForever(autoreverses: true)) { up = true }
        }
    }
}

/// Today's visitor on Home. A tap makes it hop, then opens the friends page.
struct FriendVisitor: View {
    var friend: Friend
    var open: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var happy = false
    @State private var hop = false

    var body: some View {
        Button {
            guard !happy else { return }
            Haptics.tap()
            happy = true
            if !reduceMotion {
                withAnimation(.spring(response: 0.2, dampingFraction: 0.5)) { hop = true }
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.5)) { hop = false }
                }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { open(); happy = false }
        } label: {
            VStack(spacing: 0) {
                FriendFigure(friend: friend, size: 44, happy: happy).offset(y: hop ? -14 : 0)
                if friend.spot == .floor {
                    Ellipse().fill(Color.black.opacity(0.07)).frame(width: 32, height: 5).padding(.top, -3)
                }
            }
            .frame(width: 48, height: 52)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(friend.name), \(friend.kind), is visiting. Opens Mei's friends")
    }
}

// MARK: - Someone's here

/// The first meeting: a pale shape hops in, a tap (or a moment) lights it up. One screen, one button.
struct FriendMomentView: View {
    var friend: Friend
    var done: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var here = false
    @State private var shown = false
    @State private var confetti = 0

    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.periLight, Theme.peri], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            VStack(spacing: 0) {
                Spacer()
                ZStack {
                    Circle().fill(.white.opacity(0.16)).frame(width: 290, height: 290)
                    Circle().fill(.white.opacity(0.18)).frame(width: 220, height: 220)
                    FriendFigure(friend: friend, size: 190, shape: true).opacity(shown ? 0 : 1)
                    FriendFigure(friend: friend, size: 190, happy: true)
                        .opacity(shown ? 1 : 0)
                        .scaleEffect(shown || reduceMotion ? 1 : 0.8)
                }
                .offset(x: here || reduceMotion ? 0 : -330)
                .onTapGesture(perform: reveal)
                VStack(spacing: 8) {
                    Text(shown ? "Meet \(friend.name)" : "Someone's here")
                        .font(Theme.font(34, .black))
                        .accessibilityAddTraits(.isHeader)
                    Text(shown ? "\(friend.kind.prefix(1).uppercased() + friend.kind.dropFirst()). \(friend.line)" : "Come on in, little one.")
                        .font(Theme.font(17, .bold))
                        .fixedSize(horizontal: false, vertical: true)
                }
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 34)
                .padding(.top, 30)
                Spacer()
                Button { Haptics.tap(); done() } label: {
                    Text("Say hi")
                        .font(Theme.font(18, .black))
                        .foregroundStyle(Theme.action)
                        .frame(maxWidth: .infinity, minHeight: 58)
                        .background(Capsule().fill(.white))
                }
                .buttonStyle(PressScale())
                .padding(.horizontal, 24)
                .padding(.bottom, 14)
                .opacity(shown ? 1 : 0)
                .disabled(!shown)
            }
            ConfettiBurst(trigger: confetti).allowsHitTesting(false)
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .onAppear {
            withAnimation(reduceMotion ? nil : .spring(response: 0.8, dampingFraction: 0.62).delay(0.2)) { here = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + (reduceMotion ? 0.8 : 1.9)) { reveal() }
        }
    }

    private func reveal() {
        guard !shown else { return }
        Haptics.success()
        if !reduceMotion { confetti += 1 }
        withAnimation(reduceMotion ? .easeInOut(duration: 0.3) : .spring(response: 0.45, dampingFraction: 0.55)) { shown = true }
    }
}

// MARK: - Mei's friends

struct FriendsView: View {
    @EnvironmentObject private var store: HabitStore
    @Environment(\.dismiss) private var dismiss
    @State private var open: Friend?

    var body: some View {
        let met = store.friends
        ZStack {
            LinearGradient(colors: [Theme.periLight, Theme.peri], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            VStack(spacing: 0) {
                ZStack {
                    Text("Mei's friends")
                        .font(Theme.font(22, .black)).foregroundStyle(.white)
                        .accessibilityAddTraits(.isHeader)
                    HStack {
                        Button { Haptics.tap(); dismiss() } label: {
                            Image(systemName: "xmark")
                                .font(.system(size: 17, weight: .bold)).foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                                .background(Circle().fill(.white.opacity(0.22)))
                        }
                        .accessibilityLabel("Close")
                        Spacer()
                    }
                }
                .padding(.horizontal, 18)
                .padding(.top, 8)
                ScrollView(showsIndicators: false) {
                    VStack(spacing: 18) {
                        Text(nextLine)
                            .font(Theme.font(16, .heavy)).foregroundStyle(.white)
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                            .padding(.horizontal, 20)
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 12), count: 3), spacing: 12) {
                            ForEach(Friend.ready) { f in
                                let got = met.contains { $0.id == f.id }
                                Button { Haptics.tap(); open = f } label: {
                                    VStack(spacing: 8) {
                                        FriendFigure(friend: f, size: 76, shape: !got)
                                        Text(got ? f.name : "Not yet")
                                            .font(Theme.font(15, .heavy))
                                            .foregroundStyle(got ? Theme.ink : Theme.muted)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 14)
                                    .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(.white.opacity(got ? 1 : 0.86)))
                                }
                                .buttonStyle(PressScale())
                                .disabled(!got)
                                .accessibilityLabel(got ? "\(f.name), \(f.kind)" : "A friend you haven't met yet")
                            }
                        }
                    }
                    .padding(18)
                }
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .sheet(item: $open) { f in
            VStack(spacing: 10) {
                FriendFigure(friend: f, size: 170, happy: true)
                Text(f.name).font(Theme.font(30, .black)).foregroundStyle(Theme.ink)
                Text(f.kind.prefix(1).uppercased() + f.kind.dropFirst())
                    .font(Theme.font(16, .heavy)).foregroundStyle(Theme.action)
                Text(f.line).font(Theme.font(17, .bold)).foregroundStyle(Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)
                if let m = met.first(where: { $0.id == f.id }) {
                    Text("Met \(m.date.formatted(.dateTime.day().month(.wide)))")
                        .font(Theme.font(14, .bold)).foregroundStyle(Theme.muted)
                }
            }
            .multilineTextAlignment(.center)
            .padding(24)
            .presentationDetents([.height(400)])
            .presentationCornerRadius(34)
            .presentationDragIndicator(.visible)
        }
    }

    private var nextLine: String {
        guard let n = store.goodDaysToNextFriend else { return "Everyone's here. Full house." }
        return n == 1 ? "One more good day and someone new stops by." : "\(n) more good days and someone new stops by."
    }
}
