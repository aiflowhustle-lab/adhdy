import SwiftUI

/// Goj's closet as a dressing room (owner, 2026-12-10, after three pictures of a dress-up maker:
/// the character big on a plain stage, a strip of categories and a grid of square tiles under it;
/// the layout idea only, in our colours and with our own art). Tap a piece you own to wear it or
/// take it off. Tap one you don't own to try it on him first; the bar that appears buys it.
struct ClosetView: View {
    @EnvironmentObject private var store: HabitStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var slot = OutfitID.Slot.head
    /// A piece he is trying on that is not bought yet. Leaving the screen takes it off.
    @State private var trying: OutfitID?
    @State private var note: String?
    @State private var pop = false
    @State private var showRoom = false
    @State private var reaction = ShopReaction()
    @State private var confetti = 0
    @State private var hearts = 0
    @State private var pets = 0
    @State private var onSets = false            // the Sets tab
    @State private var tryingSet: OutfitSet?     // a whole set tried on, not all owned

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
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .fullScreenCover(isPresented: $showRoom) { DecorateView().environmentObject(store) }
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
            Text("Mei's closet")
                .font(Theme.font(20, .black, scales: false))
                .foregroundStyle(.white)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            HStack(spacing: 5) {
                GlossyIcon(name: "glossy-star", size: 20)
                Text("\(store.stars)")
                    .font(Theme.font(16, .black, scales: false))
                    .foregroundStyle(Theme.ink)
                    .monospacedDigit()
                    .contentTransition(.numericText())
            }
            .padding(.horizontal, 12)
            .frame(height: 38)
            .background(Capsule().fill(.white))
            .accessibilityElement(children: .ignore)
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
                    GojDressed(wearing: look, act: reaction.act, eyes: reaction.eyes, happy: reaction.happy)
                        .frame(width: 189, height: 200)      // 20% smaller than the first 236 x 250 (owner, 2026-12-10)
                        .scaleEffect(pop ? 1.05 : 1, anchor: .bottom)
                        .shadow(color: Theme.periShadow, radius: 10, x: 0, y: 8)
                }
                .buttonStyle(.plain)
                .accessibilityHint("Pet Mei")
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
                .accessibilityLabel("Decorate Mei's room")
                .padding(.leading, 18)
            }
            .overlay(alignment: .bottomTrailing) {
                if !store.worn.isEmpty || trying != nil || tryingSet != nil {
                    Button {
                        Haptics.tap()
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
            Text(note ?? "Tap anything to try it on.")
                .font(Theme.font(15, .heavy, scales: false))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .id(note ?? "")
                .transition(.opacity)
                .frame(minHeight: 22)
                .padding(.horizontal, 24)
                .accessibilityLabel("Mei says: \(note ?? "Tap anything to try it on.")")
            buyBar
                .frame(height: 58)
                .padding(.bottom, 10)
        }
    }

    /// Shows while he tries on a piece that is not bought: its name, its price and the button.
    @ViewBuilder
    private var buyBar: some View {
        if let piece = trying {
            let short = piece.price - store.stars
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
                    HStack(spacing: 3) {
                        GlossyIcon(name: "glossy-star", size: 14)
                        Text("\(piece.price)")
                            .font(Theme.font(13, .heavy, scales: false))
                            .foregroundStyle(Theme.muted)
                    }
                }
                Spacer(minLength: 6)
                if short > 0 {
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
                            .frame(minHeight: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(PressScale())
                    .accessibilityLabel("Buy the \(piece.name.lowercased()) for \(piece.price) stars")
                }
            }
            .padding(.leading, 8)
            .padding(.trailing, 9)
            .frame(height: 58)
            .background(Capsule().fill(.white))
            .padding(.horizontal, 18)
            .transition(.opacity.combined(with: .scale(scale: 0.96)))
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
                        ForEach(OutfitSet.available) { setCard($0) }
                        Text("Wear a whole set for \(OutfitSet.all[0].bonus) bonus stars, once per set.")
                            .font(Theme.font(13, .heavy, scales: false))
                            .foregroundStyle(Theme.muted)
                            .padding(.top, 4)
                    }
                    .padding(.horizontal, 14)
                    .padding(.bottom, 24)
                } else {
                    LazyVGrid(columns: columns, spacing: 10) {
                        noneTile
                        ForEach(slot.outfits) { tile($0) }
                    }
                    .padding(.horizontal, 14)
                    .padding(.bottom, 24)
                }
            }
        }
        .frame(height: 356)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 34, bottomLeadingRadius: 0,
                                   bottomTrailingRadius: 0, topTrailingRadius: 34, style: .continuous)
                .fill(.white)
                .ignoresSafeArea(edges: .bottom)
        )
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
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(on ? Theme.periWash : Color.clear))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(s.title), \(have) of \(s.outfits.count) owned")
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
    }

    // MARK: Sets

    private var setsTab: some View {
        let done = OutfitSet.available.filter { store.setsDone.contains($0.id) }.count
        return Button {
            Haptics.tap()
            onSets = true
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
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(onSets ? Theme.periWash : Color.clear))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Outfit sets, \(done) of \(OutfitSet.available.count) done")
        .accessibilityAddTraits(onSets ? [.isButton, .isSelected] : .isButton)
    }

    private func setCard(_ set: OutfitSet) -> some View {
        let owned = set.pieces.filter { store.owns($0) }.count
        let all = owned == set.pieces.count
        let wearing = set.pieces.allSatisfy { store.isWearing($0) } && tryingSet == nil && trying == nil
        let done = store.setsDone.contains(set.id)
        let rest = store.cost(ofRest: set)
        let tried = tryingSet == set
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
                    Text(all ? "All yours" : "\(owned) of 3 · \(rest) to go")
                        .font(Theme.font(12, .heavy, scales: false))
                        .foregroundStyle(Theme.muted)
                        .lineLimit(1)
                }
                Spacer(minLength: 4)
                if all {
                    if !wearing {
                        Button { wearSet(set) } label: { pill("Wear", filled: true) }
                            .buttonStyle(PressScale())
                            .accessibilityLabel("Wear the \(set.name) set")
                    }
                } else if tried {
                    if store.stars >= rest {
                        Button { buyRest(of: set) } label: { pill("Get it", filled: true) }
                            .buttonStyle(PressScale())
                            .accessibilityLabel("Buy the rest of the \(set.name) set for \(rest) stars")
                    } else {
                        pill("\(rest - store.stars) more", filled: false)
                    }
                }
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color(hex: 0xF5F7FD)))
            .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous)
                .strokeBorder(Theme.action, style: StrokeStyle(lineWidth: tried || wearing ? 2.5 : 0, dash: tried ? [6, 5] : [])))
        }
        .buttonStyle(.plain)
        .accessibilityHint(tried ? "" : "Tap to try the set on")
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
        withAnimation(.easeOut(duration: 0.2)) {
            trying = nil
            tryingSet = tryingSet == set ? nil : set
        }
        if tryingSet != nil {
            bump()
            react([(.surprised, .wide, false, 0.9), (.stand, .sparkle, false, 0.9)])
            note = "The whole \(set.name.lowercased()) look. How's it?"
        } else {
            note = nil
        }
    }

    private func wearSet(_ set: OutfitSet) {
        Haptics.tap()
        withAnimation(.easeOut(duration: 0.2)) {
            tryingSet = nil
            trying = nil
            store.wear(set: set)
        }
        GojSounds.shared.play(.outfitOn)
        bump()
        if !celebrateSet() {
            react([(.cheer(2), .happy, true, 1.3)])
            note = set.line
        }
    }

    private func buyRest(of set: OutfitSet) {
        guard store.buyRest(of: set) else { return }
        Haptics.success()
        Chime.shared.play()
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

    /// A whole set on for the first time: its bonus, confetti and a dance. Returns false if none.
    @discardableResult
    private func celebrateSet() -> Bool {
        guard let done = store.finishSetIfWorn() else { return false }
        Haptics.success()
        confetti += 1
        hearts += 1
        react([(.dance, .happy, true, 1.6), (.streak, .sparkle, true, 1.6), (.proud, .half, true, 1.2)])
        note = "\(done.name), complete. \(done.bonus) bonus stars."
        return true
    }

    /// The first tile of every row: nothing in this place.
    private var noneTile: some View {
        let empty = !look.contains { $0.slot == slot }
        return Button {
            Haptics.tap()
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
                    }
                }
                .overlay(alignment: .bottom) {
                    if !owned {
                        HStack(spacing: 2) {
                            GlossyIcon(name: "glossy-star", size: 12)
                            Text("\(piece.price)")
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
        if tried { return "\(piece.name), trying on, \(piece.price) stars." }
        return "\(piece.name), \(piece.price) stars. Tap to try on."
    }

    // MARK: Actions

    private func tap(_ piece: OutfitID) {
        Haptics.tap()
        if store.owns(piece) {
            withAnimation(.easeOut(duration: 0.2)) {
                if trying?.slot == piece.slot { trying = nil }
                store.wear(piece)
            }
            if store.isWearing(piece) {
                GojSounds.shared.play(.outfitOn)
                bump()
                if !celebrateSet() {
                    react([(.cheer(pets % 3), .happy, true, 1.3)])
                    note = "Looking cool."
                }
            } else {
                react([(.stand, .squint, false, 0.8)])
                note = "Back to basics."
            }
        } else if trying == piece {
            withAnimation(.easeOut(duration: 0.2)) { trying = nil }
            note = nil
        } else {
            withAnimation(.easeOut(duration: 0.2)) { trying = piece }
            bump()
            react([(.surprised, .wide, false, 0.9), (.stand, .sparkle, false, 0.9)])
            let short = piece.price - store.stars
            note = short > 0 ? "Just trying. \(short) more stars. No rush." : "How's this one?"
        }
    }

    private func buy(_ piece: OutfitID) {
        guard store.buy(piece) else { return }
        Haptics.success()
        Chime.shared.play()
        withAnimation(.easeOut(duration: 0.2)) {
            trying = nil
            if !store.isWearing(piece) { store.wear(piece) }   // straight on, so the buy shows
        }
        bump()
        confetti += 1
        hearts += 1
        if !celebrateSet() {
            react([(.dance, .happy, true, 1.5), (.proud, .half, true, 1.4)])
            note = "Ooh. Nice pick. Thank you."
        }
    }

    /// A tap on Mei: happy eyes or a wink, and hearts.
    private func pet() {
        Haptics.tap()
        pets += 1
        hearts += 1
        WheelSounds.shared.pet()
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
