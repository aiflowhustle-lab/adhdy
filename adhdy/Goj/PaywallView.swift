import SwiftUI

/// The Mei Plus paywall (test page 2026-12-19, real since 2026-12-21; the layout idea from another
/// app's paywall, our pictures, words and colours). Apple's rules it follows (guideline 3.1.2 and the
/// subscriptions page): the name, length, price and what you get are on the page, the billed amount
/// is the biggest price, Restore, the terms and the privacy policy work, nothing hides the X, there is
/// no trial switch, no countdown and no made-up discount.
struct PaywallView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @EnvironmentObject private var store: HabitStore
    @ObservedObject private var plus = MeiPlus.shared
    @State private var pick = MeiPlus.yearlyID
    @State private var start = Date.distantFuture
    @State private var shown = false             // the page's parts have come in
    @State private var busy = false
    @State private var note: String?
    @State private var done = false

    private var plan: PlusPlan? { plus.plans.first { $0.id == pick } }

    var body: some View {
        ZStack {
            page
                .accessibilityHidden(done)
            if done {
                PlusThanks { dismiss() }
                    .transition(.opacity)
            }
        }
        .interactiveDismissDisabled(busy)
        .task {
            PlusOffer.noteSeen()
            await plus.load()
        }
        .task { await play() }
    }

    /// Starts the pictures once the page has slid in, with a tap of vibration on each beat. Closing
    /// the page stops it.
    private func play() async {
        let wait = 0.3 + UserDefaults.standard.double(forKey: "debug.paywallDelay")   // debug: wait out the opening logo in recordings
        start = Date().addingTimeInterval(wait)
        guard !reduceMotion else { shown = true; return }
        try? await Task.sleep(for: .seconds(max(0, wait - 0.2)))
        shown = true
        for at in PaywallTiming.taps {
            let left = start.addingTimeInterval(at).timeIntervalSinceNow
            if left > 0 { try? await Task.sleep(for: .seconds(left)) }
            guard !Task.isCancelled, !done else { return }
            Haptics.typeTick()
        }
    }

    // MARK: The page

    private var page: some View {
        VStack(spacing: 0) {
            topBar
            Text("Less chaos.\(Phone.small ? " " : "\n")More you.")
                .font(Theme.font(Phone.small ? 25 : 31, .black, scales: false))
                .foregroundStyle(GojoColor.ink)
                .multilineTextAlignment(.center)
                .lineSpacing(-4)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityAddTraits(.isHeader)
                .accessibilityLabel("Mei Plus. Less chaos. More you.")

            PaywallReveal(start: start, still: reduceMotion) { name, dim, zoom in picture(name, dim: dim, zoom: zoom) }
                .padding(.horizontal, 24)
                .padding(.top, Phone.small ? 8 : 14)
                .frame(maxHeight: 380)
                .layoutPriority(-1)              // the pictures give way first on a short phone

            perks
                .padding(.top, Phone.small ? 12 : 22)
                .padding(.horizontal, 28)

            Spacer(minLength: 0)

            bottom
        }
        .frame(maxWidth: 520)
        .frame(maxWidth: .infinity)
        .background(Color.white.ignoresSafeArea())
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    private var topBar: some View {
        HStack {
            Button { Haptics.tap(); dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 16, weight: .heavy))
                    .foregroundStyle(Theme.muted)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Close")
            Spacer()
            Button(action: restore) {
                Text("Restore")
                    .font(Theme.font(15, .bold, scales: false))
                    .foregroundStyle(Theme.muted)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Restore a purchase")
        }
        .overlay {
            Text("Mei Plus")
                .font(Theme.font(14, .black, scales: false))
                .foregroundStyle(Theme.action)
                .padding(.horizontal, 14)
                .frame(height: 30)
                .background(Capsule().fill(Theme.periWash))
                .accessibilityHidden(true)       // read with the title
        }
        .disabled(busy)
        .padding(.leading, 14)
        .padding(.trailing, 28)                 // in line with the list, as the X is
    }

    /// What you get, by name and number (3.1.2(c)), and what never costs anything.
    private var perks: some View {
        VStack(alignment: .leading, spacing: Phone.small ? 5 : 9) {
            perk(0, OutfitID.strawberryBonnet.icon, "\(MeiPlus.outfits.count / 3) full outfit sets for \(MeiName.shown)")
            perk(1, Decor.floorCatTree.rawValue, "\(MeiPlus.decor.count) more pieces for \(MeiName.shown)'s room")
            perk(2, "PlusIsland", "The cloud island, a second home", fills: true)
            Text("Your goals, streak and reminders stay free.")
                .font(Theme.font(14, .bold, scales: false))
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 2)
                .modifier(ComesIn(shown: shown, order: 3))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func perk(_ order: Int, _ icon: String, _ text: String, fills: Bool = false) -> some View {
        let tile: CGFloat = Phone.small ? 28 : 38
        return HStack(spacing: 12) {
            Image(icon).resizable().scaledToFit()
                .frame(width: fills ? tile : tile * 0.74, height: fills ? tile : tile * 0.74)
                .frame(width: tile, height: tile)
                .background(Theme.periWash)
                .clipShape(RoundedRectangle(cornerRadius: tile * 0.32, style: .continuous))
                .accessibilityHidden(true)
            Text(text)
                .font(Theme.font(16, .heavy, scales: false))
                .foregroundStyle(GojoColor.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .modifier(ComesIn(shown: shown, order: order))
    }

    // MARK: Plans and the button

    @ViewBuilder private var bottom: some View {
        VStack(spacing: 0) {
            if plus.plans.isEmpty {
                noPrices
                    .frame(height: 104)
            } else {
                HStack(spacing: 12) {
                    ForEach(plus.plans) { planCard($0) }
                }
                .fixedSize(horizontal: false, vertical: true)
            }

            Button(action: buy) {
                ZStack {
                    Text(plan?.button ?? "Get Mei Plus").opacity(busy ? 0 : 1)
                    if busy { ProgressView().tint(.white) }
                }
                .font(Theme.font(18, .black, scales: false))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: Phone.small ? 52 : 58)
                .background(Capsule().fill(LinearGradient(colors: [Color(hex: 0x6480F2), Theme.action], startPoint: .top, endPoint: .bottom)))
                .shadow(color: Theme.action.opacity(0.28), radius: 12, y: 6)
                .opacity(plan == nil ? 0.45 : 1)
            }
            .buttonStyle(PressScale())
            .disabled(busy || plan == nil)
            .accessibilityLabel(busy ? "One moment" : plan?.button ?? "Get Mei Plus")
            .padding(.top, Phone.small ? 10 : 16)

            // The full price again right under the button, in words that can be read.
            Text(note ?? plan.map { "\($0.terms) Renews by itself until you cancel. Cancel anytime in your Apple account." } ?? " ")
                .font(Theme.font(12, note == nil ? .semibold : .heavy, scales: false))
                .foregroundStyle(note == nil ? Theme.muted : Theme.ink)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(minHeight: 32, alignment: .top)
                .padding(.horizontal, 12)
                .padding(.top, Phone.small ? 6 : 10)

            HStack(spacing: 22) {
                Link("Terms of use", destination: MeiLinks.terms).frame(minHeight: 44).contentShape(Rectangle())
                Link("Privacy policy", destination: MeiLinks.privacy).frame(minHeight: 44).contentShape(Rectangle())
            }
            .font(Theme.font(12, .heavy, scales: false))
            .foregroundStyle(Theme.muted)
            .frame(height: Phone.small ? 30 : 36)
        }
        .padding(.horizontal, 20)
        .padding(.top, Phone.small ? 16 : 20)   // room for the "Save" pill under the free line
        .padding(.bottom, 2)
    }

    /// No prices, nothing to buy: say so and offer to try again, never a made-up price.
    private var noPrices: some View {
        VStack(spacing: 6) {
            if plus.loading {
                ProgressView().tint(Theme.action)
            } else {
                Text("The App Store isn't answering right now.")
                    .font(Theme.font(15, .bold, scales: false))
                    .foregroundStyle(Theme.muted)
                Button {
                    Haptics.tap()
                    Task { await plus.load() }
                } label: {
                    Text("Try again")
                        .font(Theme.font(16, .black, scales: false))
                        .foregroundStyle(Theme.action)
                        .frame(minWidth: 88, minHeight: 44)
                        .contentShape(Rectangle())
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func planCard(_ p: PlusPlan) -> some View {
        let on = pick == p.id
        return Button {
            Haptics.tap()
            note = nil
            withAnimation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.75)) { pick = p.id }
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                Text(p.yearly ? "12 months" : "1 month")
                    .font(Theme.font(15, .heavy, scales: false))
                    .foregroundStyle(GojoColor.ink)
                // 3.1.2: the amount that is billed is the biggest price on the page.
                HStack(alignment: .firstTextBaseline, spacing: 3) {
                    Text(p.price).font(Theme.font(24, .black, scales: false)).foregroundStyle(on ? Theme.action : GojoColor.ink)
                    Text(p.yearly ? "a year" : "a month").font(Theme.font(12, .bold, scales: false)).foregroundStyle(Theme.muted)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                Text(p.perMonth.map { "\($0) a month" } ?? "Billed monthly")
                    .font(Theme.font(12, .semibold, scales: false))
                    .foregroundStyle(Theme.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
            .padding(.horizontal, 16)
            .padding(.vertical, Phone.small ? 11 : 15)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(on ? Color(hex: 0xEEF2FF) : .white))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous)
                .strokeBorder(on ? Theme.action : Color(hex: 0xE3E7F0), lineWidth: on ? 2.5 : 1.5))
            .overlay(alignment: .topTrailing) {
                Image(systemName: on ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 20, weight: .semibold))
                    .foregroundStyle(on ? Theme.action : Color(hex: 0xD3D8E4))
                    .padding(12)
            }
            .overlay(alignment: .top) {
                if let save = p.save {
                    Text("Save \(save)%")
                        .font(Theme.font(12, .black, scales: false))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .frame(height: 24)
                        .background(Capsule().fill(Theme.action))
                        .offset(y: -12)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressScale())
        .disabled(busy)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(p.yearly ? "12 months" : "1 month"), \(p.terms)" + (p.save.map { " Saves \($0) percent." } ?? ""))
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
    }

    private func picture(_ name: String, dim: Bool, zoom: Double = 1) -> some View {
        Color.clear
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .overlay(Image(name).resizable().scaledToFill().saturation(dim ? 0.55 : 1).scaleEffect(zoom))
            .clipped()
            .accessibilityHidden(true)
    }

    // MARK: Actions

    private func buy() {
        guard let plan, !busy else { return }
        Haptics.typeTick()
        busy = true
        note = nil
        Task {
            let outcome = await plus.buy(plan)
            busy = false
            switch outcome {
            case .bought: finish()
            case .cancelled: break               // their choice: say nothing
            case .waiting: note = "Waiting for approval. Mei Plus opens by itself after that."
            case .failed: note = "That didn't work. Check your connection and try again."
            }
        }
    }

    private func restore() {
        guard !busy else { return }
        Haptics.tap()
        busy = true
        note = nil
        Task {
            let outcome = await plus.restore()
            busy = false
            switch outcome {
            case .bought: finish()
            case .cancelled, .waiting: break
            case .failed: note = "No Mei Plus found on this Apple account."
            }
        }
    }

    private func finish() {
        Haptics.success()
        withAnimation(.easeInOut(duration: reduceMotion ? 0.2 : 0.35)) { done = true }
    }
}

/// The page's parts rise in one after another, quickly; they can be read and tapped the whole time.
private struct ComesIn: ViewModifier {
    var shown: Bool
    var order: Int
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .opacity(shown || reduceMotion ? 1 : 0)
            .offset(y: shown || reduceMotion ? 0 : 10)
            .animation(.spring(response: 0.45, dampingFraction: 0.85).delay(0.12 + Double(order) * 0.08), value: shown)
    }
}

/// After buying or restoring: Mei in the first Plus set, a dance, and one button.
private struct PlusThanks: View {
    var close: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var act: GojHomeRig.Act = .stand
    @State private var up = false
    @State private var confetti = 0

    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.periLight, Theme.peri], startPoint: .top, endPoint: .bottom).ignoresSafeArea()
            VStack(spacing: 0) {
                Spacer()
                GojDressed(wearing: [.strawberryBonnet, .ginghamKerchief, .strawberryPicnic], act: act,
                           eyes: act == .stand ? .sparkle : .happy, happy: true)
                    .frame(width: Phone.small ? 189 : 227, height: Phone.small ? 200 : 240)
                    .shadow(color: Theme.periShadow, radius: 12, y: 10)
                    .scaleEffect(up ? 1 : 0.7, anchor: .bottom)
                    .opacity(up ? 1 : 0)
                Text("Thank you!")
                    .font(Theme.font(34, .black, scales: false))
                    .foregroundStyle(.white)
                    .padding(.top, 26)
                    .accessibilityAddTraits(.isHeader)
                Text("Mei Plus is yours.\nThe new outfits are in the closet.")
                    .font(Theme.font(17, .heavy, scales: false))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(.top, 6)
                Spacer()
                Button {
                    Haptics.typeTick()
                    close()
                } label: {
                    Text("Let's go")
                        .font(Theme.font(18, .black, scales: false))
                        .foregroundStyle(Theme.action)
                        .frame(maxWidth: .infinity)
                        .frame(height: 58)
                        .background(Capsule().fill(.white))
                }
                .buttonStyle(PressScale())
                .padding(.horizontal, 24)
                .padding(.bottom, 18)
            }
            .frame(maxWidth: 520)
            ConfettiBurst(trigger: confetti)
        }
        .task {
            guard !reduceMotion else { up = true; act = .cheer(0); return }
            withAnimation(.spring(response: 0.45, dampingFraction: 0.6)) { up = true }
            try? await Task.sleep(for: .seconds(0.25))
            confetti += 1
            act = .dance
            try? await Task.sleep(for: .seconds(2.2))
            guard !Task.isCancelled else { return }
            act = .proud
        }
    }
}

/// The two pictures as one moment (owner, 2026-12-19: "great motion"; they picked "the light changes"
/// of three). Every value is a function of the time since the page opened: one card lifts in tired, a
/// band of light sweeps across it and leaves the calm picture, then the card splits in two, slowly and
/// smoothly, the calm one moving right as the tired one slides out from under it to the left. The
/// beats are in `PaywallTiming`; on 2026-12-21 the waits between them were cut (settled at about 2.8 s,
/// was 3.7) and the motion itself kept.
struct PaywallReveal<Card: View>: View {
    let start: Date
    var still = false
    @ViewBuilder let card: (String, Bool, Double) -> Card
    @State private var settled = false
    private let hold = UserDefaults.standard.double(forKey: "debug.paywallAt")     // debug: one instant

    var body: some View {
        GeometryReader { geo in
            let w = (geo.size.width - 12) / 2, h = geo.size.height
            let slot = (w + 12) / 2                    // from the middle to each card's place
            TimelineView(Beat(fps: settled ? 30 : 60, paused: still)) { line in
                let t = still ? 5 : hold > 0 ? hold : line.date.timeIntervalSince(start)
                ZStack { change(t, w: w, h: h, slot: slot) }
                .frame(width: geo.size.width, height: h)
            }
        }
        // Full speed for the reveal, then the calm thirty of every other screen.
        .task(id: start) {
            let left = start.timeIntervalSinceNow + PaywallTiming.settled
            guard left < 60 else { return }
            try? await Task.sleep(for: .seconds(max(0, left)))
            if !Task.isCancelled { settled = true }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Two pictures: tired at a messy desk, then calm at a tidy one")
        .accessibilityAddTraits(.isImage)
    }

    /// Four sparkles pop round the calm picture as it lands.
    private func sparkles(_ d: Double, w: Double, h: Double) -> some View {
        ZStack {
            ForEach(0..<4, id: \.self) { n in
                let q = clamp((d - 0.5 - Double(n) * 0.07) / 0.6)
                let at = [CGPoint(x: 0.92, y: 0.06), CGPoint(x: 0.06, y: 0.22), CGPoint(x: 0.96, y: 0.6), CGPoint(x: 0.12, y: 0.9)][n]
                Image(systemName: "sparkle")
                    .font(.system(size: n % 2 == 0 ? 22 : 15, weight: .bold))
                    .foregroundStyle(.white)
                    .shadow(color: Theme.action.opacity(0.5), radius: 4)
                    .scaleEffect(sin(q * .pi) * 1.2)
                    .rotationEffect(.degrees(q * 90))
                    .position(x: at.x * w, y: at.y * h)
            }
        }
        .allowsHitTesting(false)
    }

    /// The light changes (owner's pick of three, 2026-12-19). One card lifts in tired; a band of light sweeps across it and leaves the
    /// calm picture behind (the same desk, colour back, a smile); then the card splits in two, the calm
    /// one moving right while the tired one slides out from under it to the left.
    /// The pairs shown in turn: the desk, then the bedroom (owner, 2026-12-19: "when the others are
    /// finished show those, and keep" going).
    static var pairs: [(tired: String, calm: String)] {
        [("paywall_before", "paywall_after"), ("paywall_before2", "paywall_after2")]
    }
    /// After the first reveal has settled, both cards change to the next pair with the same band of
    /// light, the tired one first, then the calm one, and keep taking turns.
    static var firstSwap: Double { 6.5 }
    static var swapEvery: Double { 5.5 }

    @ViewBuilder private func change(_ t: Double, w: Double, h: Double, slot: Double) -> some View {
        let enter = spring(t - 0.1, 9, 6.5)
        let p = ease(clamp((t - PaywallTiming.sweep) / 0.85))                  // the first sweep, on one card
        let split = spring(t - PaywallTiming.split, 5.2, 4.4)          // a little slower, smooth (owner)
        let float = 3 * sin(t * 1.3) * clamp((t - PaywallTiming.split - 1.15) / 0.8)
        let zoomT = 1.12 - 0.12 * clamp(t / 2.4) + 0.015 * sin(t * 0.7)
        let pairs = Self.pairs, n = pairs.count
        let k = t < Self.firstSwap ? 0 : Int((t - Self.firstSwap) / Self.swapEvery) + 1
        let tk = Self.firstSwap + Double(max(0, k - 1)) * Self.swapEvery
        let was = pairs[max(0, k - 1) % n], now = pairs[k % n]
        let pl = k == 0 ? 0 : ease(clamp((t - tk) / 0.9))
        let pr = k == 0 ? p : ease(clamp((t - tk - 0.35) / 0.9))
        let bump = k == 0 ? 0.025 * wobble(t - PaywallTiming.sweep - 0.85, 14, 6) : 0.02 * wobble(t - tk - 1.25, 14, 6)
        swept(was.tired, true, now.tired, true, pl, zoomT, w: w, h: h)
            .overlay(Color(hex: 0x6E7590).opacity(0.12 * split).clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous)))
            .scaleEffect(mix(0.9, 1, split) + (k == 0 ? 0 : 0.015 * wobble(t - tk - 0.9, 14, 6)))
            .rotation3DEffect(.degrees(-4 * split + 1.2 * sin(t * 0.9) * split), axis: (x: 0.35, y: 1, z: 0), perspective: 0.6)
            .rotationEffect(.degrees(-1.5 * split))
            .offset(x: -slot * split, y: 3 * sin(t * 1.3 + 2.2) * clamp((t - PaywallTiming.split - 1.15) / 0.8))
            .opacity(split > 0 ? clamp(split * 2) : 0)
            .shadow(color: Color(hex: 0x2A3B6E).opacity(0.16 * split), radius: 18, y: 12)
            .zIndex(0)
        Group {
            if k == 0 { swept(pairs[0].tired, true, pairs[0].calm, false, pr, zoomT, w: w, h: h) }
            else { swept(was.calm, false, now.calm, false, pr, zoomT, w: w, h: h) }
        }
        .overlay { sparkles(k == 0 ? t - PaywallTiming.sweep - 0.35 : t - tk - 0.75, w: w, h: h) }
        .scaleEffect(mix(0.86, 1.06, enter) - 0.06 * split + bump)
        .rotation3DEffect(.degrees(16 * (1 - enter) + 6 * split * (1 - split) * 2), axis: (x: 0.35, y: 1, z: 0), perspective: 0.6)
        .rotationEffect(.degrees(2 * (1 - enter)))
        .offset(x: slot * split, y: 40 * (1 - enter) + float)
        .opacity(clamp((t - 0.1) / 0.3))
        .shadow(color: (p > 0.5 ? Theme.action : Color(hex: 0x2A3B6E)).opacity(0.2 * enter), radius: 20, y: 12)
        .zIndex(1)
    }

    /// One card, `from` under `to`, with `to` uncovered left to right behind a band of light.
    private func swept(_ from: String, _ fromDim: Bool, _ to: String, _ toDim: Bool, _ p: Double, _ zoom: Double, w: Double, h: Double) -> some View {
        ZStack(alignment: .leading) {
            card(from, fromDim, zoom)
                .frame(width: w, height: h)
            if p > 0 {
                card(to, toDim, zoom)
                    .frame(width: w, height: h)
                    .mask(alignment: .leading) { Rectangle().frame(width: max(0.1, (w + 60) * p)) }
                LinearGradient(colors: [.clear, .white.opacity(toDim ? 0.55 : 0.9), .clear], startPoint: .leading, endPoint: .trailing)
                    .frame(width: 70, height: h)
                    .offset(x: (w + 60) * p - 50)
                    .opacity(sin(p * .pi))
                    .blendMode(.plusLighter)
            }
        }
        .frame(width: w, height: h)
        .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private func ease(_ x: Double) -> Double { x * x * (3 - 2 * x) }
    private func clamp(_ x: Double) -> Double { min(1, max(0, x)) }
    private func mix(_ a: Double, _ b: Double, _ p: Double) -> Double { a + (b - a) * p }
    private func spring(_ t: Double, _ speed: Double, _ damping: Double) -> Double { t <= 0 ? 0 : 1 - exp(-damping * t) * cos(speed * t) }
    private func wobble(_ t: Double, _ speed: Double, _ damping: Double) -> Double { t <= 0 ? 0 : exp(-damping * t) * sin(speed * t) }
}

enum PaywallTiming {
    static let sweep = 0.7          // the light starts across the tired picture
    static let split = 1.7          // the card splits in two
    static let settled = 3.9        // everything but the slow float is over
    /// When the reveal taps: the card lands, the sweep starts, the sweep ends, the split.
    static let taps: [Double] = [0.15, sweep + 0.05, sweep + 0.85, split + 0.05]
}

// MARK: - Small Plus pieces for the shops

/// "Plus" on a tile, where the price in stars would be.
struct PlusTag: View {
    var body: some View {
        Text("Plus")
            .font(Theme.font(12, .black, scales: false))
            .foregroundStyle(.white)
            .padding(.horizontal, 9)
            .frame(height: 20)
            .background(Capsule().fill(Theme.action))
    }
}

struct PlusNote: View {
    var body: some View {
        Text("Comes with Mei Plus")
            .font(Theme.font(13, .heavy, scales: false))
            .foregroundStyle(Theme.muted)
            .lineLimit(1)
            .minimumScaleFactor(0.8)
    }
}

struct SeePlusButton: View {
    var action: () -> Void
    var body: some View {
        Button { Haptics.tap(); action() } label: {
            Text("See Plus")
                .font(Theme.font(15, .black, scales: false))
                .foregroundStyle(.white)
                .padding(.horizontal, 18)
                .frame(height: 40)
                .background(Capsule().fill(Theme.action))
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressScale())
        .accessibilityLabel("See Mei Plus")
    }
}
