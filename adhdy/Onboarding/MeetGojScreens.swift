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

// MARK: - 2. His colour

/// Mei's card (owner, 2026-12-17, after a picture of a character trading card; the layout idea only,
/// our cat, colours and words): one big card in the middle with a title tab, Mei waving on soft rays,
/// a name plate and three rows about this Mei. Five round heads under it pick the coat, and a
/// sideways swipe on the card does the same; the card turns over to show the new one.
/// She or he is its own step now (`MeiPronounScreen`).
struct GojColourScreen: View {
    var onNext: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AppStorage(GojCoat.key) private var raw = GojCoat.white.rawValue

    @State private var shown: GojCoat = GojCoat(rawValue: UserDefaults.standard.string(forKey: GojCoat.key) ?? "") ?? .white
    @State private var turn: Double = 0          // the card's turn while it flips, in degrees
    @State private var dealt = false
    @State private var flipping = false

    private var picked: GojCoat { GojCoat(rawValue: raw) ?? .white }

    var body: some View {
        VStack(spacing: 0) {
            MeetTitle(title: "Pick your Mei", line: "Swipe or tap a colour. You can change it later.")
            Spacer(minLength: 0)
            MeiCard(coat: shown)
                .modifier(Floating(seed: 1, big: true))
                .rotation3DEffect(.degrees(turn), axis: (x: 0, y: 1, z: 0), perspective: 0.45)
                .scaleEffect(dealt ? (Phone.small ? 0.8 : 1) : 0.6)
                .opacity(dealt ? 1 : 0)
                .frame(height: Phone.small ? 430 : 540)
                .contentShape(Rectangle())
                .gesture(DragGesture(minimumDistance: 24).onEnded { g in
                    guard abs(g.translation.width) > abs(g.translation.height) else { return }
                    let all = GojCoat.allCases, i = all.firstIndex(of: picked) ?? 0
                    let next = g.translation.width < 0 ? (i + 1) % all.count : (i - 1 + all.count) % all.count
                    pick(all[next], forward: g.translation.width < 0)
                })
                .accessibilityElement(children: .combine)
                .accessibilityAction(named: "Next colour") {
                    let all = GojCoat.allCases
                    pick(all[((all.firstIndex(of: picked) ?? 0) + 1) % all.count], forward: true)
                }
            Spacer(minLength: 0)
            coatRow
                .padding(.bottom, Phone.small ? 12 : 20)
            PrimaryButton(title: "That's my Mei", action: onNext)
                .padding(.horizontal, 24)
                .padding(.bottom, Phone.small ? 16 : 28)
        }
        .padding(.top, Phone.small ? 16 : 56)
        .onAppear {
            shown = picked
            withAnimation(reduceMotion ? .easeOut(duration: 0.2) : .spring(response: 0.6, dampingFraction: 0.7)) { dealt = true }
        }
    }

    /// The five coats as round heads; the picked one sits in a periwinkle ring.
    private var coatRow: some View {
        HStack(spacing: 12) {
            ForEach(GojCoat.allCases) { coat in
                let on = coat == picked
                Button {
                    let all = GojCoat.allCases
                    pick(coat, forward: (all.firstIndex(of: coat) ?? 0) > (all.firstIndex(of: picked) ?? 0))
                } label: {
                    Image(coat.button)
                        .resizable()
                        .scaledToFit()
                        .padding(5)
                        .frame(width: 52, height: 52)
                        .background(Circle().fill(coat.card))
                        .overlay(Circle().strokeBorder(on ? GojoColor.orange : .clear, lineWidth: 3))
                        .scaleEffect(on ? 1.08 : 1)
                }
                .buttonStyle(PressScale())
                .accessibilityLabel(MeiCard.Look.of(coat).title)
                .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
            }
        }
        .animation(.spring(response: 0.3, dampingFraction: 0.7), value: raw)
    }

    /// Saves the coat at once and turns the card over to it.
    private func pick(_ coat: GojCoat, forward: Bool) {
        guard coat != picked, !flipping else { return }
        Haptics.tap()
        raw = coat.rawValue
        guard !reduceMotion else { shown = coat; return }
        flipping = true
        let side: Double = forward ? -90 : 90
        withAnimation(.easeIn(duration: 0.16)) { turn = side }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: 160_000_000)
            shown = coat
            turn = -side
            withAnimation(.spring(response: 0.42, dampingFraction: 0.72)) { turn = 0 }
            try? await Task.sleep(nanoseconds: 250_000_000)
            flipping = false
        }
    }
}

/// A card hanging in the air: it drifts up and down and rocks a little. Still with Reduce Motion.
private struct Floating: ViewModifier {
    var seed: Double
    var big: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        TimelineView(Beat(fps: 30, paused: reduceMotion)) { tl in
            let t = reduceMotion ? 0 : tl.date.timeIntervalSinceReferenceDate
            let a = t / (3.1 + 0.37 * seed) * 2 * .pi + seed * 1.9
            let b = t / (4.3 + 0.29 * seed) * 2 * .pi + seed * 0.8
            content
                .rotationEffect(.degrees(reduceMotion ? 0 : (big ? 0.8 : 2.2) * sin(b)))
                .offset(x: reduceMotion ? 0 : (big ? 0 : 3) * cos(b), y: reduceMotion ? 0 : (big ? 5 : 9) * sin(a))
        }
    }
}

/// Mei's card for one coat: a coloured frame, a title tab, Mei waving on rays, the name plate
/// and three short rows. Laid out on 300 x 500 pt.
struct MeiCard: View {
    var coat: GojCoat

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
                CardRays().fill(Color.white.opacity(0.85))
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                ForEach(Array(Self.sparkles.enumerated()), id: \.offset) { _, sp in
                    Image(systemName: "sparkle")
                        .font(.system(size: sp.2, weight: .black))
                        .foregroundStyle(ink.opacity(0.55))
                        .offset(x: sp.0, y: sp.1)
                }
                GojHomeRig(act: .wave, moving: true, autoBlink: true, coat: coat)
                    .frame(width: 190, height: 201)
                    .offset(y: 14)
            }
            .frame(height: 262)
            .overlay(alignment: .bottomTrailing) {
                Text("MEI")
                    .font(Theme.font(34, .black, scales: false))
                    .foregroundStyle(Theme.ink)
                    .padding(.horizontal, 18)
                    .frame(height: 56)
                    .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color(hex: look.bottom)))
                    .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(.white, lineWidth: 3))
                    .offset(x: -10, y: 22)
            }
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
            .padding(.top, 30)
            .padding(.bottom, 6)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Color(hex: look.wash)).padding(.top, 0))
            .padding(.top, -20)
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

/// Soft rays from the middle of the art panel, as on a trading card.
private struct CardRays: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        let c = CGPoint(x: rect.midX, y: rect.midY + 10)
        let r = max(rect.width, rect.height)
        let n = 12
        for i in 0..<n {
            let a = Double(i) / Double(n) * 2 * .pi
            let w = 0.09
            p.move(to: c)
            p.addLine(to: CGPoint(x: c.x + r * cos(a - w), y: c.y + r * sin(a - w)))
            p.addLine(to: CGPoint(x: c.x + r * cos(a + w), y: c.y + r * sin(a + w)))
            p.closeSubpath()
        }
        return p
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
            MeetTitle(title: "Is Mei a she or a he?", line: "Mei will be called this in the app.")
            Spacer(minLength: 0)
            GojHomeRig(act: picked == nil ? .stand : .cheer(cheer % 3), moving: true, autoBlink: true)
                .frame(width: Phone.small ? 150 : 210, height: Phone.small ? 159 : 222)
                .id(cheer)
                .accessibilityHidden(true)
            Spacer(minLength: 0)
            VStack(spacing: 12) {
                ForEach(MeiPronoun.allCases) { p in
                    let on = picked == p
                    Button {
                        Haptics.tap()
                        raw = p.rawValue
                        cheer += 1
                    } label: {
                        HStack(spacing: 14) {
                            Text(p == .she ? "She" : "He")
                                .font(Theme.font(22, .black, scales: false))
                                .foregroundStyle(GojoColor.ink)
                            Text(p == .she ? "her, hers" : "him, his")
                                .font(Theme.font(15, .semibold, scales: false))
                                .foregroundStyle(GojoColor.inkSoft)
                            Spacer()
                            ZStack {
                                Circle().strokeBorder(on ? GojoColor.orange : Color(hex: 0xD5DAE6), lineWidth: 2.5)
                                if on {
                                    Circle().fill(GojoColor.orange).padding(6)
                                }
                            }
                            .frame(width: 28, height: 28)
                        }
                        .padding(.horizontal, 22)
                        .frame(height: 74)
                        .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(on ? GojoColor.selected : .white))
                        .overlay(RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .strokeBorder(on ? GojoColor.orange : Color(hex: 0xEBEDF2), lineWidth: 2.5))
                    }
                    .buttonStyle(PressScale())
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
        .padding(.top, Phone.small ? 16 : 64)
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
            // Two even lines (owner, 2026-12-17: "I" was left at the end of the first line).
            Text(Phone.small ? "I'm Mei. What should I call you?" : "I'm Mei.\nWhat should I call you?")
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
            GojHomeRig(act: .wave, autoBlink: true)
                .frame(width: Phone.small ? 56 : 132, height: Phone.small ? 60 : 140)
                .padding(.top, 10)
                .accessibilityHidden(true)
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
                .onChange(of: name) { if name.count > 20 { name = String(name.prefix(20)) } }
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
        .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { typing = true } }
    }
}
