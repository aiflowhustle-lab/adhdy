import SwiftUI

/// Goj's closet as a dressing room (owner, 2026-12-10, after three pictures of a dress-up maker:
/// the character big on a plain stage, a strip of categories and a grid of square tiles under it;
/// the layout idea only, in our colours and with our own art). Tap a piece you own to wear it or
/// take it off. Tap one you don't own to try it on him first; the bar that appears buys it.
struct ClosetView: View {
    /// Opens on the Sets tab (from Mei's gift).
    var startsOnSets = false
    @EnvironmentObject private var store: HabitStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var slot = OutfitID.Slot.head
    /// A piece he is trying on that is not bought yet. Leaving the screen takes it off.
    @State private var trying: OutfitID?
    @State private var note: String?
    @State private var pop = false
    @State private var showRoom = false
    @State private var showPlus = false
    @ObservedObject private var plus = MeiPlus.shared
    @State private var reaction = ShopReaction()
    @State private var confetti = 0
    @State private var hearts = 0
    @State private var pets = 0
    @State private var onSets = false            // the Sets tab
    @AppStorage(OutfitSet.seenKey) private var seenSet = ""
    @State private var tryingSet: OutfitSet?     // a whole set tried on, not all owned
    // Shop animations (ShopFX.swift): where things are, and what is flying.
    @State private var tileFrames: [OutfitID: CGRect] = [:]
    @State private var setFrames: [String: CGRect] = [:]
    @State private var meiFrame: CGRect = .zero
    @State private var starsFrame: CGRect = .zero
    @State private var flights: [ShopFlight] = []
    @State private var poofs: [(id: UUID, at: CGPoint)] = []
    @State private var ring = 0
    @State private var spin = 0.0
    @State private var shownStars: Int?
    @State private var newItem: NewItem?          // the "New!" card after a buy
    @State private var bought: OutfitID?
    // Shop motion (ShopMotion.swift).
    @Namespace private var tabs
    @State private var open = false              // the panel is up and the tiles have come in
    @State private var starBeat = 0
    @State private var buyBeat = 0
    @State private var tabFrames: [OutfitID.Slot: CGRect] = [:]

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 4)

    /// What he has on, with the piece being tried in its slot.
    private var look: [OutfitID] {
        if let set = tryingSet { return set.pieces }
        guard let t = trying else { return store.worn }
        return store.worn.filter { $0.slot != t.slot } + [t]
    }

    var body: some View {
        ZStack {
            LinearGradient(colors: [Theme.periLight, Theme.peri], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            VStack(spacing: 0) {
                topBar
                stage
                panel
            }
            // Flights and poofs over everything.
            ZStack {
                ForEach(flights) { ShopFlightView(flight: $0) }
                ForEach(poofs, id: \.id) { SparklePoof(at: $0.at) }
            }
            .allowsHitTesting(false)
            if let item = newItem {
                NewItemCard(item: item, space: "closet") { from in
                    newItem = nil
                    if let piece = bought { putOnBought(piece, from: from) }
                }
                .zIndex(2)
            }
        }
        .coordinateSpace(.named("closet"))
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .stageStops(covered: showRoom || showPlus)
        .onAppear {
            guard !open else { return }
            open = true
            if startsOnSets { onSets = true; seenSet = OutfitSet.ofMonth()?.id ?? seenSet }
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                bump()
                react([(.wave, .happy, true, 1.4)])
            }
            #if DEBUG
            film()
            #endif
        }
        .task(id: showRoom || showPlus || newItem != nil) {
            guard !showRoom, !showPlus, newItem == nil else { return }
            await ShopIdle.run(choosing: { trying != nil || tryingSet != nil },
                               resting: { reaction.act == .stand && reaction.eyes == .open && flights.isEmpty }) { react($0) }
        }
        // One nudge from Buy once the person has had a look, not a blinking button.
        .task(id: trying) {
            guard trying != nil else { return }
            try? await Task.sleep(nanoseconds: 2_200_000_000)
            if !Task.isCancelled { buyBeat += 1 }
        }
        .fullScreenCover(isPresented: $showRoom) { DecorateView().environmentObject(store) }
        .fullScreenCover(isPresented: $showPlus, onDismiss: afterPlus) { PaywallView().environmentObject(store) }
    }

    // MARK: Top

    private var topBar: some View {
        HStack {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 17, weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(.white.opacity(0.24)))
            }
            .accessibilityLabel("Close")
            Spacer()
            Text("\(MeiName.shown)'s closet")
                .font(Theme.font(20, .black, scales: false))
                .foregroundStyle(.white)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            HStack(spacing: 5) {
                GlossyIcon(name: "glossy-star", size: 20)
                    .iconMove(.turn, starBeat)
                Text("\(shownStars ?? store.stars)")
                    .font(Theme.font(16, .black, scales: false))
                    .foregroundStyle(Theme.ink)
                    .monospacedDigit()
                    .contentTransition(.numericText())
            }
            .padding(.horizontal, 12)
            .frame(height: 38)
            .background(Capsule().fill(.white))
            .accessibilityElement(children: .ignore)
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("closet")) } action: { starsFrame = $0 }
            .accessibilityLabel("\(store.stars) stars")
        }
        .padding(.horizontal, 14)
        .padding(.top, 6)
    }

    // MARK: Stage

    private var stage: some View {
        VStack(spacing: 6) {
            Spacer(minLength: 0)
            ZStack(alignment: .bottom) {
                Ellipse()
                    .fill(Color.white.opacity(0.2))
                    .frame(width: 152, height: 16)
                    .offset(y: -6)
                Button(action: pet) {
                    GojDressed(wearing: look, act: reaction.act, eyes: reaction.eyes, happy: reaction.happy, blush: reaction.blush)
                        .frame(width: Phone.small ? 151 : 189, height: Phone.small ? 160 : 200)      // 20% smaller than the first 236 x 250 (owner, 2026-12-10)
                        .rotation3DEffect(.degrees(spin), axis: (x: 0, y: 1, z: 0), perspective: 0.4)
                        .scaleEffect(pop ? 1.05 : 1, anchor: .bottom)
                        .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("closet")) } action: { meiFrame = $0 }
                        .shadow(color: Theme.periShadow, radius: 10, x: 0, y: 8)
                }
                .buttonStyle(.plain)
                .accessibilityHint("Pet \(MeiName.shown)")
                FloorRing(trigger: ring)
                    .offset(y: -4)
                RisingHearts(trigger: hearts)
                    .offset(y: -150)
            }
            .overlay { ConfettiBurst(trigger: confetti).allowsHitTesting(false) }
            .frame(maxWidth: .infinity)
            .overlay(alignment: .bottomLeading) {
                // Decorate the room (pack 24): the same shop, for the room.
                Button {
                    Haptics.tap()
                    showRoom = true
                } label: {
                    HStack(spacing: 6) {
                        Image("tab-home-on").resizable().scaledToFit().frame(width: 22, height: 22)
                        Text("Room").font(Theme.font(14, .heavy, scales: false))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 12)
                    .frame(height: 40)
                    .background(Capsule().fill(.white.opacity(0.24)))
                    .frame(minHeight: 44)
                }
                .buttonStyle(PressScale())
                .accessibilityLabel("Decorate \(MeiName.shown)'s room")
                .padding(.leading, 18)
            }
            .overlay(alignment: .bottomTrailing) {
                if !store.worn.isEmpty || trying != nil || tryingSet != nil {
                    Button {
                        Haptics.tap()
                        flyBack(look)
                        withAnimation(.easeOut(duration: 0.2)) {
                            trying = nil
                            tryingSet = nil
                            for piece in store.worn { store.wear(piece) }
                        }
                        react([(.stretch, .closed, false, 1.2)])
                        note = "Back to basics."
                    } label: {
                        Image(systemName: "arrow.counterclockwise")
                            .font(.system(size: 16, weight: .heavy))
                            .foregroundStyle(.white)
                            .frame(width: 44, height: 44)
                            .background(Circle().fill(.white.opacity(0.24)))
                    }
                    .buttonStyle(PressScale())
                    .accessibilityLabel("Take everything off")
                    .padding(.trailing, 18)
                    .transition(.opacity)
                }
            }
            // No line under Mei (owner, 2026-12-15): Mei's face says it.
            Color.clear.frame(height: 4)
                .accessibilityLabel("\(MeiName.shown) says: \(note ?? "Tap anything to try it on.")")
            buyBar
                .frame(height: 58)
                .padding(.bottom, 10)
        }
    }

    /// Shows while he tries on a piece that is not bought: its name, its price and the button.
    @ViewBuilder
    private var buyBar: some View {
        if let piece = trying {
            let short = store.price(of: piece) - store.stars
            HStack(spacing: 10) {
                Image(piece.icon).resizable().scaledToFit()
                    .frame(width: 30, height: 30)
                    .frame(width: 42, height: 42)
                    .background(Circle().fill(piece.tile))
                VStack(alignment: .leading, spacing: 0) {
                    Text(piece.name)
                        .font(Theme.font(16, .black, scales: false))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                    if MeiPlus.locks(piece) {
                        PlusNote()
                    } else {
                        HStack(spacing: 3) {
                            GlossyIcon(name: "glossy-star", size: 14)
                            Text("\(store.price(of: piece))")
                                .font(Theme.font(13, .heavy, scales: false))
                                .foregroundStyle(Theme.muted)
                        }
                    }
                }
                Spacer(minLength: 6)
                if MeiPlus.locks(piece) {
                    SeePlusButton { showPlus = true }
                } else if short > 0 {
                    Text("\(short) more stars")
                        .font(Theme.font(14, .heavy, scales: false))
                        .foregroundStyle(Theme.muted)
                        .padding(.horizontal, 14)
                        .frame(height: 40)
                        .background(Capsule().fill(Theme.periWash))
                } else {
                    Button { buy(piece) } label: {
                        Text("Buy")
                            .font(Theme.font(16, .black, scales: false))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 24)
                            .frame(height: 40)
                            .background(Capsule().fill(Theme.action))
                            .iconMove(.heart, buyBeat)
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PressScale())
                    .accessibilityLabel("Buy the \(piece.name.lowercased()) for \(store.price(of: piece)) stars")
                }
            }
            .padding(.leading, 8)
            .padding(.trailing, 9)
            .frame(height: 58)
            .background(Capsule().fill(.white))
            .padding(.horizontal, 18)
            .transition(.shopBar)
        } else if tryingSet == nil, newItem == nil, bought == nil, let deal = store.outfitDeal() {
            DealBar(image: deal.icon, tile: deal.tile, name: deal.name, price: deal.price) { tryDeal(deal) }
        } else {
            Color.clear
        }
    }

    // MARK: Panel

    private var panel: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                ForEach(OutfitID.Slot.allCases, id: \.self) { tab($0) }
                setsTab
            }
            .padding(.horizontal, 14)
            .padding(.top, 14)
            ScrollView(showsIndicators: false) {
                if onSets {
                    VStack(spacing: 10) {
                        let sets = OutfitSet.available, new = OutfitSet.ofMonth(), next = OutfitSet.next()
                        if let new { setCard(new).arrives(0, after: 0) }
                        if let next { comingCard(next).arrives(new == nil ? 0 : 1, after: 0) }
                        ForEach(Array(sets.filter { $0 != new }.enumerated()), id: \.element.id) { i, set in setCard(set).arrives(min(i + 1, 5), after: 0) }
                        Text("Wear a whole set for \(OutfitSet.all[0].bonus * MeiPlus.starTimes) bonus stars, once per set.")
                            .font(Theme.font(13, .heavy, scales: false))
                            .foregroundStyle(Theme.muted)
                            .padding(.top, 4)
                    }
                    .padding(.horizontal, 14)
                    .padding(.bottom, 24)
                } else {
                    LazyVGrid(columns: columns, spacing: 10) {
                        noneTile.pops(open, 0)
                        ForEach(Array(slot.outfits.enumerated()), id: \.element) { i, piece in
                            tile(piece).pops(open, shopStep(i + 1))
                        }
                    }
                    .id(slot)            // a new row of tiles comes in with each tab
                    .transition(.identity)
                    .padding(.horizontal, 14)
                    .padding(.bottom, 24)
                }
            }
        }
        .frame(height: Phone.small ? 318 : 356)
        .animation(.spring(response: 0.34, dampingFraction: 0.8), value: onSets ? -1 : OutfitID.Slot.allCases.firstIndex(of: slot))
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 34, bottomLeadingRadius: 0,
                                   bottomTrailingRadius: 0, topTrailingRadius: 34, style: .continuous)
                .fill(.white)
                .padding(.bottom, -140)          // more white below, for the spring past its place
                .ignoresSafeArea(edges: .bottom)
        )
        .risesUp(open)
    }

    private func tab(_ s: OutfitID.Slot) -> some View {
        let on = s == slot && !onSets
        let have = s.outfits.filter { store.owns($0) }.count
        return Button {
            Haptics.tap()
            slot = s
            onSets = false
            tryingSet = nil
        } label: {
            HStack(spacing: 6) {
                Image(s.icon).resizable().scaledToFit()
                    .frame(width: 26, height: 26)
                    .saturation(on ? 1 : 0.2)
                    .opacity(on ? 1 : 0.7)
                VStack(alignment: .leading, spacing: -1) {
                    Text(s.short)
                        .font(Theme.font(15, on ? .black : .heavy, scales: false))
                        .foregroundStyle(on ? Theme.action : Theme.muted)
                    Text("\(have)/\(s.outfits.count)")
                        .font(Theme.font(11, .heavy, scales: false))
                        .foregroundStyle(Theme.muted)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.clear))
            .background { if on { tabTile } }
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("closet")) } action: { tabFrames[s] = $0 }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(s.title), \(have) of \(s.outfits.count) owned")
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
    }

    /// The pale tile behind the picked tab; it slides from tab to tab.
    private var tabTile: some View {
        RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Theme.periWash)
            .matchedGeometryEffect(id: "tab", in: tabs)
    }

    // MARK: Sets

    private var setsTab: some View {
        let done = OutfitSet.available.filter { store.setsDone.contains($0.id) }.count
        return Button {
            Haptics.tap()
            onSets = true
            seenSet = OutfitSet.ofMonth()?.id ?? seenSet
            withAnimation(.easeOut(duration: 0.2)) { trying = nil }
        } label: {
            VStack(spacing: -1) {
                Image(systemName: "sparkles")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(onSets ? Theme.action : Theme.muted)
                    .frame(height: 22)
                Text("Sets")
                    .font(Theme.font(13, onSets ? .black : .heavy, scales: false))
                    .foregroundStyle(onSets ? Theme.action : Theme.muted)
            }
            .frame(width: 62, height: 50)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.clear))
            .background { if onSets { tabTile } }
            .overlay(alignment: .topTrailing) {
                if let new = OutfitSet.ofMonth(), new.id != seenSet {
                    Circle().fill(Theme.badge).frame(width: 9, height: 9).offset(x: -11, y: 5)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(OutfitSet.ofMonth().map { $0.id == seenSet ? "" : "New: \($0.name). " } ?? "")Outfit sets, \(done) of \(OutfitSet.available.count) done")
        .accessibilityAddTraits(onSets ? [.isButton, .isSelected] : .isButton)
    }

    private func setCard(_ set: OutfitSet) -> some View {
        let owned = set.pieces.filter { store.owns($0) }.count
        let all = owned == set.pieces.count
        let wearing = set.pieces.allSatisfy { store.isWearing($0) } && tryingSet == nil && trying == nil
        let done = store.setsDone.contains(set.id)
        let rest = store.cost(ofRest: set)
        let tried = tryingSet == set
        let locked = set.pieces.contains(where: MeiPlus.locks)
        return Button { trySet(set) } label: {
            HStack(spacing: 12) {
                // Mei wearing the whole set, as a small still picture (cheaper than the moving rig).
                ZStack {
                    ForEach(set.pieces.filter { $0.slot == .floor }) { Image($0.layer).resizable().scaledToFit() }
                    CoatImage("GojHomeIdle")
                    ForEach(set.pieces.filter { $0.slot != .floor }) { Image($0.layer).resizable().scaledToFit() }
                }
                .frame(width: 58, height: 61)
                .padding(.top, 4)
                .frame(width: 70, height: 70)
                .background(Circle().fill(set.pieces[0].tile))
                .opacity(all ? 1 : 0.9)
                .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 1) {
                    HStack(spacing: 5) {
                        Text(set.name)
                            .font(Theme.font(16, .black, scales: false))
                            .foregroundStyle(Theme.ink)
                            .lineLimit(1)
                        if done {
                            Image(systemName: "checkmark.seal.fill")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(Theme.action)
                                .accessibilityLabel("done")
                        }
                    }
                    let new = set == OutfitSet.ofMonth()
                    HStack(spacing: 6) {
                        if new, let day = set.opens { MonthTag(day: day) }
                        if !(new && tried && !all) {         // no room for both beside a button
                            Text(all ? "All yours" : locked ? (new ? "With Mei Plus" : "Comes with Mei Plus") : "\(owned) of 3 · \(rest) to go")
                                .font(Theme.font(12, .heavy, scales: false))
                                .foregroundStyle(Theme.muted)
                                .lineLimit(1)
                        }
                    }
                }
                Spacer(minLength: 4)
                if all {
                    if !wearing {
                        Button { wearSet(set) } label: { pill("Wear", filled: true) }
                            .buttonStyle(PressScale())
                            .accessibilityLabel("Wear the \(set.name) set")
                    }
                } else if tried {
                    if locked {
                        SeePlusButton { showPlus = true }
                    } else if store.stars >= rest {
                        Button { buyRest(of: set) } label: { pill("Get it", filled: true) }
                            .buttonStyle(PressScale())
                            .accessibilityLabel("Buy the rest of the \(set.name) set for \(rest) stars")
                    } else {
                        pill("\(rest - store.stars) more", filled: false)
                    }
                }
            }
            .padding(10)
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("closet")) } action: { setFrames[set.id] = $0 }
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color(hex: 0xF5F7FD)))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Theme.action, style: StrokeStyle(lineWidth: tried || wearing ? 2.5 : 0, dash: tried ? [6, 5] : [])))
        }
        .buttonStyle(.plain)
        .accessibilityHint(tried ? "" : "Tap to try the set on")
    }

    /// The next monthly set, not open yet: its clothes are only pale shapes, with the day they come.
    private func comingCard(_ set: OutfitSet) -> some View {
        HStack(spacing: 12) {
            ZStack {
                ForEach(set.pieces.filter { $0.slot == .floor }) { Image($0.layer).renderingMode(.template).resizable().scaledToFit() }
                CoatImage("GojHomeIdle")
                ForEach(set.pieces.filter { $0.slot != .floor }) { Image($0.layer).renderingMode(.template).resizable().scaledToFit() }
            }
            .foregroundStyle(Theme.periSoft)
            .frame(width: 58, height: 61)
            .padding(.top, 4)
            .frame(width: 70, height: 70)
            .background(Circle().fill(Theme.periWash))
            VStack(alignment: .leading, spacing: 1) {
                Text(set.name)
                    .font(Theme.font(16, .black, scales: false))
                    .foregroundStyle(Theme.ink)
                Text("Opens \((set.opens ?? Date()).formatted(.dateTime.month(.wide).day()))")
                    .font(Theme.font(12, .heavy, scales: false))
                    .foregroundStyle(Theme.action)
            }
            .lineLimit(1)
            Spacer(minLength: 0)
        }
        .padding(10)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color(hex: 0xF5F7FD)))
        .accessibilityElement(children: .combine)
    }

    private func pill(_ title: String, filled: Bool) -> some View {
        Text(title)
            .font(Theme.font(14, .black, scales: false))
            .foregroundStyle(filled ? .white : Theme.muted)
            .padding(.horizontal, 16)
            .frame(height: 36)
            .background(Capsule().fill(filled ? Theme.action : Theme.periWash))
            .frame(minHeight: 44)
    }

    private func trySet(_ set: OutfitSet) {
        Haptics.tap()
        if set.pieces.allSatisfy({ store.owns($0) }) { wearSet(set); return }
        if tryingSet == set {
            withAnimation(.easeOut(duration: 0.2)) { tryingSet = nil }
            note = nil
            return
        }
        fly(set.pieces, from: setFrames[set.id]) {
            withAnimation(.easeOut(duration: 0.2)) {
                trying = nil
                tryingSet = set
            }
            bump()
            react([(.surprised, .wide, false, 0.9), (.stand, .sparkle, false, 0.9)])
            note = "The whole \(set.name.lowercased()) look. How's it?"
        }
    }

    private func wearSet(_ set: OutfitSet) {
        Haptics.tap()
        fly(set.pieces.filter { !store.isWearing($0) }, from: setFrames[set.id]) {
            withAnimation(.easeOut(duration: 0.2)) {
                tryingSet = nil
                trying = nil
                store.wear(set: set)
            }
            showOff()
            if !celebrateSet() {
                react([(.cheer(2), .happy, true, 1.3)])
                note = set.line
            }
        }
    }

    private func buyRest(of set: OutfitSet) {
        let before = store.stars
        guard store.buyRest(of: set) else { return }
        pay(from: before)
        showOff()
        Haptics.success()
        withAnimation(.easeOut(duration: 0.2)) {
            tryingSet = nil
            store.wear(set: set)
        }
        bump()
        if !celebrateSet() {
            confetti += 1
            hearts += 1
            react([(.dance, .happy, true, 1.5), (.proud, .half, true, 1.4)])
            note = set.line
        }
    }

    /// Back from the paywall: with Mei Plus, what was being tried on goes on for real.
    private func afterPlus() {
        guard plus.active else { return }
        if let set = tryingSet, set.pieces.allSatisfy({ store.owns($0) }) {
            wearSet(set)
        } else if let piece = trying, store.owns(piece) {
            withAnimation(.easeOut(duration: 0.2)) {
                trying = nil
                if !store.isWearing(piece) { store.wear(piece) }
            }
            showOff()
            if !celebrateSet() { react([(.dance, .happy, true, 1.5), (.proud, .half, true, 1.4)]) }
        }
    }

    // MARK: Shop animations

    /// Flies the pieces' icons from `source` onto Mei (one after another), with a poof where each
    /// lands, then runs `then`. Without a source or with Reduce Motion, runs `then` at once.
    private func fly(_ pieces: [OutfitID], from source: CGRect?, then: @escaping () -> Void) {
        guard !reduceMotion, let source, meiFrame != .zero, !pieces.isEmpty else { then(); return }
        let duration = 0.5
        var last = 0.0
        react([(.stand, source.midY > meiFrame.maxY ? .down : .wide, false, 0.8)])      // Mei sees it coming
        for (i, piece) in pieces.enumerated() {
            let delay = Double(i) * 0.12
            let to = CGPoint(x: meiFrame.minX + meiFrame.width * piece.slot.landing.x,
                             y: meiFrame.minY + meiFrame.height * piece.slot.landing.y)
            let f = ShopFlight(image: piece.icon, from: CGPoint(x: source.midX, y: source.midY), to: to,
                               size: min(source.width, 70), endScale: 0.55, duration: duration, delay: delay)
            flights.append(f)
            DispatchQueue.main.asyncAfter(deadline: .now() + delay + duration) {
                flights.removeAll { $0.id == f.id }
                let poof = (id: UUID(), at: to)
                poofs.append(poof)
                Haptics.tap()
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { poofs.removeAll { $0.id == poof.id } }
            }
            last = delay + duration
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + last, execute: then)
    }

    /// What comes off flies back to its tile, or to its tab when the tile is not on screen.
    private func flyBack(_ pieces: [OutfitID]) {
        guard !reduceMotion, meiFrame != .zero else { return }
        let bottom = UIScreen.main.bounds.height - 40
        for (i, piece) in pieces.enumerated() {
            let tile = !onSets && piece.slot == slot ? tileFrames[piece] : nil
            guard let home = tile.flatMap({ $0.midY < bottom ? $0 : nil }) ?? tabFrames[piece.slot] else { continue }
            let from = CGPoint(x: meiFrame.minX + meiFrame.width * piece.slot.landing.x,
                               y: meiFrame.minY + meiFrame.height * piece.slot.landing.y)
            let f = ShopFlight(image: piece.icon, from: from, to: CGPoint(x: home.midX, y: home.midY),
                               size: 60, endScale: tile == nil ? 0.4 : 0.8, duration: 0.42, delay: Double(i) * 0.07)
            flights.append(f)
            DispatchQueue.main.asyncAfter(deadline: .now() + f.duration + f.delay) { flights.removeAll { $0.id == f.id } }
        }
    }

    /// Stars fly out of the counter into Mei while the number ticks down from `before`.
    private func pay(from before: Int) {
        guard !reduceMotion, starsFrame != .zero, meiFrame != .zero else { return }
        let after = store.stars
        let count = min(8, max(4, (before - after) / 12))
        for i in 0..<count {
            let jitter = CGFloat(i % 3 - 1) * 18
            flights.append(ShopFlight(image: "glossy-star", glossy: true,
                                      from: CGPoint(x: starsFrame.minX + 22, y: starsFrame.midY),
                                      to: CGPoint(x: meiFrame.midX + jitter, y: meiFrame.midY),
                                      size: 22, endScale: 0.6, duration: 0.55, delay: Double(i) * 0.06))
        }
        let ids = flights.suffix(count).map(\.id)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55 + Double(count) * 0.06) {
            flights.removeAll { ids.contains($0.id) }
        }
        // The counter steps down in ten ticks.
        shownStars = before
        for step in 1...10 {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05 * Double(step)) {
                withAnimation(.snappy(duration: 0.08)) {
                    shownStars = step == 10 ? nil : before - (before - after) * step / 10
                }
                if step == 10 { starBeat += 1 }
            }
        }
    }

    /// A quick turn so the new look can be admired, and a ring of light at the feet.
    private func showOff() {
        bump()
        guard !reduceMotion else { return }
        ring += 1
        spin = 0
        withAnimation(.spring(response: 0.7, dampingFraction: 0.75)) { spin = 360 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) { spin = 0 }
    }

    /// A whole set on for the first time: its bonus, confetti and a dance. Returns false if none.
    @discardableResult
    private func celebrateSet() -> Bool {
        guard let done = store.finishSetIfWorn() else { return false }
        Haptics.success()
        confetti += 1
        hearts += 1
        react([(.dance, .happy, true, 1.6), (.streak, .sparkle, true, 1.6), (.proud, .half, true, 1.2)])
        note = "\(done.name), complete. \(done.bonus * MeiPlus.starTimes) bonus stars."
        return true
    }

    /// The first tile of every row: nothing in this place.
    private var noneTile: some View {
        let empty = !look.contains { $0.slot == slot }
        return Button {
            Haptics.tap()
            flyBack(look.filter { $0.slot == slot })
            withAnimation(.easeOut(duration: 0.2)) {
                if trying?.slot == slot { trying = nil }
                if let on = store.worn.first(where: { $0.slot == slot }) { store.wear(on) }
            }
            note = "Back to basics."
        } label: {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .fill(Color(hex: 0xF1F4FB))
                .aspectRatio(1, contentMode: .fit)
                .overlay {
                    Image(systemName: "circle.slash")
                        .font(.system(size: 26, weight: .bold))
                        .foregroundStyle(Theme.muted.opacity(0.7))
                }
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(Theme.action, lineWidth: empty ? 3 : 0))
        }
        .buttonStyle(PressScale())
        .accessibilityLabel("Nothing \(slot.title.lowercased())")
        .accessibilityAddTraits(empty ? [.isButton, .isSelected] : .isButton)
    }

    private func tile(_ piece: OutfitID) -> some View {
        let wearing = store.isWearing(piece) && trying?.slot != piece.slot
        let tried = trying == piece
        let owned = store.owns(piece)
        return Button { tap(piece) } label: {
            Image(piece.icon).resizable().scaledToFit()
                .padding(13)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("closet")) } action: { tileFrames[piece] = $0 }
                .frame(maxWidth: .infinity)
                .aspectRatio(1, contentMode: .fit)
                .background(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .fill(LinearGradient(colors: [piece.tile.opacity(0.5), piece.tile], startPoint: .top, endPoint: .bottom))
                )
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(Theme.action, style: StrokeStyle(lineWidth: wearing || tried ? 3 : 0, dash: tried ? [6, 5] : [])))
                .overlay(alignment: .topTrailing) {
                    if wearing {
                        Image(systemName: "checkmark")
                            .font(.system(size: 10, weight: .black))
                            .foregroundStyle(.white)
                            .frame(width: 20, height: 20)
                            .background(Circle().fill(Theme.action))
                            .offset(x: 4, y: -4)
                            .tickPops()
                    }
                }
                .overlay(alignment: .bottom) {
                    if MeiPlus.locks(piece) {
                        PlusTag().offset(y: 7)
                    } else if !owned {
                        HStack(spacing: 2) {
                            GlossyIcon(name: "glossy-star", size: 12)
                            Text("\(store.price(of: piece))")
                                .font(Theme.font(12, .black, scales: false))
                                .foregroundStyle(Theme.ink)
                        }
                        .padding(.horizontal, 7)
                        .frame(height: 20)
                        .background(Capsule().fill(.white))
                        .offset(y: 7)
                    }
                }
                .padding(.bottom, owned ? 0 : 7)
        }
        .buttonStyle(PressScale())
        .accessibilityLabel(label(piece, wearing: wearing, tried: tried, owned: owned))
    }

    private func label(_ piece: OutfitID, wearing: Bool, tried: Bool, owned: Bool) -> String {
        if wearing { return "\(piece.name), wearing. Tap to take off." }
        if owned { return "\(piece.name), owned. Tap to wear." }
        if MeiPlus.locks(piece) { return "\(piece.name), part of Mei Plus. " + (tried ? "Trying on." : "Tap to try on.") }
        if tried { return "\(piece.name), trying on, \(store.price(of: piece)) stars." }
        return "\(piece.name), \(store.price(of: piece)) stars. Tap to try on."
    }

    // MARK: Actions

    /// Today's deal: its tab opens and the piece flies from the bar onto Mei.
    private func tryDeal(_ piece: OutfitID) {
        slot = piece.slot
        onSets = false
        tileFrames[piece] = CGRect(x: meiFrame.midX - 150, y: meiFrame.maxY + 20, width: 42, height: 42)
        tap(piece)
    }

    private func tap(_ piece: OutfitID) {
        Haptics.tap()
        if store.owns(piece) || store.isWearing(piece) {
            if !store.isWearing(piece) {
                // Goes on: the piece flies from its tile onto Mei, then Mei shows it off.
                fly([piece], from: tileFrames[piece]) {
                    withAnimation(.easeOut(duration: 0.2)) {
                        if trying?.slot == piece.slot { trying = nil }
                        if !store.isWearing(piece) { store.wear(piece) }      // a quick second tap must not take it off again
                    }
                    showOff()
                    if !celebrateSet() {
                        react([(.cheer(pets % 3), .happy, true, 1.3)])
                        note = "Looking cool."
                    }
                }
                return
            }
            flyBack([piece])
            withAnimation(.easeOut(duration: 0.2)) {
                if trying?.slot == piece.slot { trying = nil }
                store.wear(piece)
            }
            do {
                react([(.stand, .squint, false, 0.8)])
                note = "Back to basics."
            }
        } else if trying == piece {
            flyBack([piece])
            withAnimation(.easeOut(duration: 0.2)) { trying = nil }
            note = nil
        } else {
            let short = store.price(of: piece) - store.stars
            fly([piece], from: tileFrames[piece]) {
                withAnimation(.spring(response: 0.38, dampingFraction: 0.72)) { trying = piece }
                bump()
                if short > 0, !MeiPlus.locks(piece) { starBeat += 1 }
                react([(.surprised, .wide, false, 0.9), (.stand, .sparkle, false, 0.9)])
                note = MeiPlus.locks(piece) ? "Just trying. It comes with Mei Plus." : short > 0 ? "Just trying. \(short) more stars. No rush." : "How's this one?"
            }
        }
    }

    private func buy(_ piece: OutfitID) {
        let before = store.stars
        guard store.buy(piece) else { return }
        pay(from: before)
        // The piece comes off for a moment: the "New!" card shows it, then it flies back on.
        withAnimation(.easeOut(duration: 0.2)) { trying = nil }
        bought = piece
        note = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + (reduceMotion ? 0 : 0.5)) {
            newItem = NewItem(image: piece.icon, name: piece.name, button: "Put it on")
        }
    }

    /// After the "New!" card: the piece flies from the card onto Mei, then the party.
    private func putOnBought(_ piece: OutfitID, from: CGPoint) {
        bought = nil
        fly([piece], from: CGRect(x: from.x - 40, y: from.y - 40, width: 80, height: 80)) {
            withAnimation(.easeOut(duration: 0.2)) {
                if !store.isWearing(piece) { store.wear(piece) }
            }
            showOff()
            confetti += 1
            hearts += 1
            if !celebrateSet() {
                react([(.dance, .happy, true, 1.5), (.proud, .half, true, 1.4)])
                note = "Ooh. Nice pick. Thank you."
            }
        }
    }

    #if DEBUG
    /// `-debug.open closet -debug.play shop`: each cue is the next step, to film the shop.
    private func film() {
        guard FilmCue.name == "shop" else { return }
        var n = 0
        FilmCue.wait {
            n += 1
            switch n {
            case 1 where UserDefaults.standard.bool(forKey: "debug.sets"): onSets = true
            case 2 where UserDefaults.standard.bool(forKey: "debug.sets"): trySet(OutfitSet.available[0])
            case 1 where UserDefaults.standard.bool(forKey: "debug.deal"): if let d = store.outfitDeal() { tryDeal(d) }
            case 2 where UserDefaults.standard.bool(forKey: "debug.deal"): if let d = trying { buy(d) }
            case 1: tap(.cap)
            case 2: buy(.cap)
            case 3: newItem = nil; putOnBought(.cap, from: CGPoint(x: 201, y: 400))
            case 4: tap(.cap)
            case 5: slot = .neck
            case 6: tap(.bandana)
            case 7: onSets = true; trying = nil
            case 8: trySet(OutfitSet.available[0])
            case 9: pet()
            default: showRoom = true
            }
        }
    }
    #endif

    /// A tap on Mei: happy eyes or a wink, and hearts.
    private func pet() {
        Haptics.tap()
        pets += 1
        hearts += 1
        react([(.stand, pets % 3 == 0 ? .wink : .happy, true, 1.2)])
        note = ["Hehe.", "That tickles.", "Okay, okay. Cute."][pets % 3]
    }

    private func react(_ steps: [(GojHomeRig.Act, GojHomeRig.Eyes, Bool, Double)]) {
        ShopReaction.play($reaction, steps, reduceMotion: reduceMotion)
    }

    /// A small hop of pride when a piece goes on.
    private func bump() {
        guard !reduceMotion else { return }
        withAnimation(.spring(response: 0.22, dampingFraction: 0.5)) { pop = true }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.16) {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.6)) { pop = false }
        }
    }
}

private extension OutfitID.Slot {
    var short: String {
        switch self {
        case .head: return "Head"
        case .neck: return "Neck"
        case .floor: return "Floor"
        }
    }
    /// One of the slot's own pieces stands for it on its tab.
    var icon: String {
        switch self {
        case .head: return OutfitID.beanie.icon
        case .neck: return OutfitID.scarf.icon
        case .floor: return OutfitID.rug.icon
        }
    }
}

/// The month on a new outfit set or room piece.
struct MonthTag: View {
    var day: Date
    var short = false
    var body: some View {
        Text(day.formatted(.dateTime.month(short ? .abbreviated : .wide)))
            .font(Theme.font(11, .black, scales: false))
            .foregroundStyle(.white)
            .padding(.horizontal, 8)
            .frame(height: 19)
            .background(Capsule().fill(Theme.action))
            .fixedSize()
    }
}
