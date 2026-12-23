import SwiftUI

/// Decorate Mei's room (pack 24, 2026-12-15): the closet's layout for the room. The room on a card
/// at the top, three spots as tabs (wall, by the window, floor) and their pieces as tiles. A piece
/// you own goes up or comes down with a tap; one you don't own is tried in the room first and the
/// bar buys it with stars. Opened from the closet and from Me. Shows in the room place only.
struct DecorateView: View {
    @EnvironmentObject private var store: HabitStore
    @Environment(\.dismiss) private var dismiss
    @AppStorage("goj.home.place") private var placeRaw = "room"

    @State private var spot = Decor.Spot.wall
    @State private var trying: Decor?
    @State private var note: String?
    @State private var showPlus = false
    @ObservedObject private var plus = MeiPlus.shared

    private let columns = Array(repeating: GridItem(.flexible(), spacing: 10), count: 4)
    private let part = DayPart.now
    @State private var shareFile: URL?
    @State private var reaction = ShopReaction()
    @State private var confetti = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotionShop
    // Shop animations (ShopFX.swift), as in the closet.
    @State private var tileFrames: [Decor: CGRect] = [:]
    @State private var roomFrame: CGRect = .zero
    @State private var starsFrame: CGRect = .zero
    @State private var flights: [ShopFlight] = []
    @State private var poofs: [(id: UUID, at: CGPoint)] = []
    @State private var shownStars: Int?
    @State private var newItem: NewItem?
    @State private var bought: Decor?
    // Shop motion (ShopMotion.swift).
    @Namespace private var tabs
    @State private var open = false              // the panel is up and the tiles have come in
    @State private var starBeat = 0
    @State private var buyBeat = 0
    @State private var jiggles: [Decor: Int] = [:]
    @State private var hearts = 0
    @State private var pets = 0

    /// What the room shows: what is up, with the piece being tried in its spot.
    private var look: [Decor] {
        // Just bought: it goes up when it has flown out of the "New!" card.
        guard let t = trying else { return store.roomDecor.filter { $0 != bought } }
        return store.roomDecor.filter { $0.spot != t.spot } + [t]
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
            ZStack {
                ForEach(flights) { ShopFlightView(flight: $0) }
                ForEach(poofs, id: \.id) { SparklePoof(at: $0.at) }
            }
            .allowsHitTesting(false)
            if let item = newItem {
                NewItemCard(item: item, space: "room") { from in
                    newItem = nil
                    if let piece = bought { putUpBought(piece, from: from) }
                }
                .zIndex(2)
            }
        }
        .coordinateSpace(.named("room"))
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .stageStops(covered: showPlus)
        .onAppear {
            guard !open else { return }
            open = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) { react([(.wave, .happy, true, 1.4)]) }
            #if DEBUG
            film()
            #endif
        }
        .task(id: showPlus || newItem != nil) {
            guard !showPlus, newItem == nil else { return }
            await ShopIdle.run(choosing: { false },
                               resting: { reaction.act == .stand && reaction.eyes == .open && flights.isEmpty }) { steps in
                // With something being tried, Mei looks over at it.
                if let t = trying { react([(.stand, glance(at: t), false, 1.4), (.stand, .sparkle, false, 0.8)]) } else { react(steps) }
            }
        }
        .task(id: trying) {
            guard trying != nil else { return }
            try? await Task.sleep(nanoseconds: 2_200_000_000)
            if !Task.isCancelled { buyBeat += 1 }
        }
        .fullScreenCover(isPresented: $showPlus, onDismiss: afterPlus) { PaywallView().environmentObject(store) }
        // Made a moment after opening, so the screen slides in without waiting for the picture.
        .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { shareFile = RoomShareCard.file(store: store) } }
        .onChange(of: store.roomDecor) { shareFile = RoomShareCard.file(store: store) }
    }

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
            Text("\(MeiName.shown)'s room")
                .font(Theme.font(20, .black, scales: false))
                .foregroundStyle(.white)
                .accessibilityAddTraits(.isHeader)
            Spacer()
            if let shareFile {
                ShareLink(item: shareFile, preview: SharePreview("Mei's room", image: Image("SplashCat"))) {
                    Image(systemName: "square.and.arrow.up")
                        .font(.system(size: 16, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(.white.opacity(0.24)))
                }
                .accessibilityLabel("Share \(MeiName.shown)'s room")
            }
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
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("room")) } action: { starsFrame = $0 }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(store.stars) stars")
        }
        .padding(.horizontal, 14)
        .padding(.top, 6)
    }

    // MARK: Stage: the room, from the high wall to the floor

    private var stage: some View {
        VStack(spacing: 8) {
            Spacer(minLength: 0)
            GeometryReader { geo in
                let k = geo.size.width / 1206
                ZStack(alignment: .topLeading) {
                    StillRoom(pieces: look, part: part, k: k, beats: jiggles)
                    GojDressed(wearing: store.worn, act: reaction.act, eyes: reaction.eyes, happy: reaction.happy, blush: reaction.blush)
                        .frame(width: 510 * k * 1.06, height: 540 * k * 1.06)
                        .offset(x: (603 - 270) * k, y: 1350 * k)
                }
                .offset(y: -960 * k)
            }
            .allowsHitTesting(false)            // the tall room picture reaches past the card; keep it off the X
            .aspectRatio(1206.0 / 980, contentMode: .fit)
            .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("room")) } action: { roomFrame = $0 }
            // The shadow belongs to a still shape behind the card: on the card itself it was blurred
            // again for every frame Mei moved in it.
            .background(RoundedRectangle(cornerRadius: 28, style: .continuous).fill(Theme.peri)
                .shadow(color: Theme.periShadow, radius: 10, x: 0, y: 8))
            // The room can be touched: Mei is petted, a piece that is up swings.
            .overlay {
                Color.clear.contentShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
                    .gesture(SpatialTapGesture().onEnded { touch($0.location) })
            }
            .overlay { RisingHearts(trigger: hearts) }
            .scaleEffect(open || reduceMotionShop ? 1 : 0.92)
            .animation(.spring(response: 0.5, dampingFraction: 0.72), value: open)
            .overlay { ConfettiBurst(trigger: confetti).allowsHitTesting(false) }
            .padding(.horizontal, 18)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(look.isEmpty ? "\(MeiName.shown)'s room, nothing up yet"
                                : "\(MeiName.shown)'s room with " + look.map { $0.name.lowercased() }.joined(separator: ", "))
            // No line under the room (owner, 2026-12-15), except the one that explains why Home won't show it.
            if placeRaw != "room" {
                Text("Shows when \(MeiName.shown)'s place is the room.")
                    .font(Theme.font(15, .heavy, scales: false))
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.center)
                    .frame(minHeight: 22)
                    .padding(.horizontal, 24)
            }
            buyBar
                .frame(height: 58)
                .padding(.bottom, 10)
        }
    }

    @ViewBuilder
    private var buyBar: some View {
        if let piece = trying {
            let short = store.price(of: piece) - store.stars
            HStack(spacing: 10) {
                Image(piece.rawValue).resizable().scaledToFit()
                    .frame(width: 32, height: 32)
                    .frame(width: 42, height: 42)
                    .background(Circle().fill(Theme.periWash))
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
        } else if newItem == nil, bought == nil, let deal = store.decorDeal() {
            DealBar(image: deal.rawValue, tile: Theme.periWash, name: deal.name, price: deal.price) { tryDeal(deal) }
        } else {
            Color.clear
        }
    }

    // MARK: Panel

    private var panel: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                ForEach(Decor.Spot.allCases, id: \.self) { tab($0) }
            }
            .padding(.horizontal, 14)
            .padding(.top, 14)
            ScrollView(showsIndicators: false) {
                LazyVGrid(columns: columns, spacing: 10) {
                    noneTile.pops(open, 0)
                    ForEach(Array(spot.pieces.enumerated()), id: \.element) { i, piece in
                        tile(piece).pops(open, shopStep(i + 1))
                    }
                }
                .id(spot)            // a new row of tiles comes in with each tab
                    .transition(.identity)
                .padding(.horizontal, 14)
                .padding(.top, 6)            // room for the month's tag
                .padding(.bottom, 24)
            }
        }
        .frame(height: 250)
        .animation(.spring(response: 0.34, dampingFraction: 0.8), value: spot)
        .background(
            UnevenRoundedRectangle(topLeadingRadius: 34, bottomLeadingRadius: 0,
                                   bottomTrailingRadius: 0, topTrailingRadius: 34, style: .continuous)
                .fill(.white)
                .padding(.bottom, -140)          // more white below, for the spring past its place
                .ignoresSafeArea(edges: .bottom)
        )
        .risesUp(open)
    }

    private func tab(_ s: Decor.Spot) -> some View {
        let on = s == spot
        let have = s.pieces.filter { store.owns($0) }.count
        return Button {
            Haptics.tap()
            spot = s
        } label: {
            VStack(spacing: -1) {
                Text(s.title)
                    .font(Theme.font(15, on ? .black : .heavy, scales: false))
                    .foregroundStyle(on ? Theme.action : Theme.muted)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                Text("\(have)/\(s.pieces.count)")
                    .font(Theme.font(11, .heavy, scales: false))
                    .foregroundStyle(Theme.muted)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Color.clear))
            .background {
                if on {
                    RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Theme.periWash)
                        .matchedGeometryEffect(id: "tab", in: tabs)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel("\(s.title), \(have) of \(s.pieces.count) owned")
        .accessibilityAddTraits(on ? [.isButton, .isSelected] : .isButton)
    }

    private var noneTile: some View {
        let empty = !look.contains { $0.spot == spot }
        return Button {
            Haptics.tap()
            flyBack(look.filter { $0.spot == spot })
            withAnimation(.easeOut(duration: 0.2)) {
                if trying?.spot == spot { trying = nil }
                store.clear(spot)
            }
            note = "A bit of empty space is nice too."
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
        .accessibilityLabel("Nothing here")
        .accessibilityAddTraits(empty ? [.isButton, .isSelected] : .isButton)
    }

    private func tile(_ piece: Decor) -> some View {
        let up = store.isPlaced(piece) && trying?.spot != piece.spot
        let tried = trying == piece
        let owned = store.owns(piece)
        return Button { tap(piece) } label: {
            Image(piece.rawValue).resizable().scaledToFit()
                .padding(12)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .named("room")) } action: { tileFrames[piece] = $0 }
                .frame(maxWidth: .infinity, maxHeight: .infinity)      // a wide picture still gets a square tile
                .aspectRatio(1, contentMode: .fit)
                .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Theme.periWash))
                .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .strokeBorder(Theme.action, style: StrokeStyle(lineWidth: up || tried ? 3 : 0, dash: tried ? [6, 5] : [])))
                .overlay(alignment: .topTrailing) {
                    if up {
                        Image(systemName: "checkmark")
                            .font(.system(size: 10, weight: .black))
                            .foregroundStyle(.white)
                            .frame(width: 20, height: 20)
                            .background(Circle().fill(Theme.action))
                            .offset(x: 4, y: -4)
                            .tickPops()
                    }
                }
                .overlay(alignment: .topLeading) {
                    if piece == Decor.ofMonth(), let day = piece.opens { MonthTag(day: day, short: true).offset(x: -4, y: -5) }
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
        .accessibilityLabel(up ? "\(piece.name), up. Tap to take down."
                            : owned ? "\(piece.name), owned. Tap to put up."
                            : MeiPlus.locks(piece) ? "\(piece.name), part of Mei Plus. Tap to try it."
                            : "\(piece.name), \(store.price(of: piece)) stars. Tap to try it.")
    }

    /// Today's deal: its tab opens and the piece flies from the bar into the room.
    private func tryDeal(_ piece: Decor) {
        spot = piece.spot
        tileFrames[piece] = CGRect(x: roomFrame.minX + 8, y: roomFrame.maxY + 16, width: 42, height: 42)
        tap(piece)
    }

    private func tap(_ piece: Decor) {
        Haptics.tap()
        if store.owns(piece) || store.isPlaced(piece) {
            if store.isPlaced(piece) {
                flyBack([piece])
                react([(.stand, .squint, false, 0.8)])
                withAnimation(.easeOut(duration: 0.2)) { store.place(piece) }
                note = "Taken down."
                return
            }
            fly(piece, from: tileFrames[piece]) {
                withAnimation(.easeOut(duration: 0.2)) {
                    if trying?.spot == piece.spot { trying = nil }
                    if !store.isPlaced(piece) { store.place(piece) }      // a quick second tap must not take it down again
                }
                jiggles[piece, default: 0] += 1
                note = "Cosy."
                react([(.cheer(1), .happy, true, 1.3)])
            }
        } else if trying == piece {
            flyBack([piece])
            withAnimation(.easeOut(duration: 0.2)) { trying = nil }
            note = nil
        } else {
            let short = store.price(of: piece) - store.stars
            fly(piece, from: tileFrames[piece]) {
                withAnimation(.spring(response: 0.38, dampingFraction: 0.72)) { trying = piece }
                jiggles[piece, default: 0] += 1
                if short > 0, !MeiPlus.locks(piece) { starBeat += 1 }
                react([(.point, .sparkle, false, 1.2)])
                note = MeiPlus.locks(piece) ? "Just looking. It comes with Mei Plus." : short > 0 ? "Just looking. \(short) more stars. No rush." : "Looks good there."
            }
        }
    }

    /// Back from the paywall: with Mei Plus, the piece being tried goes up for real.
    private func afterPlus() {
        guard plus.active, let piece = trying, store.owns(piece) else { return }
        withAnimation(.easeOut(duration: 0.2)) {
            trying = nil
            if !store.isPlaced(piece) { store.place(piece) }
        }
        react([(.dance, .happy, true, 1.5), (.proud, .half, true, 1.4)])
    }

    private func buy(_ piece: Decor) {
        let before = store.stars
        guard store.buy(piece) else { return }
        pay(from: before)
        withAnimation(.easeOut(duration: 0.2)) { trying = nil }
        bought = piece
        note = nil
        DispatchQueue.main.asyncAfter(deadline: .now() + (reduceMotionShop ? 0 : 0.5)) {
            newItem = NewItem(image: piece.rawValue, name: piece.name, button: "Put it up")
        }
    }

    /// After the "New!" card: the piece flies from the card to its place in the room, then the party.
    private func putUpBought(_ piece: Decor, from: CGPoint) {
        fly(piece, from: CGRect(x: from.x - 40, y: from.y - 40, width: 80, height: 80)) {
            withAnimation(.easeOut(duration: 0.2)) {
                bought = nil
                if !store.isPlaced(piece) { store.place(piece) }
            }
            jiggles[piece, default: 0] += 1
            confetti += 1
            react([(.dance, .happy, true, 1.5), (.proud, .half, true, 1.4)])
            note = "Home sweet home."
        }
    }

    // MARK: Shop animations

    /// Where a piece sits in the room card, in the screen's "room" space.
    private func landing(_ piece: Decor) -> CGPoint {
        let k = roomFrame.width / 1206
        let b = piece.box
        return CGPoint(x: roomFrame.minX + (b.x + b.w / 2) * k, y: roomFrame.minY + (b.y + b.h / 2 - 960) * k)
    }

    /// Mei's eyes toward a piece: the window side and the floor are on the left, the wall on the right.
    private func glance(at piece: Decor) -> GojHomeRig.Eyes { piece.box.x < 603 ? .lookL : .lookR }

    /// What comes down flies back to its tile.
    private func flyBack(_ pieces: [Decor]) {
        guard !reduceMotionShop, roomFrame != .zero else { return }
        for piece in pieces where piece.spot == spot {
            guard let home = tileFrames[piece], home.midY < UIScreen.main.bounds.height - 30 else { continue }
            let f = ShopFlight(image: piece.rawValue, from: landing(piece), to: CGPoint(x: home.midX, y: home.midY),
                               size: 60, endScale: 0.8, duration: 0.42)
            flights.append(f)
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.42) { flights.removeAll { $0.id == f.id } }
        }
    }

    /// A touch in the room, in the card's own points.
    private func touch(_ at: CGPoint) {
        let k = roomFrame.width / 1206
        guard k > 0 else { return }
        let p = CGPoint(x: at.x / k, y: at.y / k + 960)
        if let piece = look.last(where: { let b = $0.box
            return CGRect(x: b.x, y: b.y, width: b.w, height: b.h).insetBy(dx: -30, dy: -30).contains(p) }) {
            Haptics.tap()
            jiggles[piece, default: 0] += 1
            react([(.stand, glance(at: piece), false, 1.0)])
        } else if CGRect(x: 380, y: 1370, width: 450, height: 540).contains(p) {
            Haptics.purr()
            pets += 1
            hearts += 1
            react([(.stand, pets % 3 == 0 ? .wink : .happy, true, 1.2)])
        }
    }

    #if DEBUG
    /// `-debug.open room -debug.play shop`: each cue is the next step, to film the shop.
    private func film() {
        guard FilmCue.name == "shop" else { return }
        var n = 0
        FilmCue.wait {
            n += 1
            switch n {
            case 1: tap(.wallPhoto)
            case 2: buy(.wallPhoto)
            case 3: newItem = nil; putUpBought(.wallPhoto, from: CGPoint(x: 201, y: 400))
            case 4: spot = .floor
            case 5: tap(.floorPlant)
            case 6: touch(CGPoint(x: roomFrame.width * 0.8, y: roomFrame.width * 0.28))
            case 7: touch(CGPoint(x: roomFrame.width * 0.5, y: roomFrame.width * 0.55))
            default: tap(.floorPlant)
            }
        }
    }
    #endif

    /// The piece arcs from `source` to its place in the room, a poof where it lands, then `then`.
    private func fly(_ piece: Decor, from source: CGRect?, then: @escaping () -> Void) {
        guard !reduceMotionShop, let source, roomFrame != .zero else { then(); return }
        let to = landing(piece)
        let k = roomFrame.width / 1206
        react([(.stand, glance(at: piece), false, 0.8)])      // Mei follows it
        let endSize = max(piece.box.w, piece.box.h) * k
        let size = min(source.width, 70)
        let f = ShopFlight(image: piece.rawValue, from: CGPoint(x: source.midX, y: source.midY), to: to,
                           size: size, endScale: max(0.4, endSize / size), duration: 0.5)
        flights.append(f)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
            flights.removeAll { $0.id == f.id }
            let poof = (id: UUID(), at: to)
            poofs.append(poof)
            Haptics.tap()
            then()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) { poofs.removeAll { $0.id == poof.id } }
        }
    }

    /// Stars fly out of the counter into the room while the number ticks down from `before`.
    private func pay(from before: Int) {
        guard !reduceMotionShop, starsFrame != .zero, roomFrame != .zero else { return }
        let after = store.stars
        let count = min(8, max(4, (before - after) / 12))
        var ids: [UUID] = []
        for i in 0..<count {
            let f = ShopFlight(image: "glossy-star", glossy: true,
                               from: CGPoint(x: starsFrame.minX + 22, y: starsFrame.midY),
                               to: CGPoint(x: roomFrame.midX + CGFloat(i % 3 - 1) * 30, y: roomFrame.midY),
                               size: 22, endScale: 0.6, duration: 0.55, delay: Double(i) * 0.06)
            flights.append(f); ids.append(f.id)
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.55 + Double(count) * 0.06) {
            flights.removeAll { ids.contains($0.id) }
        }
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

    private func react(_ steps: [(GojHomeRig.Act, GojHomeRig.Eyes, Bool, Double)]) {
        ShopReaction.play($reaction, steps, reduceMotion: reduceMotionShop)
    }
}
