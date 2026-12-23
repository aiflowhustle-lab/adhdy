import SwiftUI

/// A small card from you and Mei to send to a friend (owner: "yes" to the idea, 2026-12-22). No account
/// and no friend list: the card is a picture made on the phone, and it only goes where the person sends
/// it with the system's share sheet. Free for everyone. Mei wears her own coat and clothes on it.
/// Opened from Me. Anything that leaves the app says Mei, never the nickname.
struct FriendHello: Identifiable, Equatable {
    let id: String              // the scene's picture is "Hello" + id once pack 32 is in
    let name: String
    let words: String
    let act: GojHomeRig.Act
    var eyes: GojHomeRig.Eyes = .open
    var blush = false
    var night = false           // white words
    let top: Color
    let bottom: Color

    var scene: String { "Hello" + id }

    static let all: [FriendHello] = [
        FriendHello(id: "Flowers", name: "Thinking of you", words: "Thinking of you.\nNo need to write back.", act: .shy, eyes: .happy, blush: true,
                    top: Color(hex: 0xE2DDFF), bottom: Color(hex: 0xF6F3FF)),
        FriendHello(id: "Hug", name: "A hug", words: "Here is a hug.\nKeep it all day.", act: .miss, eyes: .happy, blush: true,
                    top: Color(hex: 0xFFD9E6), bottom: Color(hex: 0xFFF3F7)),
        FriendHello(id: "Proud", name: "Proud of you", words: "I'm proud of you.\nThat was not easy.", act: .cheer(0), eyes: .happy,
                    top: Color(hex: 0xCBD7FF), bottom: Color(hex: 0xF1F4FF)),
        FriendHello(id: "Morning", name: "Good morning", words: "Good morning!\nHave an easy day.", act: .wave,
                    top: Color(hex: 0xC6E4FF), bottom: Color(hex: 0xF3FAFF)),
        FriendHello(id: "Rest", name: "Rest today", words: "You can rest today.\nIt still counts.", act: .rest, eyes: .half, night: true,
                    top: Color(hex: 0x5068D6), bottom: Color(hex: 0x8DA2F4)),
        FriendHello(id: "Birthday", name: "Birthday", words: "Happy birthday!\nEat the cake first.", act: .dance, eyes: .happy,
                    top: Color(hex: 0xFFE0EB), bottom: Color(hex: 0xEAF0FF)),
    ]
    static let longest = 70

    /// "From Sam and Mei"
    static func from(_ name: String) -> String {
        let who = name.trimmingCharacters(in: .whitespacesAndNewlines)
        return "From \(who.isEmpty ? "me" : who) and Mei"
    }
}

// MARK: - The card

/// 330 x 452 pt: the scene in a white frame, the words at its top, Mei on the floor, who it is from below.
struct HelloCard: View {
    static let size = CGSize(width: 330, height: 452)
    let hello: FriendHello
    let words: String
    let from: String
    let worn: [OutfitID]
    /// The picture that is sent: Mei holds the pose.
    var still = false
    var act: GojHomeRig.Act? = nil
    var eyes: GojHomeRig.Eyes? = nil
    var blush: Bool? = nil

    var body: some View {
        VStack(spacing: 0) {
            ZStack(alignment: .top) {
                HelloScene(hello: hello)
                Text(words)
                    .font(Theme.font(23, .black, scales: false))
                    .foregroundStyle(hello.night ? .white : Theme.ink)
                    .multilineTextAlignment(.center)
                    .lineLimit(4)
                    .minimumScaleFactor(0.6)
                    .frame(width: 270, height: 92)
                    .padding(.top, 18)
                mei
                    .frame(width: 208, height: 220)
                    .offset(x: 14, y: 137)          // the tail is on the right, so the body stands in the middle
            }
            .frame(width: 306, height: 382)
            .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            HStack(spacing: 8) {
                Text(from)
                    .font(Theme.font(17, .heavy, scales: false))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer(minLength: 6)
                Image("SplashCat").resizable().scaledToFit()
                    .frame(width: 24, height: 24)
                    .padding(5)
                    .background(Circle().fill(Theme.peri))
            }
            .padding(.horizontal, 6)
            .frame(height: 46)
        }
        .padding([.horizontal, .top], 12)
        .frame(width: Self.size.width, height: Self.size.height, alignment: .top)
        .background(RoundedRectangle(cornerRadius: 30, style: .continuous).fill(.white))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Card: \(words.replacingOccurrences(of: "\n", with: " ")) \(from)")
    }

    private var mei: some View {
        ZStack {
            ForEach(worn.filter { $0.slot == .floor }) { Image($0.layer).resizable().scaledToFit() }
            GojHomeRig(eyes: eyes ?? hello.eyes, act: act ?? hello.act, wear: worn.filter { $0.slot != .floor }.map(\.layer),
                       happy: !still && (act ?? hello.act).glad, moving: !still, autoBlink: true, blush: blush ?? hello.blush, ownMoon: false)
        }
        .compositingGroup()
    }

    /// The card as a PNG in the temporary folder, on the app's blue.
    @MainActor
    static func file(_ hello: FriendHello, words: String, from: String, worn: [OutfitID]) -> URL? {
        let picture = HelloCard(hello: hello, words: words, from: from, worn: worn, still: true)
            .padding(22)
            .background(LinearGradient(colors: [Theme.periLight, Theme.peri], startPoint: .top, endPoint: .bottom))
        let renderer = ImageRenderer(content: picture)
        renderer.scale = 3
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("Hello from Mei.png")
        guard let data = renderer.uiImage?.pngData(), (try? data.write(to: url, options: .atomic)) != nil else { return nil }
        return url
    }
}

/// The painted scene when it is in the app; until then a soft one drawn here.
private struct HelloScene: View {
    let hello: FriendHello
    private static let heart = "M12 21C5 15.5 2 12 2 8.2 2 5.2 4.3 3 7.1 3 9 3 10.9 4 12 5.7 13.1 4 15 3 16.9 3 19.7 3 22 5.2 22 8.2 22 12 19 15.5 12 21Z"
    private static let star = "M12 1.8L14.9 8.3 22 9.1 16.7 13.9 18.2 20.9 12 17.3 5.8 20.9 7.3 13.9 2 9.1 9.1 8.3Z"

    var body: some View {
        if UIImage(named: hello.scene) != nil {
            Image(hello.scene).resizable().scaledToFill().frame(width: 306, height: 382)
        } else {
            ZStack {
                LinearGradient(colors: [hello.top, hello.bottom], startPoint: .top, endPoint: .bottom)
                Ellipse()
                    .fill(.white.opacity(hello.night ? 0.16 : 0.75))
                    .frame(width: 430, height: 190)
                    .position(x: 153, y: 400)
                bits
            }
            .frame(width: 306, height: 382)
        }
    }

    @ViewBuilder private var bits: some View {
        switch hello.id {
        case "Hug":
            shape(Self.heart, 46, 42, 170, -14, Color(hex: 0xF9A8C4))
            shape(Self.heart, 30, 268, 142, 12, Color(hex: 0xF9A8C4))
            shape(Self.heart, 38, 272, 236, 16, .white)
            shape(Self.heart, 24, 30, 262, -10, .white)
        case "Proud":
            shape(Self.star, 40, 44, 164, -12, .white)
            shape(Self.star, 28, 266, 146, 14, .white)
            shape(Self.star, 34, 274, 230, 8, Theme.peri)
            shape(Self.star, 24, 32, 250, 10, Theme.peri)
        case "Morning":
            Circle().fill(.white.opacity(0.5)).frame(width: 92, height: 92).position(x: 262, y: 160)
            Circle().fill(.white).frame(width: 58, height: 58).position(x: 262, y: 160)
            cloud(74, 44, 172)
            cloud(52, 276, 244)
        case "Rest":
            shape(Self.star, 24, 262, 158, 12, .white)
            shape(Self.star, 16, 40, 150, 10, .white.opacity(0.9))
            shape(Self.star, 11, 74, 190, -8, .white.opacity(0.7))
            shape(Self.star, 13, 278, 236, 14, .white.opacity(0.8))
            shape(Self.star, 10, 30, 240, 0, .white.opacity(0.7))
        case "Birthday":
            balloon(40, 178, Color(hex: 0xF9A8C4))
            balloon(270, 160, Theme.peri)
            balloon(286, 236, Color(hex: 0xC3B4F6))
        default:
            flower(34, 312, 40, Color(hex: 0xF9A8C4))
            flower(66, 350, 30, Color(hex: 0xC3B4F6))
            flower(272, 318, 44, Color(hex: 0xA99BF0))
            flower(238, 356, 28, Color(hex: 0xF9A8C4))
            shape(Self.heart, 26, 262, 160, 12, Color(hex: 0xC3B4F6))
        }
    }

    private func shape(_ d: String, _ size: CGFloat, _ x: CGFloat, _ y: CGFloat, _ turn: Double, _ colour: Color) -> some View {
        SVGShape(d: d, viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
            .fill(colour)
            .frame(width: size, height: size)
            .rotationEffect(.degrees(turn))
            .position(x: x, y: y)
    }
    private func cloud(_ w: CGFloat, _ x: CGFloat, _ y: CGFloat) -> some View {
        ZStack(alignment: .bottom) {
            Capsule().frame(width: w, height: w * 0.36)
            Circle().frame(width: w * 0.5, height: w * 0.5).offset(x: -w * 0.08, y: -w * 0.1)
            Circle().frame(width: w * 0.34, height: w * 0.34).offset(x: w * 0.2, y: -w * 0.08)
        }
        .foregroundStyle(.white)
        .position(x: x, y: y)
    }
    private func balloon(_ x: CGFloat, _ y: CGFloat, _ colour: Color) -> some View {
        VStack(spacing: -1) {
            Ellipse().fill(colour)
                .overlay(alignment: .topLeading) { Ellipse().fill(.white.opacity(0.55)).frame(width: 7, height: 11).rotationEffect(.degrees(24)).offset(x: 9, y: 8) }
                .frame(width: 38, height: 46)
            Capsule().fill(colour).frame(width: 9, height: 5)
            Rectangle().fill(colour.opacity(0.7)).frame(width: 1.5, height: 42)
        }
        .position(x: x, y: y)
    }
    private func flower(_ x: CGFloat, _ y: CGFloat, _ size: CGFloat, _ colour: Color) -> some View {
        ZStack {
            Capsule().fill(Color(hex: 0x8FCDB0)).frame(width: 4, height: size * 1.2).offset(y: size * 0.75)
            ForEach(0..<6, id: \.self) { i in
                Circle().fill(colour).frame(width: size * 0.42, height: size * 0.42)
                    .offset(y: -size * 0.28).rotationEffect(.degrees(Double(i) * 60))
            }
            Circle().fill(Color(hex: 0xFFF6DF)).frame(width: size * 0.34, height: size * 0.34)
        }
        .position(x: x, y: y)
    }
}

// MARK: - The screen

struct FriendHelloView: View {
    @EnvironmentObject private var store: HabitStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage("goj.profileName") private var name = ""
    @State private var hello = FriendHello.all[0]
    @State private var own: String?                 // the person's own words, for every card until taken back
    @State private var file: URL?
    @State private var writing = false
    @State private var turn = 0.0                   // degrees, the card turning over to the next one
    @State private var turning = false
    @State private var here = false
    @State private var acting = true
    @State private var pets = 0

    private var words: String { own ?? hello.words }
    private var from: String { FriendHello.from(name) }

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 17, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(.white.opacity(0.22)))
                }
                .accessibilityLabel("Close")
                Spacer()
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            Text("Say hello to a friend")
                .font(Theme.font(Phone.small ? 21 : 30, .black, scales: false))
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.horizontal, 20)
                .padding(.top, Phone.small ? -40 : 0)
                .accessibilityAddTraits(.isHeader)
            GeometryReader { g in
                let k = min((g.size.width - 48) / HelloCard.size.width, (g.size.height - 34) / HelloCard.size.height, 1.12)
                card
                    .scaleEffect(k)
                    .position(x: g.size.width / 2, y: g.size.height / 2)
            }
            picks
            Button {
                Haptics.tap()
                writing = true
            } label: {
                Label(own == nil ? "Write your own words" : "Change your words", systemImage: "pencil")
                    .font(Theme.font(16, .heavy, scales: false))
                    .foregroundStyle(.white)
                    .frame(minHeight: 44)
                    .padding(.horizontal, 16)
                    .contentShape(Rectangle())
            }
            .buttonStyle(PressScale())
            .padding(.top, Phone.small ? 2 : 8)
            send
                .padding(.horizontal, 24)
                .padding(.top, Phone.small ? 2 : 6)
                .padding(.bottom, Phone.small ? 14 : 8)
        }
        .frame(maxWidth: 560)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(LinearGradient(colors: [Theme.periLight, Theme.peri], startPoint: .top, endPoint: .bottom).ignoresSafeArea())
        .sheet(isPresented: $writing) { HelloWordsSheet(own: $own, suggestion: hello.words) }
        .task(id: "\(hello.id)\(pets)\(writing)") { await play() }
        // The picture is made again a moment after the last change.
        .task(id: "\(hello.id)|\(words)|\(from)") {
            file = nil
            try? await Task.sleep(nanoseconds: 450_000_000)
            guard !Task.isCancelled else { return }
            // Making it can fail while the app is not in front (a system box over it at that moment),
            // which left "Send it" doing nothing: try again until it is there.
            while !Task.isCancelled {
                file = HelloCard.file(hello, words: words, from: from, worn: store.worn)
                if file != nil { return }
                try? await Task.sleep(nanoseconds: 1_000_000_000)
            }
        }
        .onAppear {
            withAnimation(reduceMotion ? nil : .spring(response: 0.6, dampingFraction: 0.7).delay(0.12)) { here = true }
        }
        #if DEBUG
        .onAppear(perform: film)
        #endif
    }

    private var card: some View {
        HelloCard(hello: hello, words: words, from: from, worn: store.worn,
                  act: acting ? hello.act : .stand, eyes: acting ? hello.eyes : .open, blush: acting && hello.blush)
            .overlay { RisingHearts(trigger: pets).offset(y: -70) }
            .contentShape(Rectangle())
            .onTapGesture {
                Haptics.purr()
                pets += 1
            }
            .rotation3DEffect(.degrees(turn), axis: (x: 0, y: 1, z: 0), perspective: 0.45)
            .shadow(color: Color(hex: 0x1E2F7A).opacity(0.2), radius: 18, x: 0, y: 10)
            .rotationEffect(.degrees(here || reduceMotion ? 0 : 9))
            .offset(y: here || reduceMotion ? 0 : 560)
            .gesture(DragGesture(minimumDistance: 24).onEnded { d in
                guard abs(d.translation.width) > 50, let i = FriendHello.all.firstIndex(of: hello) else { return }
                let n = FriendHello.all.count
                pick(FriendHello.all[(i + (d.translation.width < 0 ? 1 : n - 1)) % n], back: d.translation.width > 0)
            })
    }

    private var picks: some View {
        ScrollViewReader { row in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(FriendHello.all) { h in
                        let on = h == hello
                        Button { pick(h) } label: {
                            Text(h.name)
                                .font(Theme.font(15, .heavy, scales: false))
                                .foregroundStyle(on ? Theme.action : .white)
                                .padding(.horizontal, 16)
                                .frame(height: 44)
                                .background(Capsule().fill(on ? .white : .white.opacity(0.2)))
                        }
                        .buttonStyle(PressScale())
                        .accessibilityAddTraits(on ? .isSelected : [])
                        .id(h.id)
                    }
                }
                .padding(.horizontal, 20)
            }
            .onChange(of: hello) { _, h in withAnimation(.easeInOut(duration: 0.3)) { row.scrollTo(h.id, anchor: .center) } }
        }
    }

    @ViewBuilder private var send: some View {
        let label = Text("Send it")
            .font(Theme.font(19, .black, scales: false))
            .foregroundStyle(Theme.action)
            .frame(maxWidth: .infinity)
            .frame(height: 58)
            .background(Capsule().fill(.white))
        if let file {
            ShareLink(item: file, preview: SharePreview("A hello from Mei", image: Image("SplashCat"))) { label }
                .buttonStyle(PressScale())
                .accessibilityHint("Opens the share sheet")
        } else {
            label.accessibilityHidden(true)         // half a second while the picture is made
        }
    }

    // MARK: Motion

    /// The card turns edge on, becomes the next one, and comes round.
    private func pick(_ next: FriendHello, back: Bool = false) {
        guard next != hello, !turning else { return }
        Haptics.tap()
        guard !reduceMotion else { hello = next; return }
        turning = true
        let way = back ? -1.0 : 1.0
        withAnimation(.easeIn(duration: 0.16), completionCriteria: .logicallyComplete) { turn = 90 * way } completion: {
            acting = false
            hello = next
            turn = -90 * way
            withAnimation(.spring(response: 0.42, dampingFraction: 0.68)) { turn = 0 }
            turning = false
        }
    }

    /// Mei does what the card says, stands a while, and does it again.
    private func play() async {
        guard !reduceMotion else { acting = true; return }
        if pets == 0 { try? await Task.sleep(nanoseconds: 250_000_000) }
        while !Task.isCancelled {
            acting = true
            try? await Task.sleep(nanoseconds: 3_200_000_000)
            guard !Task.isCancelled, !writing else { return }
            acting = false
            try? await Task.sleep(nanoseconds: 1_800_000_000)
        }
    }

    #if DEBUG
    /// `-debug.open hello -debug.play hello`: each cue is the next card.
    private func film() {
        if let id = UserDefaults.standard.string(forKey: "debug.hello"), let h = FriendHello.all.first(where: { $0.id == id }) { hello = h }
        guard FilmCue.name == "hello" else { return }
        FilmCue.wait {
            let i = FriendHello.all.firstIndex(of: hello) ?? 0
            pick(FriendHello.all[(i + 1) % FriendHello.all.count])
        }
    }
    #endif
}

/// Two short lines of the person's own.
private struct HelloWordsSheet: View {
    @Binding var own: String?
    let suggestion: String
    @Environment(\.dismiss) private var dismiss
    @State private var draft = ""
    @FocusState private var focused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Your own words")
                .font(Theme.font(24, .heavy))
                .foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
            TextField(suggestion.replacingOccurrences(of: "\n", with: " "), text: $draft, axis: .vertical)
                .font(Theme.font(18, .bold))
                .foregroundStyle(Theme.ink)
                .lineLimit(2...3)
                .padding(.horizontal, 16)
                .padding(.vertical, 12)
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Theme.periWash.opacity(0.6)))
                .focused($focused)
                .onChange(of: draft) { _, now in
                    if now.count > FriendHello.longest { draft = String(now.prefix(FriendHello.longest)) }
                }
            HStack(spacing: 12) {
                Button("Put on the card") {
                    let words = draft.trimmingCharacters(in: .whitespacesAndNewlines)
                    own = words.isEmpty ? nil : words
                    dismiss()
                }
                .buttonStyle(MePill())
                if own != nil {
                    Button("Use \(MeiName.shown)'s words") { own = nil; dismiss() }
                        .font(Theme.font(16, .heavy))
                        .foregroundStyle(Theme.action)
                        .frame(minHeight: 44)
                }
            }
        }
        .padding(24)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color.white.ignoresSafeArea())
        .presentationDetents([.height(280)])
        .presentationDragIndicator(.visible)
        .onAppear { draft = own ?? ""; focused = true }
    }
}
