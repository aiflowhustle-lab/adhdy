import SwiftUI

/// The Mei Plus paywall (test page 2026-12-19, real since 2026-12-21). Three calm pages
/// (four until 2026-12-23, when the owner asked for the last two in one): the pictures, free and Plus
/// side by side, then the free days as a small line of stops over the two plans.
/// Apple's rules it follows (guideline 3.1.2 and the subscriptions page): where you pay, the name,
/// length, price and what you get are on the page, the billed amount is the biggest price, Restore, the
/// terms and the privacy policy work, nothing hides the X, there is no trial switch, no countdown and
/// no made-up discount.
struct PaywallView: View {
    private enum Page { case pictures, compare, plans }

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
    /// When the system was asked whether Mei may send that reminder.
    @State private var asked: Date?

    private var plan: PlusPlan? { plus.plans.first { $0.id == pick } }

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
        .onDisappear { asked = nil }           // an answer after the page is gone buys nothing
        .task {
            PlusOffer.noteSeen()
            canRemind = await TrialReminder.possible()
            await plus.load()
        }
        .task { await play() }
        #if DEBUG
        .onAppear {
            // `-debug.paywallPage 3 -debug.paywallPick monthly` opens a page at once.
            let d = UserDefaults.standard
            if d.string(forKey: "debug.paywallPick") == "monthly" { pick = MeiPlus.monthlyID }
            switch d.integer(forKey: "debug.paywallPage") { case 2: page = .compare; case 3: page = .plans; default: break }
            guard FilmCue.name == "paywall" else { return }
            FilmCue.wait {
                switch page {
                case .pictures: show(.compare)
                case .compare: show(.plans)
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

    /// The room under the big button, the same on every page.
    private static let foot: CGFloat = 44

    /// How roomy the rows are: they grow with the phone, so the page is neither crowded nor empty.
    private static let row: CGFloat = Phone.small ? 54 : min(UIScreen.main.bounds.height - 78, tallest) < 780 ? 65 : 72
    /// The one edge everything on the page starts and ends on: titles, table, cards, pictures, button.
    private static let edge: CGFloat = 24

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
                case .plans: plansPage.transition(turn)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .frame(maxWidth: Self.widest, maxHeight: Self.tallest)
        .frame(maxWidth: .infinity)
        .background(PlusSky())
        .statusBarHidden()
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

    /// Only the X (owner, 2026-12-24, beside Finch's pages: "why does it look so premium"). Restore is on
    /// the last page, beside Terms.
    private var topBar: some View {
        HStack {
            Button { Haptics.tap(); close() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 15, weight: .heavy))
                    .foregroundStyle(Theme.action)
                    .frame(width: 36, height: 36)
                    .background(Circle().fill(.white.opacity(0.75)))
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Close")
            Spacer()
        }
        .disabled(busy)
        .padding(.horizontal, Self.edge - 4)          // the circle stands on the edge
        .padding(.top, Phone.small ? 8 : 0)
    }

    /// The only loud words on a page: one line, at the same height on all three.
    private func title(_ text: String, read: String? = nil) -> some View {
        Text(text)
            .font(big(Phone.small ? 27 : 30, .black, most: 1.12))
            .foregroundStyle(Theme.ink)
            .lineLimit(1)
            .minimumScaleFactor(0.7)
            .fixedSize(horizontal: false, vertical: true)      // a full page made this one smaller than the others
            .padding(.horizontal, Self.edge)
            .padding(.top, Phone.small ? 8 : Self.row > 70 ? 44 : 26)
            .accessibilityAddTraits(.isHeader)
            .accessibilityLabel(read ?? text)
    }

    private func line(_ text: String) -> some View {
        Text(text)
            .font(big(16, .bold))
            .foregroundStyle(Theme.ink)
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
            .background(Capsule().fill(Theme.action).shadow(color: Theme.action.opacity(0.28), radius: 12, y: 7))
        }
        .buttonStyle(PressScale())
        .disabled(busy)
        .accessibilityLabel(busy ? "One moment" : label)
        .padding(.horizontal, Self.edge)
    }

    // MARK: 1. The pictures

    private var picturesPage: some View {
        VStack(spacing: 0) {
            title("Less chaos. More you.", read: "Mei Plus. Less chaos. More you.")
            PaywallReveal(start: start, still: reduceMotion) { name, dim, zoom in picture(name, dim: dim, zoom: zoom) }
                .padding(.horizontal, Self.edge)
                .padding(.top, Phone.small ? 18 : 34)
                .frame(maxHeight: Phone.small ? 390 : Self.row < 70 ? 490 : 570)
                .layoutPriority(-1)              // the pictures give way first on a short phone
            Spacer(minLength: 20)
            bigButton("See what's inside") {
                Haptics.typeTick()
                show(.compare)
            }
            .padding(.bottom, Self.foot)
        }
    }

    // MARK: 2. Free and Plus

    /// Five rows and no icons (owner, 2026-12-22, after Finch's page). The split is one rule: looking
    /// after yourself is free, more of Mei is Plus. Only what is really in the app.
    /// "New every month" is only said while another monthly set is on its way (`OutfitSet.next`).
    /// A few words each, on one line (owner, 2026-12-24); `read` is the whole promise, for VoiceOver.
    private static let rows: [(name: String, read: String)] = [
        // Our own words in our own order: Finch's page has "No ads" first, "Double rewards", "Daily shop deals".
        // The first row is about goals: 5 against no limit (owner, 2026-12-22), so it has no tick of its own.
        ("Goals", "Goals: \(MeiPlus.freeGoals) for free, no limit in Plus"),
        OutfitSet.next() == nil ? ("Extra outfits", "Extra outfits and rooms: only in Plus")
                                : ("Monthly outfits", "Outfits and rooms, new every month: only in Plus"),
        ("Twice the stars", "Twice the stars: only in Plus"),
        ("Half-price shop piece", "One piece at half price every day: only in Plus"),
        ("45 and 60 min focus", "45 and 60 minute focus with Mei: only in Plus"),
    ]

    static let gets = "More goals, outfits and rooms, double stars, longer focus"

    private var comparePage: some View {
        let wide = grow > 1.1, side: CGFloat = wide ? 76 : 92, free: CGFloat = wide ? 50 : 58
        let tall = Self.row + (Phone.small ? 4 : Self.row > 70 ? 8 : 5)
        return VStack(spacing: 0) {
            title("More Mei with Plus")
            Spacer(minLength: 14).frame(maxHeight: Phone.small ? 26 : 44)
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
                .frame(height: tall - 6)
                .accessibilityHidden(true)
                ForEach(Array(Self.rows.enumerated()), id: \.offset) { n, row in
                    HStack(spacing: 0) {
                        Text(row.name)
                            .font(big(Phone.small ? 17 : 19, .bold, most: 1.2))
                            .foregroundStyle(Theme.ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Spacer(minLength: 4)
                        if n == 0 {
                            Text("\(MeiPlus.freeGoals)")
                                .font(big(20, .heavy))
                                .foregroundStyle(Theme.ink)
                                .frame(width: free)
                        } else {
                            Color.clear.frame(width: free, height: 1)      // empty says it, no dash
                        }
                        PlusTick(turn: n, symbol: n == 0 ? "infinity" : "checkmark").frame(width: side)
                    }
                    .frame(height: tall)
                    .overlay(alignment: .top) { Rectangle().fill(Theme.action.opacity(0.13)).frame(height: 1) }
                    .arrives(n)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(row.read)
                }
            }
            .background(alignment: .trailing) {
                RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Theme.periSoft)
                    .overlay { PlusGlints() }
                    .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))
                    .frame(width: side)
            }
            .padding(.horizontal, Self.edge)
            Spacer(minLength: 14)
            bigButton("See the plans") {
                Haptics.typeTick()
                show(.plans)
            }
            .background { if !reduceMotion { TrialTimelineWarmUp() } }      // unseen behind the button
            .padding(.bottom, Self.foot)
        }
    }

    // MARK: 3. The free days and the plans

    /// Room for the free days: the same whatever is picked, so nothing below it moves.
    /// With big words on the smallest phones it gives way to the price line, which must be whole.
    private var story: CGFloat { TrialTimeline.size.height * (Self.row > 70 ? 1.08 : grow > 1.1 ? 0.84 : 1) }

    private var plansPage: some View {
        VStack(spacing: 0) {
            title("Pick your Mei Plus")
            Spacer(minLength: 6)
            Group {
                if let plan, plan.trial != nil { freeDays(plan) } else { noFreeDays }
            }
            .frame(maxWidth: .infinity)
            .frame(height: story)
            .padding(.horizontal, 6)
            Spacer(minLength: 6).frame(maxHeight: 26)
            if plus.plans.isEmpty {
                noPrices
                    .frame(height: 2 * Self.card + 10)
            } else {
                VStack(spacing: 10) {
                    ForEach(plus.plans.sorted { $0.yearly && !$1.yearly }) { planCard($0) }
                }
                .padding(.horizontal, Self.edge)
            }
            // What the money buys, on the page where it is asked for (3.1.2).
            Text(Self.gets)
                .font(big(13, .heavy, most: 1.15))
                .foregroundStyle(Theme.muted)
                .multilineTextAlignment(.center)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .padding(.horizontal, Self.edge)
                .padding(.top, grow > 1.1 ? 8 : 12)
            Spacer(minLength: 8)

            // The whole deal in one line, right over the button (3.1.2).
            Text(note ?? (grow > 1.1 ? plan?.terms.replacingOccurrences(of: ", until", with: ",\nuntil") : plan?.terms) ?? " ")
                .font(big(14, .heavy))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
                .lineLimit(note == nil && grow == 1 ? 1 : 2)
                .minimumScaleFactor(0.75)
                .fixedSize(horizontal: false, vertical: true)       // whole, whatever else is on the page
                .layoutPriority(1)
                .transaction { $0.animation = nil }
                .frame(minHeight: 20)
                .padding(.horizontal, 20)
                .padding(.bottom, 12)

            bigButton(plan?.button ?? "Get Mei Plus", action: tryIt)
                .opacity(plan == nil ? 0.5 : 1)
                .disabled(plan == nil)
            // Under the button, small, as most apps have it (owner, 2026-12-23): how to stop, and the two
            // links (3.1.2). It fills the room every page keeps there, so the button is at the same place on all.
            HStack(spacing: grow > 1.1 ? 6 : 12) {
                Text("Cancel any time")
                Button(action: restore) { Text("Restore").frame(minWidth: 44, minHeight: Self.foot).contentShape(Rectangle()) }
                    .disabled(busy)
                    .accessibilityLabel("Restore a purchase")
                Link("Terms", destination: MeiLinks.terms).frame(minWidth: 44, minHeight: Self.foot).contentShape(Rectangle())
                Link("Privacy", destination: MeiLinks.privacy).frame(minWidth: 44, minHeight: Self.foot).contentShape(Rectangle())
            }
            .font(big(13, .heavy, most: 1.15))
            .buttonStyle(.plain)
            .foregroundStyle(Theme.muted)
            .lineLimit(1)
            .frame(height: Self.foot)
        }
    }

    /// When Mei's message comes, or nil when the phone would not show it: then none is promised.
    private func reminderDay(_ p: PlusPlan) -> Date? {
        canRemind && p.trial != nil ? TrialReminder.date(end: freeEnd(p)) : nil
    }
    private func freeEnd(_ p: PlusPlan) -> Date { Calendar.current.date(byAdding: .day, value: p.trialDays, to: Date()) ?? Date() }

    /// The picked plan's own free days. The price is on its card and in the line over the button, so not here.
    private func freeDays(_ p: PlusPlan) -> some View {
        let end = freeEnd(p), day = reminderDay(p)
        let short = Date.FormatStyle.dateTime.weekday(.abbreviated).month().day()
        return TrialTimeline(stops: [.init(day: "Today", note: "Free days start"),
                                     .init(day: (day ?? TrialReminder.cancelBy(end: end)).formatted(short), note: day == nil ? "Last day to choose" : "I remind you"),
                                     .init(day: end.formatted(short), note: "First payment")],
                             bell: day != nil, grow: min(grow, 1.25))
    }

    /// Without free days (or without prices) nothing is promised: Mei stands there in a Plus hat.
    private var noFreeDays: some View {
        WelcomeMei(width: story * (Phone.small ? 0.84 : 0.92), wear: [.moonNightcap].clothes)
    }

    /// No prices, nothing to buy: say so and offer to try again, never a made-up price.
    private var noPrices: some View {
        VStack(spacing: 6) {
            if plus.loading {
                ProgressView().tint(Theme.action)
            } else {
                line("The App Store isn't answering right now.")
                Button {
                    Haptics.tap()
                    Task { await plus.load() }
                } label: {
                    Text("Try again")
                        .font(big(16, .black))
                        .foregroundStyle(Theme.action)
                        .padding(.horizontal, 20)
                        .frame(minHeight: 44)
                        .background(Capsule().fill(.white))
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

    private static let card: CGFloat = Phone.small ? 64 : row > 70 ? 84 : 76

    /// "7 days free, save 52%", or only the part that is so.
    private func extra(_ p: PlusPlan) -> String? {
        switch (p.trial, p.save) {
        case let (free?, save?): return "\(free) free, save \(save)%"
        case let (free?, nil): return "\(free) free"
        case let (nil, save?): return "Save \(save)%"
        default: return nil
        }
    }

    /// Two wide cards, one under the other (owner, 2026-12-24, after two tall ones side by side): how long and
    /// the free days at the left, what is billed at the right. Both are
    /// white; only a blue border shows the picked one (owner, 2026-12-24: "just the border").
    private func planCard(_ p: PlusPlan) -> some View {
        let on = pick == p.id
        return Button { choose(p.id) } label: {
            HStack(spacing: 8) {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 8) {
                        Text(p.yearly ? "12 months" : "1 month")
                            .font(big(18, .black, most: 1.05))
                            .fixedSize()                     // as big as "1 month" under it
                        if p.save != nil {
                            Text("Best deal")
                                .font(big(12, .black, most: 1))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 9)
                                .frame(height: 22)
                                .background(Capsule().fill(Theme.action))
                        }
                    }
                    if let extra = extra(p) { Text(extra).font(big(14, .heavy, most: 1.12)) }
                }
                Spacer(minLength: 4)
                VStack(alignment: .trailing, spacing: 0) {
                    // 3.1.2: the amount that is billed is the biggest price on the page.
                    Text(p.price).font(big(Phone.small ? 25 : 27, .black, most: 1.05))
                    Text(p.yearly ? "a year" : "a month")
                        .font(big(14, .heavy, most: 1.12))
                }
                .layoutPriority(1)
            }
            .foregroundStyle(Theme.ink)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .padding(.horizontal, 18)
            .frame(maxWidth: .infinity)
            .frame(height: Self.card)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(.white)
                .shadow(color: Theme.action.opacity(0.13), radius: 12, y: 6))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Theme.action.opacity(on ? 1 : 0), lineWidth: 3.5))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressScale())
        .disabled(busy)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(p.yearly ? "12 months" : "1 month"), \(p.terms)" + (p.save.map { " Best deal, saves \($0) percent." } ?? ""))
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

    /// The timeline promised a message, so the system asks here, once, before the free days start. Its
    /// answer, yes or no, goes on to the purchase; after a no the timeline promises nothing any more.
    /// Never on a timer: a purchase must not start behind the question. Should the question never come
    /// up, nothing is stuck: a second tap goes straight on.
    private func tryIt() {
        guard let plan, !busy else { return }
        if let asked {
            guard Date().timeIntervalSince(asked) > 2 else { return }      // a double tap, with the question on its way
        } else if reminderDay(plan) != nil {
            asked = Date()
            Haptics.typeTick()
            GojReminders.askPermission { ok in
                canRemind = ok
                guard asked != nil, !busy, !done, page == .plans else { return }
                buy()
            }
            return
        }
        Haptics.typeTick()
        buy()
    }

    private func buy() {
        guard let plan, !busy else { return }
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

/// White and sky blue (owner, 2026-12-26: "our theme is with white and blue sky", after lilac and a flat
/// blue were turned down): Mei's sky at the top, with a few white clouds that drift very slowly, into near
/// white. It stays where it is while the pages change over it.
struct PlusSky: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack(alignment: .top) {
            LinearGradient(stops: [.init(color: Color(hex: 0xA9C1FF), location: 0),
                                   .init(color: Color(hex: 0xD9E4FF), location: 0.27),
                                   .init(color: Color(hex: 0xF3F6FF), location: 0.58),
                                   .init(color: Color(hex: 0xF9FAFF), location: 1)],
                           startPoint: .top, endPoint: .bottom)
            TimelineView(Beat(fps: 10, paused: reduceMotion)) { c in
                let t = reduceMotion ? 0 : c.date.timeIntervalSinceReferenceDate
                GeometryReader { g in
                    // x, y, width, strength, how far it drifts and how fast. Beside the X, above the title.
                    ForEach(Array([(0.80, 72.0, 116.0, 0.62, 9.0, 0.11), (0.30, 44.0, 78.0, 0.42, 7.0, 0.16), (0.50, 104.0, 46.0, 0.36, 6.0, 0.13)].enumerated()), id: \.offset) { i, v in
                        PlusCloud(width: v.2 * (Phone.small ? 0.7 : 1))
                            .opacity(v.3)
                            .position(x: g.size.width * v.0 + v.4 * sin(t * v.5 + Double(i) * 2), y: v.1 * (Phone.small ? 0.42 : 1))
                    }
                }
            }
        }
        .ignoresSafeArea()
        .accessibilityHidden(true)
    }
}

/// One flat white cloud. Drawn as pieces and faded as one: `Path.union` gave white boxes on iOS 26.5.
private struct PlusCloud: View {
    var width: Double
    var body: some View {
        ZStack(alignment: .bottom) {
            Capsule().frame(width: width, height: width * 0.22)
            Circle().frame(width: width * 0.38).offset(x: -width * 0.13, y: -width * 0.05)
            Circle().frame(width: width * 0.28).offset(x: width * 0.15, y: -width * 0.05)
        }
        .foregroundStyle(.white)
        .compositingGroup()
    }
}

/// After buying or restoring: Mei in the first Plus set, a dance, and one button.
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
            PlusSky()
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
                    .foregroundStyle(Theme.ink)
                    .padding(.top, 26)
                    .accessibilityAddTraits(.isHeader)
                Text("Mei Plus is yours.\nThe new outfits are in the closet.")
                    .font(big(17, .heavy))
                    .foregroundStyle(Theme.ink)
                    .multilineTextAlignment(.center)
                    .padding(.top, 6)
                Spacer()
                Button {
                    Haptics.typeTick()
                    close()
                } label: {
                    Text("Let's go")
                        .font(big(18, .black))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 58)
                        .background(Capsule().fill(Theme.action).shadow(color: Theme.action.opacity(0.28), radius: 12, y: 7))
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
                let q = clamp01((d - 0.5 - Double(n) * 0.07) / 0.6)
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
        let enter = spring(t - 0.1, speed: 9, damping: 6.5)
        let p = ease(clamp01((t - PaywallTiming.sweep) / 0.7))                  // the first sweep, on one card
        let split = spring(t - PaywallTiming.split, speed: 6.0, damping: 5.1)          // a little slower, smooth (owner)
        let float = 3 * sin(t * 1.3) * clamp01((t - PaywallTiming.split - 1.15) / 0.8)
        let zoomT = 1.12 - 0.12 * clamp01(t / 2.4) + 0.015 * sin(t * 0.7)
        let pairs = Self.pairs, n = pairs.count
        let k = t < Self.firstSwap ? 0 : Int((t - Self.firstSwap) / Self.swapEvery) + 1
        let tk = Self.firstSwap + Double(max(0, k - 1)) * Self.swapEvery
        let was = pairs[max(0, k - 1) % n], now = pairs[k % n]
        let pl = k == 0 ? 0 : ease(clamp01((t - tk) / 0.9))
        let pr = k == 0 ? p : ease(clamp01((t - tk - 0.35) / 0.9))
        let bump = k == 0 ? 0.025 * wobble(t - PaywallTiming.sweep - 0.7, speed: 14, damping: 6) : 0.02 * wobble(t - tk - 1.25, speed: 14, damping: 6)
        swept(was.tired, true, now.tired, true, pl, zoomT, w: w, h: h)
            .overlay(Color(hex: 0x6E7590).opacity(0.12 * split).clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous)))
            .scaleEffect(mix(0.9, 1, split) + (k == 0 ? 0 : 0.015 * wobble(t - tk - 0.9, speed: 14, damping: 6)))
            .rotation3DEffect(.degrees(-4 * split + 1.2 * sin(t * 0.9) * split), axis: (x: 0.35, y: 1, z: 0), perspective: 0.6)
            .rotationEffect(.degrees(-1.5 * split))
            .offset(x: -slot * split, y: 3 * sin(t * 1.3 + 2.2) * clamp01((t - PaywallTiming.split - 1.15) / 0.8))
            .opacity(split > 0 ? clamp01(split * 2) : 0)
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
        .opacity(clamp01((t - 0.1) / 0.3))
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
        // A white frame and a soft shadow: the calm picture is as pale as the sky behind it.
        .overlay { RoundedRectangle(cornerRadius: 24, style: .continuous).strokeBorder(.white, lineWidth: 4) }
        .background { RoundedRectangle(cornerRadius: 24, style: .continuous).fill(.white).shadow(color: Theme.action.opacity(0.2), radius: 12, y: 7) }
    }

    private func ease(_ x: Double) -> Double { x * x * (3 - 2 * x) }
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
