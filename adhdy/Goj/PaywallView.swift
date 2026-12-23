import SwiftUI

/// The Mei Plus paywall (test page 2026-12-19, real since 2026-12-21). Four calm pages since
/// 2026-12-22, one thing on each (the owner found the small print under the button ugly and sent
/// another app's paywall; the idea of the steps only): the pictures, free and Plus side by side, Mei's promise to remind you before
/// the free days end (only with a trial), then the plans with one line under them.
/// Apple's rules it follows (guideline 3.1.2 and the subscriptions page): where you pay, the name,
/// length, price and what you get are on the page, the billed amount is the biggest price, Restore, the
/// terms and the privacy policy work, nothing hides the X, there is no trial switch, no countdown and
/// no made-up discount.
struct PaywallView: View {
    private enum Page { case pictures, compare, reminder, plans }

    /// Set where the page is not a cover (the end of the welcome): what closing it does.
    var onClose: (() -> Void)?
    private func close() { if let onClose { onClose() } else { dismiss() } }

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @EnvironmentObject private var store: HabitStore
    @ObservedObject private var plus = MeiPlus.shared
    @State private var page = Page.pictures
    @State private var pick = MeiPlus.yearlyID
    @State private var start = Date.distantFuture
    @State private var busy = false
    @State private var note: String?
    @State private var done = false
    /// False when the phone has Mei's notifications off: then no reminder is promised.
    @State private var canRemind = true

    private var plan: PlusPlan? { plus.plans.first { $0.id == pick } }
    /// The plan the free days on the way are about: the picked one, or the other if only that has a trial.
    private var trialPlan: PlusPlan? { plan?.trial != nil ? plan : plus.plans.first { $0.trial != nil } }
    private var trial: String? { trialPlan?.trial }

    var body: some View {
        ZStack {
            pages
                .accessibilityHidden(done)
            if done {
                PlusThanks { close() }
                    .transition(.opacity)
            }
        }
        .interactiveDismissDisabled(busy)
        .task {
            PlusOffer.noteSeen()
            canRemind = await TrialReminder.possible()
            await plus.load()
        }
        .task { await play() }
        #if DEBUG
        .onAppear {
            guard FilmCue.name == "paywall" else { return }
            FilmCue.wait {
                switch page {
                case .pictures: show(.compare)
                case .compare: next()
                case .reminder: show(.plans)
                case .plans: choose(plus.plans.first { $0.id != pick }?.id ?? pick)
                }
            }
        }
        #endif
    }

    /// Starts the pictures once the page has slid in, with a tap of vibration on each beat. Closing
    /// the page or going on stops it.
    private func play() async {
        let wait = 0.2 + UserDefaults.standard.double(forKey: "debug.paywallDelay")   // debug: wait out the opening logo in recordings
        start = Date().addingTimeInterval(wait)
        guard !reduceMotion else { return }
        for at in PaywallTiming.taps {
            let left = start.addingTimeInterval(at).timeIntervalSinceNow
            if left > 0 { try? await Task.sleep(for: .seconds(left)) }
            guard !Task.isCancelled, !done, page == .pictures else { return }
            Haptics.typeTick()
        }
    }

    // MARK: The pages

    /// How roomy the rows are: they grow with the phone, so the page is neither crowded nor empty.
    private static let row: CGFloat = Phone.small ? 56 : min(UIScreen.main.bounds.height - 78, tallest) < 780 ? 69 : 76

    /// `-debug.width 375 -debug.height 734` shows the page as big as on a smaller iPhone (the height without the clock and the home bar).
    private static var tallest: CGFloat {
        #if DEBUG
        let h = UserDefaults.standard.double(forKey: "debug.height")
        if h > 0 { return h }
        #endif
        return .infinity
    }
    private static var widest: CGFloat {
        #if DEBUG
        let w = UserDefaults.standard.double(forKey: "debug.width")
        if w > 0 { return w }
        #endif
        return 520
    }

    /// How much bigger the words are than at the normal text size: 1 there, up to 1.3 at the largest.
    /// The page is one fixed picture, so each piece grows as far as its place holds.
    @Environment(\.dynamicTypeSize) private var typeSize
    private var grow: CGFloat { PaywallText.grow(typeSize) }
    private func big(_ size: CGFloat, _ weight: Font.Weight, most: CGFloat = 1.3) -> Font {
        Theme.font(size * min(grow, most), weight, scales: false)
    }

    private var pages: some View {
        VStack(spacing: 0) {
            topBar
            ZStack {
                switch page {
                case .pictures: picturesPage.transition(turn)
                case .compare: comparePage.transition(turn)
                case .reminder: reminderPage.transition(turn)
                case .plans: plansPage.transition(turn)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(maxWidth: Self.widest, maxHeight: Self.tallest)
        .frame(maxWidth: .infinity)
        .background(MeSky())
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    private var turn: AnyTransition {
        reduceMotion ? .opacity
            : .asymmetric(insertion: .offset(x: 60).combined(with: .opacity)
                            .animation(.spring(response: 0.42, dampingFraction: 0.86).delay(0.13)),
                          removal: .offset(x: -40).combined(with: .opacity).animation(.easeIn(duration: 0.14)))
    }

    private func show(_ to: Page) {
        withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(response: 0.45, dampingFraction: 0.86)) { page = to }
    }

    private func next() { show(trial == nil ? .plans : .reminder) }

    private var topBar: some View {
        HStack {
            Button { Haptics.tap(); close() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .heavy))
                    .foregroundStyle(Theme.ink)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(.white.opacity(0.7)))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Close")
            Spacer()
            Button(action: restore) {
                Text("Restore")
                    .font(big(15, .heavy, most: 1.2))
                    .foregroundStyle(Theme.ink)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Restore a purchase")
        }
        .overlay {
            Text("Mei Plus")
                .font(big(16, .black, most: 1.2))
                .foregroundStyle(Theme.action)
                .padding(.horizontal, 17)
                .frame(height: 35)
                .background(Capsule().fill(.white))
                .accessibilityHidden(true)       // read with the title
        }
        .disabled(busy)
        .padding(.leading, 14)
        .padding(.trailing, 24)
    }

    /// `blue`: the part of the title in the app's blue.
    private func title(_ text: String, blue: String = "", read: String? = nil) -> some View {
        (Text(text) + Text(blue).foregroundColor(Theme.action))
            .font(big(Phone.small ? 26 : 31, .black, most: 1.15))
            .foregroundStyle(Theme.ink)
            .multilineTextAlignment(.center)
            .lineSpacing(-2)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 20)
            // Every page has a title of two lines at this same height (owner, 2026-12-23), so nothing jumps between pages.
            .padding(.top, Phone.small ? 6 : Self.row > 70 ? 52 : 26)
            .accessibilityAddTraits(.isHeader)
            .accessibilityLabel(read ?? (text + blue).replacingOccurrences(of: "\n", with: " "))
    }

    private func line(_ text: String) -> some View {
        Text(text)
            .font(big(16, .bold))
            .foregroundStyle(Theme.muted)
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .padding(.horizontal, 24)
    }

    private func bigButton(_ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack {
                Text(label).opacity(busy ? 0 : 1).transaction { $0.animation = nil }
                if busy { ProgressView().tint(.white) }
            }
            .font(big(18, .black))
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity)
            .frame(height: Phone.small ? 52 : 58)
            .background(Capsule().fill(Theme.action))
            .shadow(color: Theme.periShadow, radius: 12, y: 6)
        }
        .buttonStyle(PressScale())
        .disabled(busy)
        .accessibilityLabel(busy ? "One moment" : label)
        .padding(.horizontal, 20)
    }

    // MARK: 1. The pictures

    private var picturesPage: some View {
        VStack(spacing: 0) {
            title("Less chaos.\n", blue: "More you.", read: "Mei Plus. Less chaos. More you.")
            PaywallReveal(start: start, still: reduceMotion) { name, dim, zoom in picture(name, dim: dim, zoom: zoom) }
                .padding(.horizontal, 24)
                .padding(.top, Phone.small ? 14 : 24)
                .frame(maxHeight: Phone.small ? 370 : Self.row < 70 ? 450 : 530)
                .layoutPriority(-1)              // the pictures give way first on a short phone
            Spacer(minLength: 20)
            bigButton("See what's inside") {
                Haptics.typeTick()
                show(.compare)
            }
            .padding(.bottom, Phone.small ? 16 : 24)
        }
    }

    // MARK: 2. Free and Plus

    /// Five rows and no icons (owner, 2026-12-22, after Finch's page). The split is one rule: looking
    /// after yourself is free, more of Mei is Plus. Only what is really in the app.
    /// "New every month" is only said while another monthly set is on its way (`OutfitSet.next`).
    private static let rows: [(name: String, free: Bool)] = [
        // Our own words in our own order: Finch's page has "No ads" first, "Double rewards", "Daily shop deals".
        // The first row is about goals: 5 against no limit (owner, 2026-12-22), so it has no tick of its own.
        ("Goals", true), (OutfitSet.next() == nil ? "Extra outfits\nand rooms" : "Outfits and rooms,\nnew every month", false), ("Twice the stars", false),
        ("One piece at half\nprice every day", false), ("45 and 60 minute\nfocus with Mei", false),
    ]

    private var comparePage: some View {
        let wide = grow > 1.1, side: CGFloat = wide ? 76 : 92, free: CGFloat = wide ? 50 : 58
        // On the smallest phone the head row gives its height to the words.
        let tall = Self.row, words = tall + (wide && Phone.small ? 3 : 0), head = tall - (wide && Phone.small ? 12 : 0)
        return VStack(spacing: 0) {
            title("More Mei\n", blue: "with Plus")
                .padding(.bottom, Phone.small ? 8 : 12)
            Spacer(minLength: 0)
            VStack(spacing: 0) {
                HStack(spacing: 0) {
                    Spacer()
                    Text("Free")
                        .font(big(16, .bold, most: 1.25))
                        .foregroundStyle(Theme.muted)
                        .fixedSize()
                        .frame(width: free)
                    Text("Plus")
                        .font(big(15, .black, most: 1.25))
                        .foregroundStyle(Theme.action)
                        .padding(.horizontal, wide ? 10 : 14)
                        .frame(height: 28)
                        .background(Capsule().fill(.white))
                        .frame(width: side)
                }
                .frame(height: head)
                .accessibilityHidden(true)
                ForEach(Array(Self.rows.enumerated()), id: \.offset) { n, row in
                    HStack(spacing: 0) {
                        Text(row.name)
                            .font(big(Phone.small ? 16 : 17, .heavy, most: Phone.small ? 1.25 : 1.3))
                            .foregroundStyle(Theme.ink)
                            .lineSpacing(-2)
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer(minLength: 4)
                        if n == 0 {
                            Text("\(MeiPlus.freeGoals)")
                                .font(big(20, .black))
                                .foregroundStyle(Theme.action)
                                .frame(width: free)
                        } else {
                            mark(row.free, Theme.action).frame(width: free)
                        }
                        PlusTick(turn: n, symbol: n == 0 ? "infinity" : "checkmark").frame(width: side)
                    }
                    .frame(height: words)
                    .overlay(alignment: .top) { Rectangle().fill(Theme.ink.opacity(0.07)).frame(height: 1) }
                    .arrives(n)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(n == 0 ? "Goals: \(MeiPlus.freeGoals) for free, no limit in Plus" : "\(row.name.replacingOccurrences(of: "\n", with: " ")): \(row.free ? "free, and in Plus" : "only in Plus")")
                }
            }
            .background(alignment: .trailing) {
                RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Theme.periSoft)
                    .overlay { PlusGlints() }
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .frame(width: side)
            }
            .padding(.horizontal, wide ? 18 : 26)
            Spacer(minLength: 14)
            bigButton(trial == nil ? "See the plans" : "Continue") {
                Haptics.typeTick()
                next()
            }
            .background { if trial != nil && !reduceMotion { TrialTimelineWarmUp() } }      // unseen behind the button
            .padding(.bottom, Phone.small ? 16 : 24)
        }
    }

    @ViewBuilder private func mark(_ on: Bool, _ colour: Color) -> some View {
        if on {
            Image(systemName: "checkmark").font(.system(size: 19, weight: .heavy)).foregroundStyle(colour)
        } else {
            Capsule().fill(Theme.ink.opacity(0.2)).frame(width: 10, height: 2.5)
        }
    }

    // MARK: 3. Mei's promise

    private var reminderPage: some View {
        let days = trialPlan?.trialDays ?? 7
        let end = Calendar.current.date(byAdding: .day, value: days, to: Date()) ?? Date()
        let day = canRemind ? TrialReminder.date(end: end) : nil
        let last = TrialReminder.cancelBy(end: end)
        let short = Date.FormatStyle.dateTime.weekday(.abbreviated).month().day()
        return VStack(spacing: 0) {
            title(day == nil ? (days == 7 ? "Your first week\n" : "Your first \(days) days\n") : "I'll remind you\n",
                  blue: day == nil ? (days == 7 ? "is on me" : "are on me") : "before you pay")
                .padding(.bottom, Phone.small ? 8 : 16)
            Spacer(minLength: 0)
            TrialTimeline(stops: [.init(day: "Today", note: "Free days start"),
                                  .init(day: (day ?? last).formatted(short), note: day == nil ? "Last day to choose" : "I remind you"),
                                  .init(day: end.formatted(short), note: trialPlan.map { "\($0.price) a \($0.yearly ? "year" : "month")" } ?? "Free days end")],
                          message: day == nil ? "Keep Plus or not? It's up to you."
                                              : "I hope you like Plus!",
                          bell: day != nil, grow: min(grow, 1.25))
                .frame(maxWidth: .infinity)
                .frame(height: Phone.small ? 316 : Self.row > 70 ? 430 : 386)
                .padding(.horizontal, 6)
            Spacer(minLength: 12)
            bigButton(day == nil ? "See the plans" : "Remind me") {
                Haptics.typeTick()
                guard day != nil else { show(.plans); return }
                // The system asks here, once, and whatever the answer the page goes on.
                GojReminders.askPermission { ok in
                    canRemind = ok
                    if page == .reminder { show(.plans) }
                }
                // The system's question makes the app inactive. If none came up, never wait for its answer.
                DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                    if page == .reminder, UIApplication.shared.applicationState == .active { show(.plans) }
                }
            }
            .padding(.bottom, Phone.small ? 16 : 24)
        }
    }

    // MARK: 4. The plans

    private var plansPage: some View {
        VStack(spacing: 0) {
            title("Pick the plan\n", blue: "that fits you")
                .padding(.bottom, Phone.small ? 18 : 32)
            if plus.plans.isEmpty {
                noPrices
                    .frame(height: 200)
            } else {
                VStack(spacing: 14) {
                    ForEach(plus.plans.sorted { $0.yearly && !$1.yearly }) { planCard($0) }
                }
                .padding(.horizontal, 20)
            }
            // One quiet line: how to stop, and the two links (3.1.2). What Plus holds is on the page before.
            HStack(spacing: 14) {
                Text("Cancel any time").font(big(14, .bold)).foregroundStyle(Theme.muted)
                Link("Terms", destination: MeiLinks.terms).frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
                Link("Privacy", destination: MeiLinks.privacy).frame(minWidth: 44, minHeight: 44).contentShape(Rectangle())
            }
            .font(big(14, .heavy))
            .foregroundStyle(Theme.ink)
            .padding(.top, 4)
            Spacer(minLength: 8)
            if let days = plan?.trialDays, plan?.trial != nil { nothingToday(days) }
            Spacer(minLength: 8)

            // The whole deal in one line, right over the button (3.1.2).
            Text(note ?? (grow > 1.1 ? plan?.terms.replacingOccurrences(of: ", until", with: ",\nuntil") : plan?.terms) ?? " ")
                .font(big(14, .heavy))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
                .lineLimit(note == nil && grow == 1 ? 1 : 2)
                .minimumScaleFactor(0.75)
                .transaction { $0.animation = nil }
                .frame(minHeight: 20)
                .padding(.horizontal, 20)
                .padding(.bottom, 12)

            bigButton(plan?.button ?? "Get Mei Plus", action: buy)
                .opacity(plan == nil ? 0.5 : 1)
                .disabled(plan == nil)
            // The same place as the button on every page before (owner, 2026-12-22): nothing under it.
            .padding(.bottom, Phone.small ? 16 : 24)
        }
    }

    /// The one thing between the plans and the button. We have no awards or reviews to show, so it is
    /// a true promise, shown only with free days. Smaller than the prices (3.1.2).
    private func nothingToday(_ days: Int) -> some View {
        HStack(spacing: 16) {
            SoftPaw().fill(Theme.periSoft).frame(width: 30, height: 30).rotationEffect(.degrees(-18))
            VStack(spacing: 1) {
                Text("Nothing to pay today")
                    .font(big(18, .black))
                    .foregroundStyle(Theme.ink)
                Text("Your \(days) free days come first")
                    .font(big(14, .bold))
                    .foregroundStyle(Theme.muted)
                    .contentTransition(.identity)
            }
            SoftPaw().fill(Theme.periSoft).frame(width: 30, height: 30).rotationEffect(.degrees(18))
        }
        .fixedSize()
        .transaction { $0.animation = nil }
        .accessibilityElement(children: .combine)
    }

    /// No prices, nothing to buy: say so and offer to try again, never a made-up price.
    private var noPrices: some View {
        VStack(spacing: 6) {
            if plus.loading {
                ProgressView().tint(Theme.ink)
            } else {
                line("The App Store isn't answering right now.")
                Button {
                    Haptics.tap()
                    Task { await plus.load() }
                } label: {
                    Text("Try again")
                        .font(big(16, .black))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 20)
                        .frame(minHeight: 44)
                        .background(Capsule().fill(Theme.action))
                        .contentShape(Rectangle())
                }
            }
        }
        .frame(maxWidth: .infinity)
    }

    private func choose(_ id: String) {
        Haptics.tap()
        note = nil
        guard id != pick else { return }
        withAnimation(reduceMotion ? nil : .spring(response: 0.3, dampingFraction: 0.75)) { pick = id }
    }

    /// A wide card: how long on the left, what is billed big on the right. The picked one is white.
    private func planCard(_ p: PlusPlan) -> some View {
        let on = pick == p.id
        let small = p.trial.map { "\($0) free first" } ?? (p.yearly ? "Billed once a year" : "Billed every month")
        return Button { choose(p.id) } label: {
            HStack(spacing: 10) {
                Image(systemName: on ? "checkmark.circle.fill" : "circle")
                    .font(.system(size: 23, weight: .semibold))
                    .foregroundStyle(on ? Theme.action : Theme.ink.opacity(0.35))
                VStack(alignment: .leading, spacing: 2) {
                    // With bigger words "Save N%" goes under them, so the price keeps its size.
                    let row = grow > 1.1 ? AnyLayout(VStackLayout(alignment: .leading, spacing: 3)) : AnyLayout(HStackLayout(spacing: 8))
                    row {
                        Text(p.yearly ? "12 months" : "1 month")
                            .font(big(18, .black))
                            .foregroundStyle(Theme.ink)
                        if let save = p.save {
                            Text("Save \(save)%")
                                .font(big(11, .black, most: 1.25))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 8)
                                .frame(height: 19 * min(grow, 1.25))
                                .background(Capsule().fill(Theme.action))
                        }
                    }
                    Text(small)
                        .font(big(14, .heavy, most: 1.2))
                        .foregroundStyle(on ? Theme.action : Theme.muted)
                }
                .lineLimit(1)
                .fixedSize()
                Spacer(minLength: 4)
                VStack(alignment: .trailing, spacing: 1) {
                    // 3.1.2: the amount that is billed is the biggest price on the page.
                    Text(p.price)
                        .font(big(Phone.small ? 21 : 23, .black))
                        .foregroundStyle(Theme.ink)
                    Text(p.yearly ? "a year" : "a month")
                        .font(big(13, .bold))
                        .foregroundStyle(Theme.muted)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            }
            .padding(.horizontal, 16)
            .frame(height: Phone.small ? (grow > 1.1 && p.save != nil ? 98 : 78) : Self.row > 70 ? 104 : grow > 1.1 && p.save != nil ? 106 : 98)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(on ? Color.white : .white.opacity(0.55))
                .shadow(color: on ? Theme.periShadow : .clear, radius: 12, y: 6))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(on ? Theme.action : .clear, lineWidth: 2.5))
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
            case .failed:
                note = "No Mei Plus found on this Apple account."
                show(.plans)                      // where the note is read
            }
        }
    }

    private func finish() {
        Haptics.success()
        withAnimation(.easeInOut(duration: reduceMotion ? 0.2 : 0.35)) { done = true }
    }
}

/// After buying or restoring: Mei in the first Plus set, a dance, and one button.
/// The paywall's words at the phone's text size. Nothing changes at the normal size or below.
enum PaywallText {
    static func grow(_ size: DynamicTypeSize) -> CGFloat {
        switch size {
        case .xSmall, .small, .medium, .large: return 1
        case .xLarge: return 1.08
        case .xxLarge: return 1.16
        case .xxxLarge: return 1.23
        default: return 1.3
        }
    }
}

private struct PlusThanks: View {
    @Environment(\.dynamicTypeSize) private var typeSize
    private func big(_ size: CGFloat, _ weight: Font.Weight) -> Font { Theme.font(size * min(PaywallText.grow(typeSize), 1.2), weight, scales: false) }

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
                    .font(big(34, .black))
                    .foregroundStyle(.white)
                    .padding(.top, 26)
                    .accessibilityAddTraits(.isHeader)
                Text("Mei Plus is yours.\nThe new outfits are in the closet.")
                    .font(big(17, .heavy))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .padding(.top, 6)
                Spacer()
                Button {
                    Haptics.typeTick()
                    close()
                } label: {
                    Text("Let's go")
                        .font(big(18, .black))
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
    static var firstSwap: Double { 5.0 }
    static var swapEvery: Double { 4.5 }

    @ViewBuilder private func change(_ t: Double, w: Double, h: Double, slot: Double) -> some View {
        let enter = spring(t - 0.1, 9, 6.5)
        let p = ease(clamp((t - PaywallTiming.sweep) / 0.7))                  // the first sweep, on one card
        let split = spring(t - PaywallTiming.split, 6.0, 5.1)          // a little slower, smooth (owner)
        let float = 3 * sin(t * 1.3) * clamp((t - PaywallTiming.split - 1.15) / 0.8)
        let zoomT = 1.12 - 0.12 * clamp(t / 2.4) + 0.015 * sin(t * 0.7)
        let pairs = Self.pairs, n = pairs.count
        let k = t < Self.firstSwap ? 0 : Int((t - Self.firstSwap) / Self.swapEvery) + 1
        let tk = Self.firstSwap + Double(max(0, k - 1)) * Self.swapEvery
        let was = pairs[max(0, k - 1) % n], now = pairs[k % n]
        let pl = k == 0 ? 0 : ease(clamp((t - tk) / 0.9))
        let pr = k == 0 ? p : ease(clamp((t - tk - 0.35) / 0.9))
        let bump = k == 0 ? 0.025 * wobble(t - PaywallTiming.sweep - 0.7, 14, 6) : 0.02 * wobble(t - tk - 1.25, 14, 6)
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
    static let sweep = 0.45         // the light starts across the tired picture
    static let split = 1.25         // the card splits in two
    static let settled = 3.1        // everything but the slow float is over
    /// When the reveal taps: the card lands, the sweep starts, the sweep ends, the split.
    static let taps: [Double] = [0.15, sweep + 0.05, sweep + 0.7, split + 0.05]
}

// MARK: - Small Plus pieces for the shops

/// "Plus" on a tile, where the price in stars would be.
/// A tick in the Plus column: it pops in after its row has landed.
private struct PlusTick: View {
    var turn: Int
    var symbol = "checkmark"
    @State private var here = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: 19, weight: .heavy))
            .foregroundStyle(.white)
            .scaleEffect(here || reduceMotion ? 1 : 0.2)
            .opacity(here || reduceMotion ? 1 : 0)
            .onAppear {
                withAnimation(.spring(response: 0.34, dampingFraction: 0.5).delay(0.5 + Double(turn) * 0.09)) { here = true }
            }
    }
}

/// Paws and light in the Plus column: small white paws glow and fade in turn, and a band of light
/// passes every few seconds.
private struct PlusGlints: View {
    @State private var beat = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private static let paws: [(x: Double, y: Double, size: Double, turn: Double)] = [
        (0.17, 0.25, 9, -14), (0.85, 0.42, 9, 18), (0.16, 0.66, 9, 10), (0.84, 0.86, 9, -12),
    ]
    var body: some View {
        GeometryReader { g in
            TimelineView(Beat(fps: 15, paused: reduceMotion)) { line in
                let t = line.date.timeIntervalSinceReferenceDate
                ForEach(0..<Self.paws.count, id: \.self) { i in
                    let p = Self.paws[i]
                    SoftPaw()
                        .fill(.white)
                        .frame(width: p.size, height: p.size)
                        .rotationEffect(.degrees(p.turn))
                        .opacity(reduceMotion ? 0.25 : 0.12 + 0.28 * pow(max(0, sin(t * 1.1 + Double(i) * 1.05)), 2))
                        .position(x: g.size.width * p.x, y: g.size.height * p.y)
                }
            }
        }
        .overlay { CardShine(beat: beat) }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(beat == 0 ? 1.5 : 4))
                if !Task.isCancelled { beat += 1 }
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

struct PlusTag: View {
    var onBlue = false          // white on Home's blue rows, or it can't be seen
    var body: some View {
        Text("Plus")
            .font(Theme.font(12, .black, scales: false))
            .foregroundStyle(onBlue ? Theme.action : .white)
            .padding(.horizontal, 9)
            .frame(height: 20)
            .background(Capsule().fill(onBlue ? .white : Theme.action))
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
