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

struct MeetTitle: View {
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

// MARK: - 2. His colour

/// Five floating Mei cards (owner, 2026-12-17: "bring back the old look of 5 floating cards but
/// keep this design"): the picked coat's `MeiCard` big in the middle and waving, the other four
/// smaller at the corners, tilted and still, each drifting on its own beat. A tap on a corner card
/// springs it into the middle; a sideways swipe moves to the next coat. Dealt out from the middle
/// when the screen opens. She or he is its own step (`MeiPronounScreen`).
struct GojColourScreen: View {
    var onNext: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(GojCoat.key) private var raw = GojCoat.white.rawValue
    @State private var dealt = false
    @State private var lean: CGSize = .zero
    @State private var celebrating = false
    @State private var start = ChosenStart()

    private var picked: GojCoat { GojCoat(rawValue: raw) ?? .white }
    /// Corner places for the four others, in the 402 pt wide board.
    private static let corners: [(x: CGFloat, y: CGFloat, tilt: Double)] =
        [(-124, -170, -5), (124, -170, 4), (-124, 170, 4), (124, 170, -5)]
    private static let middle: CGFloat = 0.68, corner: CGFloat = 0.4

    var body: some View {
        VStack(spacing: 0) {
            MeetTitle(title: "Pick your Mei", line: "Tap a card. You can change it later.")
                .readFrame { start.title = $0 }
            Spacer(minLength: 0)
            ZStack {
                let others = GojCoat.allCases.filter { $0 != picked }
                ForEach(GojCoat.allCases) { coat in
                    let on = coat == picked
                    let i = others.firstIndex(of: coat) ?? 0
                    let slot = Self.corners[i]
                    Button {
                        pick(coat)
                    } label: {
                        MeiCard(coat: coat, live: on)
                            .modifier(Floating(seed: Double(GojCoat.allCases.firstIndex(of: coat) ?? 0), big: on, lean: on ? lean : .zero))
                    }
                    .buttonStyle(PressableStyle())
                    .scaleEffect(dealt ? (on ? Self.middle : Self.corner) : 0.2)
                    .rotationEffect(.degrees(!dealt ? slot.tilt * 5 : on ? 0 : slot.tilt))
                    .offset(x: on || !dealt ? 0 : slot.x, y: !dealt ? 40 : on ? 0 : slot.y)
                    .opacity(dealt ? 1 : 0)
                    .animation(reduceMotion ? nil : .spring(response: 0.55, dampingFraction: 0.68)
                        .delay(on ? 0 : 0.12 + 0.08 * Double(i)), value: dealt)
                    .zIndex(on ? 1 : 0)
                    .accessibilityLabel(MeiCard.Look.of(coat).title + " Mei")
                    .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
                }
            }
            .frame(width: 402, height: 560)
            .scaleEffect(Phone.small ? 0.78 : 1)
            .frame(height: Phone.small ? 437 : 560)
            .readFrame { start.board = CGPoint(x: $0.midX, y: $0.midY); start.boardScale = Phone.small ? 0.78 : 1 }
            .contentShape(Rectangle())
            .simultaneousGesture(DragGesture(minimumDistance: 8).onChanged { g in
                if !reduceMotion { lean = g.translation }
            }.onEnded { g in
                withAnimation(.spring(response: 0.5, dampingFraction: 0.55)) { lean = .zero }
                guard abs(g.translation.width) > 40, abs(g.translation.width) > abs(g.translation.height) else { return }
                let all = GojCoat.allCases, i = all.firstIndex(of: picked) ?? 0
                pick(all[g.translation.width < 0 ? (i + 1) % all.count : (i - 1 + all.count) % all.count])
            })
            Spacer(minLength: 0)
            PrimaryButton(title: "That's my Mei") {
                var quiet = Transaction(); quiet.disablesAnimations = true
                withTransaction(quiet) { celebrating = true }
            }
                .readFrame { start.button = $0 }
                .padding(.horizontal, 24)
                .padding(.bottom, Phone.small ? 16 : 28)
        }
        .padding(.top, Phone.small ? 16 : 56)
        .onAppear { dealt = true }
        // The celebration over everything, then on to she or he.
        .fullScreenCover(isPresented: $celebrating) {
            MeiChosenView(coat: picked, start: start) {
                var quiet = Transaction(); quiet.disablesAnimations = true
                withTransaction(quiet) { celebrating = false }
                onNext()
            }
            .presentationBackground(.white)
        }
    }

    /// Saves the coat at once; the card springs into the middle and the old one takes a corner.
    private func pick(_ coat: GojCoat) {
        guard coat != picked else { return }
        Haptics.tap()
        withAnimation(reduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.78)) { raw = coat.rawValue }
    }
}

/// A card hanging in the air (owner, 2026-12-17: "make them feel alive"): it drifts up and down,
/// rocks, and turns a little in depth as if it hangs on a breath of air, each card on its own beat.
/// The big one also catches a soft shine every few seconds and leans toward a finger dragging on
/// the board (`lean`). All of it is a function of time on one `Beat`. Still with Reduce Motion.
private struct Floating: ViewModifier {
    var seed: Double
    var big: Bool
    var lean: CGSize = .zero
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        TimelineView(Beat(fps: 30, paused: reduceMotion)) { tl in
            let t = reduceMotion ? 0 : tl.date.timeIntervalSinceReferenceDate
            let a = t / (3.1 + 0.37 * seed) * 2 * .pi + seed * 1.9
            let b = t / (4.3 + 0.29 * seed) * 2 * .pi + seed * 0.8
            let c = t / (5.7 + 0.41 * seed) * 2 * .pi + seed * 2.6
            // The finger's pull, at most about 9 degrees each way.
            let pullX = Double(max(-1, min(1, lean.width / 160))) * 9
            let pullY = Double(max(-1, min(1, lean.height / 160))) * 7
            let depth = reduceMotion ? 0 : (big ? 3.0 : 6.0)
            content
                .overlay { if big && !reduceMotion { Shine(t: t) } }
                .rotation3DEffect(.degrees(depth * sin(c) + pullX), axis: (x: 0, y: 1, z: 0), perspective: 0.5)
                .rotation3DEffect(.degrees(depth * 0.6 * cos(a) - pullY), axis: (x: 1, y: 0, z: 0), perspective: 0.5)
                .rotationEffect(.degrees(reduceMotion ? 0 : (big ? 0.8 : 2.2) * sin(b)))
                .offset(x: reduceMotion ? 0 : (big ? 0 : 3) * cos(b), y: reduceMotion ? 0 : (big ? 5 : 9) * sin(a))
        }
    }
}

/// A soft band of light that sweeps across the big card once every 4.5 s.
private struct Shine: View {
    var t: Double

    var body: some View {
        let cycle = 4.5, sweep = 1.1
        let p = t.truncatingRemainder(dividingBy: cycle) / sweep     // 0...1 while it sweeps
        GeometryReader { geo in
            let w = geo.size.width
            LinearGradient(colors: [.white.opacity(0), .white.opacity(0.3), .white.opacity(0)],
                           startPoint: .leading, endPoint: .trailing)
                .frame(width: w * 0.45, height: geo.size.height * 1.6)
                .rotationEffect(.degrees(22))
                .offset(x: -w * 0.6 + (w * 1.7) * min(p, 1), y: -geo.size.height * 0.3)
                .opacity(p < 1 ? 1 : 0)
        }
        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .blendMode(.plusLighter)
        .allowsHitTesting(false)
    }
}

/// Mei's card for one coat: a coloured frame, a title tab, Mei waving on rays, the name plate
/// and three short rows. Laid out on 300 x 500 pt.
struct MeiCard: View {
    var coat: GojCoat
    /// Waves and blinks; the corner cards stand still (they are small and many).
    var live = true

    /// What each coat's card says, and its colours.
    struct Look {
        var title: String       // on the tab
        var top: UInt32, bottom: UInt32   // the frame
        var wash: UInt32        // the art panel and rows
        var loves: String
        var goodAt: String
        var move: String

        static func of(_ coat: GojCoat) -> Look {
            switch coat {
            case .white:  return Look(title: "Snow white", top: 0x8EA5FA, bottom: 0xC3CEFF, wash: 0xEEF1FE,
                                      loves: "Sunny windows and clean socks", goodAt: "Staying calm", move: "Slow blink")
            case .black:  return Look(title: "Midnight", top: 0x4F5674, bottom: 0x9097B5, wash: 0xECEDF4,
                                      loves: "Quiet nights and warm tea", goodAt: "Focus", move: "Big stretch")
            case .orange: return Look(title: "Ginger", top: 0xFF9F5A, bottom: 0xFFD2A6, wash: 0xFFF2E6,
                                      loves: "Snacks. All of them.", goodAt: "Cheering you on", move: "Happy wiggle")
            case .grey:   return Look(title: "Misty grey", top: 0x8D97AE, bottom: 0xCBD1DE, wash: 0xF0F2F6,
                                      loves: "Rainy days and soft blankets", goodAt: "Patience", move: "Sleepy yawn")
            case .pink:   return Look(title: "Rosy pink", top: 0xF28DB8, bottom: 0xFFCFE2, wash: 0xFFF0F6,
                                      loves: "Flowers and kind words", goodAt: "Hugs", move: "Tiny wave")
            }
        }
    }

    private var look: Look { .of(coat) }

    var body: some View {
        let ink = Color(hex: look.top)
        VStack(spacing: 0) {
            // The art: Mei waving on soft rays, the name plate over its bottom right corner.
            ZStack {
                RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color(hex: look.wash))
                // A soft glow behind Mei, not trading-card rays and name plate (owner, 2026-12-17).
                Circle().fill(Color.white.opacity(0.9)).frame(width: 190, height: 190).blur(radius: 18).offset(y: 10)
                ForEach(Array(Self.sparkles.enumerated()), id: \.offset) { _, sp in
                    Image(systemName: "sparkle")
                        .font(.system(size: sp.2, weight: .black))
                        .foregroundStyle(ink.opacity(0.55))
                        .offset(x: sp.0, y: sp.1)
                }
                GojHomeRig(act: live ? .wave : .stand, moving: live, autoBlink: live, coat: coat)
                    .frame(width: 190, height: 201)
                    .offset(y: 14)
            }
            .frame(height: 262)
            .padding(.top, 24)
            .zIndex(1)

            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 3) {
                    HStack(spacing: 10) {
                        Image("glossy-heart").resizable().scaledToFit().frame(width: 24, height: 24)
                        Text("LOVES")
                            .font(Theme.font(12, .black, scales: false))
                            .foregroundStyle(Theme.muted)
                    }
                    Text(look.loves)
                        .font(Theme.font(15, .bold, scales: false))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1).minimumScaleFactor(0.8)
                        .padding(.leading, 34)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                Divider().overlay(Color.white)
                row(icon: "glossy-star", label: "GOOD AT") {
                    Text(look.goodAt)
                        .font(Theme.font(15, .heavy, scales: false))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1).minimumScaleFactor(0.75)
                        .padding(.horizontal, 12)
                        .frame(height: 30)
                        .background(Capsule().fill(Color(hex: look.bottom).opacity(0.7)))
                }
                Divider().overlay(Color.white)
                row(icon: "glossy-spark", label: "MOVE") {
                    Text(look.move)
                        .font(Theme.font(15, .bold, scales: false))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1).minimumScaleFactor(0.8)
                }
            }
            .padding(.top, 14)
            .padding(.bottom, 6)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color(hex: look.wash)).padding(.top, 0))
            .padding(.top, 10)
        }
        .padding(.horizontal, 14)
        .padding(.bottom, 16)
        .frame(width: 300)
        .background(
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .fill(LinearGradient(colors: [Color(hex: look.top), Color(hex: look.bottom)], startPoint: .top, endPoint: .bottom))
                .shadow(color: Color(hex: look.top).opacity(0.35), radius: 22, y: 12)
        )
        .overlay(alignment: .topLeading) {
            Text(look.title)
                .font(Theme.font(15, .black, scales: false))
                .foregroundStyle(Theme.ink)
                .padding(.horizontal, 14)
                .frame(height: 34)
                .background(RoundedRectangle(cornerRadius: 12, style: .continuous).fill(Color(hex: look.wash)))
                .overlay(RoundedRectangle(cornerRadius: 12, style: .continuous).strokeBorder(.white, lineWidth: 2.5))
                .offset(x: 24, y: 6)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(look.title) Mei. Loves \(look.loves). Good at \(look.goodAt). Move: \(look.move).")
    }

    private static let sparkles: [(CGFloat, CGFloat, CGFloat)] = [(-104, -84, 15), (100, -60, 11), (-92, 40, 10), (112, 28, 13), (60, -104, 9)]

    private func row<V: View>(icon: String, label: String, @ViewBuilder value: () -> V) -> some View {
        HStack(spacing: 10) {
            Image(icon).resizable().scaledToFit().frame(width: 24, height: 24)
            Text(label)
                .font(Theme.font(12, .black, scales: false))
                .foregroundStyle(Theme.muted)
                .fixedSize()
            Spacer(minLength: 8)
            value().layoutPriority(1)
        }
        .padding(.horizontal, 14)
        .frame(height: 50)
    }
}

// MARK: - 2b. She or he (owner, 2026-12-17: its own step)

struct MeiPronounScreen: View {
    var onNext: () -> Void
    @AppStorage(MeiPronoun.key) private var raw = ""
    @State private var cheer = 0
    private var picked: MeiPronoun? { MeiPronoun(rawValue: raw) }

    var body: some View {
        VStack(spacing: 0) {
            MeetTitle(title: "Is Mei a she or a he?", line: "So Mei's words sound right.")
            Spacer(minLength: 0)
            WelcomeMei(width: Phone.small ? 150 : 210, cue: cheer == 0 ? .hello : cheer % 2 == 1 ? .love : .glad, beat: cheer)
            Spacer(minLength: 0)
            VStack(spacing: 12) {
                ForEach(Array(MeiPronoun.allCases.enumerated()), id: \.element) { n, p in
                    let on = picked == p
                    Button {
                        Haptics.tap()
                        withAnimation(.spring(response: 0.32, dampingFraction: 0.6)) { raw = p.rawValue }
                        cheer += 1
                    } label: {
                        HStack(spacing: 14) {
                            Text(p.label)
                                .font(Theme.font(22, .black, scales: false))
                                .foregroundStyle(GojoColor.ink)
                            Text(p == .she ? "her, hers" : "him, his")
                                .font(Theme.font(15, .semibold, scales: false))
                                .foregroundStyle(GojoColor.inkSoft)
                            Spacer()
                            ZStack {
                                Circle().strokeBorder(on ? GojoColor.orange : Color(hex: 0xD5DAE6), lineWidth: 2.5)
                                if on {
                                    Circle().fill(GojoColor.orange).padding(6).transition(.scale)
                                }
                            }
                            .frame(width: 28, height: 28)
                        }
                        .padding(.horizontal, 22)
                        .frame(height: Phone.small ? 60 : 68)
                        .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(on ? GojoColor.selected : .white))
                        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .strokeBorder(on ? GojoColor.orange : Color(hex: 0xEBEDF2), lineWidth: 2.5))
                    }
                    .buttonStyle(PressScale())
                    .arrives(n)
                    .accessibilityLabel(p.label)
                    .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
                }
            }
            .padding(.horizontal, 24)
            PrimaryButton(title: "Next", isEnabled: picked != nil, action: onNext)
                .padding(.horizontal, 24)
                .padding(.top, 22)
                .padding(.bottom, Phone.small ? 16 : 28)
        }
        .padding(.top, Phone.small ? 46 : 64)          // under the back button on a small phone
        .filmed { n in
            if n > 2 { onNext(); return }
            withAnimation(.spring(response: 0.32, dampingFraction: 0.6)) { raw = n == 1 ? "she" : "he" }
            cheer += 1
        }
    }
}

// MARK: - 3. Your name

struct YourNameScreen: View {
    @Binding var name: String
    var onNext: () -> Void
    @State private var cue = WelcomeMei.Cue.hello
    @State private var beat = 0
    @FocusState private var typing: Bool

    private let meiWidth: CGFloat = Phone.small ? 56 : 132
    private var clean: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        VStack(spacing: 0) {
            // Two even lines (owner, 2026-12-17: "I" was left at the end of the first line).
            Text(Phone.small ? "I'm \(MeiName.shown). What should I call you?" : "I'm \(MeiName.shown).\nWhat should I call you?")
                .font(Theme.font(21, .black, scales: false))
                .foregroundStyle(GojoColor.ink)
                .multilineTextAlignment(.center)
                .lineLimit(Phone.small ? 1 : nil)           // a small phone has the keyboard up and little room
                .minimumScaleFactor(0.75)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, Phone.small ? 16 : 22)
                .padding(.vertical, Phone.small ? 11 : 18)
                .frame(maxWidth: .infinity)
                .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(GojoColor.option))
                .padding(.horizontal, 24)
            // Mei gives way to the keyboard: everything else keeps its size, so "Skip" stays above it
            // and the back button is not pushed up beside the clock.
            GeometryReader { geo in
                WelcomeMei(width: min(meiWidth, geo.size.height * 510 / 540), cue: cue, beat: beat)
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            .frame(maxHeight: meiWidth * 540 / 510)
            .layoutPriority(1)
            .padding(.top, 10)
            TextField("Your name", text: $name)
                .font(Theme.font(20, .heavy, scales: false))
                .foregroundStyle(GojoColor.ink)
                .multilineTextAlignment(.center)
                .textContentType(nil)           // no AutoFill pill over the line under the field
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .focused($typing)
                .onSubmit { if !clean.isEmpty { onNext() } }
                .onChange(of: name) { old, new in
                    if new.count > 20 { name = String(new.prefix(20)); return }
                    cue = new.count > old.count ? .letter : .erased
                    beat += 1
                }
                .frame(height: 60)
                .padding(.horizontal, 18)
                .background(ChunkyCard(fill: .white, edge: GojoColor.line, radius: 20))
                .padding(.horizontal, 24)
                .padding(.top, Phone.small ? 6 : 14)
            Text("Only you can see it. You can change it later.")
                .font(Theme.font(13, .semibold, scales: false))
                .foregroundStyle(GojoColor.inkSoft)
                .padding(.top, Phone.small ? 8 : 12)
            PrimaryButton(title: "Next", isEnabled: !clean.isEmpty) { typing = false; onNext() }
                .padding(.horizontal, 24)
                .padding(.top, Phone.small ? 8 : 18)
            Button { name = ""; typing = false; onNext() } label: {
                Text("Skip")
                    .font(Theme.font(16, .heavy, scales: false))
                    .foregroundStyle(GojoColor.inkSoft)
                    .frame(minWidth: 88, minHeight: 44)
            }
            .padding(.top, Phone.small ? 0 : 4)
            Spacer(minLength: 0)
        }
        .padding(.top, Phone.small ? 46 : 64)
        .filmed { n in
            guard n == 1 else { typing = false; onNext(); return }
            for (i, c) in "Sam".enumerated() {
                DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.22) { name.append(c) }
            }
        }
        .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { typing = true } }
    }
}

// MARK: - 2c. A nickname for Mei

/// Optional (owner, 2026-12-17). "Keep Mei" is the big easy way on; a nickname shows only in
/// the lines inside the app (`MeiName.shown`), never in the app's name or notifications.
struct MeiNicknameScreen: View {
    var onNext: () -> Void
    @AppStorage(MeiName.key) private var saved = ""
    @State private var text = ""
    @State private var cue = WelcomeMei.Cue.hello
    @State private var beat = 0
    /// Mei says the new name back for a moment before the next screen.
    @State private var named = false
    @FocusState private var typing: Bool

    private var clean: String { MeiName.clean(text) }

    var body: some View {
        VStack(spacing: 0) {
            MeetTitle(title: "Want to give Mei a nickname?",
                      line: "You can change it later.")
                .fixedSize(horizontal: false, vertical: true)      // it was cut off with the keyboard up
                .opacity(named ? 0 : 1)
                .animation(.easeOut(duration: 0.12), value: named)
                .overlay {
                    if named {
                        Text("\(clean)!\nI love it.")
                            .font(Theme.font(28, .black, scales: false))
                            .foregroundStyle(GojoColor.ink)
                            .multilineTextAlignment(.center)
                            .minimumScaleFactor(0.7)
                            .transition(.scale(scale: 0.7).combined(with: .opacity)
                                .animation(.spring(response: 0.4, dampingFraction: 0.62).delay(0.12)))
                    }
                }
            WelcomeMei(width: meiWidth, cue: cue, beat: beat)
                .padding(.top, Phone.small ? 4 : 18)
            TextField("Mei", text: $text)
                .font(Theme.font(20, .heavy, scales: false))
                .foregroundStyle(GojoColor.ink)
                .multilineTextAlignment(.center)
                .textContentType(nil)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .focused($typing)
                .onSubmit { typing = false }
                .onChange(of: text) { old, new in
                    if new.count > MeiName.maxLength { text = String(new.prefix(MeiName.maxLength)); return }
                    guard typing else { return }            // the saved one filling in is not typing
                    cue = new.count > old.count ? .letter : .erased
                    beat += 1
                }
                .frame(height: 60)
                .padding(.horizontal, 18)
                .background(ChunkyCard(fill: .white, edge: GojoColor.line, radius: 20))
                .padding(.horizontal, 24)
                .padding(.top, Phone.small ? 6 : 14)
                .accessibilityLabel("Nickname for Mei")
            Spacer(minLength: 0)
            PrimaryButton(title: clean.isEmpty ? "Keep Mei" : buttonTitle, action: useIt)
            .padding(.horizontal, 24)
            .padding(.bottom, Phone.small || typing ? 12 : 28)
        }
        .padding(.top, Phone.small ? 16 : 64)
        .animation(.spring(response: 0.36, dampingFraction: 0.9), value: typing)     // Mei and the field together
        .filmed { n in
            guard n == 1 else { useIt(); return }
            typing = true
            for (i, c) in "Biscuit".enumerated() {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.7 + Double(i) * 0.2) { text.append(c) }
            }
        }
        .onAppear { text = saved }
    }

    /// Smaller while the keyboard is up, so everything fits above it.
    private var meiWidth: CGFloat { Phone.small ? (typing ? 60 : 96) : (typing ? 118 : 170) }

    private func useIt() {
        guard !named else { return }
        typing = false
        saved = clean
        guard !clean.isEmpty else { onNext(); return }
        withAnimation(.spring(response: 0.4, dampingFraction: 0.62)) { named = true }
        cue = .love
        beat += 1
        Haptics.typeTick()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) { onNext() }
    }

    private var buttonTitle: String {
        switch MeiPronoun.current {
        case .she: return "Call her \(clean)"
        case .he: return "Call him \(clean)"
        case nil: return "Use \(clean)"
        }
    }
}
