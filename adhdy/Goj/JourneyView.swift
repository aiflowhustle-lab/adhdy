import SwiftUI

/// Mei's journey as a world you look into (owner, 2026-12-25; the map itself is from 2026-12-09, the sea
/// from pack 32). It opens out of whatever was tapped (Home's paws bar, Me's tile): the drawn map lies on
/// the ground, the places stand up on it, and Mei hops along the road by the paws earned since it was last
/// open. A tap on a place takes her there. The moving parts are in `JourneyWorld.swift`.
/// Debug: `-debug.journey 3,15` (15 paws into the fourth trip), `-debug.journeySeen 2.6` (where she was last).
struct JourneyView: View {
    /// What it grows out of, on the screen; without it the page simply opens.
    var from: CGRect?
    /// Opened by the tick that finished a trip: Mei arrives, the gift opens by itself, then back Home.
    var arriving = false
    /// Test animations: made-up progress, and nothing is saved.
    var demo: JourneyWorld.State?

    static let seenKey = "goj.journey.seen"

    @EnvironmentObject private var store: HabitStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var world = JourneyWorld()
    @State private var paper = JourneyPaper()
    @State private var postcard: Souvenir?
    @State private var gift: GojMoment?
    @State private var here = false             // the buttons are in
    @State private var ready = false            // the map's picture is
    @State private var leaving = false
    @State private var dragging = false
    @State private var asked = false            // the next stop was tapped: how far it is
    @State private var opened: Int?             // the demo's opened gifts
    @State private var whole = CGRect.zero
    @AppStorage("goj.journey.walked") private var walked = false

    private var state: JourneyWorld.State {
        if let demo { var s = demo; s.cards = max(s.cards, opened ?? 0); return s }
        #if DEBUG
        if let forced = UserDefaults.standard.string(forKey: "debug.journey") {
            let n = forced.split(separator: ",").compactMap { Int($0) }
            let trips = n.first ?? 0, paws = n.count > 1 ? n[1] : 0
            return .init(trips: trips, cards: max(n.count > 2 ? n[2] : trips, opened ?? 0), paws: paws, found: Trip.dotsPassed(paws: paws, trip: trips))
        }
        #endif
        return .init(trips: store.tripIndex, cards: store.souvenirs.count, paws: store.paws, found: store.dotsFound)
    }
    private var made: Bool {
        #if DEBUG
        if UserDefaults.standard.string(forKey: "debug.journey") != nil { return true }
        #endif
        return demo != nil
    }
    private var lastSeen: Double? {
        #if DEBUG
        if let s = UserDefaults.standard.string(forKey: "debug.journeySeen") { return Double(s) }
        #endif
        if let demo { return max(0, demo.way - 0.62) }
        return UserDefaults.standard.object(forKey: Self.seenKey) as? Double
    }
    private var count: Int { Souvenir.all.count }
    private var done: Bool { state.trips >= count }

    var body: some View {
        ZStack {
            GeometryReader { geo in
                let small = from.map { $0.offsetBy(dx: -whole.minX, dy: -whole.minY) } ?? CGRect(origin: .zero, size: geo.size)
                TimelineView(Beat(fps: world.quick ? 60 : 30, paused: !ready || postcard != nil || gift != nil || scenePhase != .active)) { beat in
                    let _ = move(beat.date, geo.size)
                    ZStack {
                        Canvas { g, _ in
                            _ = beat.date
                            let scene = JourneyScene(world: world)
                            scene.sky(g); scene.ground(g, paper); scene.draw(g)
                        }
                        // For the first moment it is still the bar it grows out of.
                        Theme.pill.opacity(from == nil ? 0 : max(0, 1 - world.door * 5))
                    }
                    .clipShape(Door(small: small, open: world.door))
                    .opacity(from == nil ? 1 : min(1, world.door * 12))
                }
                .contentShape(Rectangle())
                .gesture(touch)
                .readFrame { whole = $0 }
            }
            .ignoresSafeArea()
            .accessibilityElement()
            .accessibilityChildren { spoken }
            controls
        }
        .onAppear(perform: enter)
        .onDisappear { if !made { remember() } }
        .onChange(of: world.arrived) { _, place in if place != nil { arrivedThere() } }
        .fullScreenCover(item: $postcard) { PostcardView(souvenir: $0) }
        .fullScreenCover(item: $gift) { moment in
            GojMomentView(moment: moment, openGift: openGift, done: giftDone)
        }
    }

    private func move(_ date: Date, _ size: CGSize) {
        world.size = size
        world.step(to: date)
    }

    /// The part of the page that shows: the bar at first, then the whole screen.
    private struct Door: Shape {
        var small: CGRect, open: Double
        func path(in r: CGRect) -> Path {
            guard open < 1 else { return Path(r) }
            let k = CGFloat(open), round = (small.height / 2) * (1 - k) + 54 * k * (1 - k) * 2
            func m(_ a: CGFloat, _ b: CGFloat) -> CGFloat { a + (b - a) * k }
            return Path(roundedRect: CGRect(x: m(small.minX, r.minX), y: m(small.minY, r.minY), width: m(small.width, r.width), height: m(small.height, r.height)),
                        cornerRadius: round, style: .continuous)
        }
    }

    // MARK: Buttons

    private var controls: some View {
        VStack(spacing: 0) {
            sign.offset(y: here ? 0 : -40)
            Spacer()
            VStack(spacing: 12) {
                if let words {
                    Text(words)
                        .font(Theme.font(17, .black))
                        .multilineTextAlignment(.center)
                        .onPill()
                        .id(words)
                        .transition(.scale(scale: 0.8).combined(with: .opacity))
                }
                HStack(spacing: 10) {
                    if let place = world.visiting {
                        big("Back to the road", strong: false) { world.goBack() }
                        big(place > state.cards ? "Open the gift" : "See the postcard", strong: true) { look(at: place) }
                    } else if let place = world.arrived, !arriving {
                        big(place > state.cards ? "Open the gift" : "See the postcard", strong: true) { look(at: place) }
                    } else if world.strayed {
                        big("Back to \(MeiName.shown)", strong: false) { Haptics.tap(); world.backToMei() }
                            .frame(maxWidth: 230)
                    }
                }
            }
            .animation(reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.74), value: world.visiting)
            .animation(reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.74), value: world.arrived)
            .animation(.easeOut(duration: 0.2), value: world.strayed)
            .animation(.easeOut(duration: 0.2), value: asked)
            .padding(.horizontal, 24)
            .padding(.bottom, Phone.small ? 14 : 8)
            .offset(y: here ? 0 : 60)
        }
        .opacity(here ? 1 : 0)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    /// One line over the buttons, only when there is something to say.
    private var words: String? {
        if let place = world.visiting { return Souvenir.all[place - 1].place }
        if let place = world.arrived { return "\(MeiName.shown) reached \(Souvenir.all[place - 1].place)!" }
        if asked { return headline }
        if !walked, !world.busy, !world.strayed { return "Swipe to look around" }
        return nil
    }

    /// The title on the paper banner (owner, 2026-12-09).
    private var sign: some View {
        Image("JourneySign")
            .resizable()
            .frame(width: 270, height: 90)
            .overlay {
                Text("\(MeiName.shown)'s journey")
                    .font(Theme.font(20, .black, scales: false))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .frame(maxWidth: 190)
                    .offset(y: 3)
                    .accessibilityLabel("\(MeiName.shown)'s journey. \(headline)")
                    .accessibilityAddTraits(.isHeader)
            }
            .frame(maxWidth: .infinity)
            .overlay(alignment: .topLeading) {
                Button(action: leave) { round("xmark") }
                    .accessibilityLabel("Close")
                    .padding(.leading, 12)
                    .padding(.top, 24)
            }
            // Once Mei has crossed the sea, the other map is one tap away.
            .overlay(alignment: .topTrailing) {
                if state.trips >= Souvenir.perMap, !world.busy {
                    Button(action: turn) { round("map.fill") }
                        .accessibilityLabel(world.page == 0 ? "See the second map" : "See the first map")
                        .padding(.trailing, 12)
                        .padding(.top, 24)
                }
            }
    }
    private func round(_ symbol: String) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 17, weight: .heavy))
            .foregroundStyle(Theme.ink)
            .frame(width: 44, height: 44)
            .background(Circle().fill(Theme.pill))
            .contentShape(Circle())
    }
    private func big(_ words: String, strong: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(words)
                .font(Theme.font(17, .black))
                .foregroundStyle(strong ? Color.white : Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(Capsule().fill(strong ? Theme.action : Color.white.opacity(0.92)))
        }
        .buttonStyle(PressScale())
        .transition(.scale(scale: 0.8).combined(with: .opacity))
    }

    private var headline: String {
        if done { return "All twenty places. What a traveller." }
        let left = max(0, Trip.cost(state.trips) - state.paws)
        let place = Souvenir.all[state.trips].place
        if state.paws == 0 { return "Next stop: \(place)" }
        return left == 1 ? "1 paw to \(place)" : "\(left) paws to \(place)"
    }

    /// The same world for VoiceOver: where Mei is, the places, what was found.
    @ViewBuilder private var spoken: some View {
        Text(headline)
        ForEach(1...Souvenir.perMap, id: \.self) { i in
            let place = world.before + i
            if place <= state.trips {
                Button("\(Souvenir.all[place - 1].place). " + (place > state.cards ? "Open the gift" : "Open the postcard")) { look(at: place) }
            } else if place == state.trips + 1 {
                Text("Next stop: \(Souvenir.all[place - 1].place)")
            }
        }
        ForEach(world.finds(), id: \.self) { id in
            Text("\(MeiName.shown) found \(RoadFind(trip: id / Trip.dots, dot: id % Trip.dots).thing)")
        }
    }

    // MARK: The finger

    private var touch: some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .local)
            .onChanged { v in
                guard here, !leaving, !world.busy else { return }
                if !dragging {
                    guard abs(v.translation.height) > 8 else { return }
                    dragging = true
                    if !walked { withAnimation(.easeOut(duration: 0.3)) { walked = true } }
                }
                world.drag(v.translation.height)
            }
            .onEnded { v in
                defer { dragging = false }
                guard here, !leaving else { return }
                if dragging { return world.drop(v.predictedEndTranslation.height - v.translation.height) }
                if hypot(v.translation.width, v.translation.height) < 12 { tap(v.location) }
            }
    }
    private func tap(_ p: CGPoint) {
        guard !world.busy else { return }
        switch world.touch(p) {
        case .mei: world.pat()
        case .place(let i):
            world.arrivalRead()
            if world.visiting == i { look(at: i) } else if world.meiIsHere { world.go(to: i) } else { world.knock(i); look(at: i) }
        case .next:
            world.knock(state.trips + 1)
            asked = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) { asked = false }
        case .find(let id): world.tell(find: world.told?.find == id ? nil : id)
        case .nothing: world.tell(find: nil)
        }
    }

    // MARK: Coming, the gift, going

    private func enter() {
        world.still = reduceMotion
        world.coat = .current
        world.wear = store.worn.clothes
        #if DEBUG
        if let forced = UserDefaults.standard.string(forKey: "debug.gojWear") { world.wear = forced.split(separator: ",").compactMap { OutfitID(rawValue: String($0)) }.clothes }
        #endif
        world.part = .now
        world.size = UIScreen.main.bounds.size
        world.feel = { kind in
            switch kind {
            case .step: Haptics.slice()
            case .firm: Haptics.typeTick()
            case .big: Haptics.success()
            case .purr: Haptics.purr()
            }
        }
        Haptics.prepareType(); Haptics.prepareSlice()
        world.begin(state, from: lastSeen)
        world.shut(from != nil)
        // The map's picture is unpacked first, or the page would open on bare ground.
        paper.ready(world.page) {
            ready = true
            world.open(from: from != nil)
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8).delay(reduceMotion || from == nil ? 0.1 : 0.4)) { here = true }
        }
        #if DEBUG
        if FilmCue.name == "journey" { film() }
        #endif
    }
    private func arrivedThere() {
        guard arriving else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.3) {
            if !leaving, gift == nil, let place = world.arrived { look(at: place) }
        }
    }
    /// The postcard, or the gift that still waits there.
    private func look(at place: Int) {
        Haptics.tap()
        if place > state.cards {
            let trips = state.trips
            gift = .trip(trips: trips, stars: made ? Trip.stars(trips - 1) : store.giftStars,
                         souvenir: (1...count).contains(trips) ? Souvenir.all[trips - 1] : nil)
        } else { postcard = Souvenir.all[place - 1] }
        world.arrivalRead()
    }
    private func openGift() {
        if made { opened = state.trips } else { store.openGifts() }
        world.refresh(state)
    }
    private func giftDone() {
        gift = nil
        if arriving { DispatchQueue.main.asyncAfter(deadline: .now() + 0.55, execute: leave) }
    }
    private func turn() {
        Haptics.typeTick()
        let to = world.page == 0 ? 1 : 0
        paper.ready(to) { world.turnPage(to) }
    }
    private func remember() { UserDefaults.standard.set(max(world.seen, world.meiIsHere ? 0 : lastSeen ?? 0), forKey: Self.seenKey) }

    private func leave() {
        guard !leaving else { return }
        leaving = true
        Haptics.tap()
        if !made { remember() }
        guard from != nil, !reduceMotion else { return dismiss() }
        world.close()
        withAnimation(.easeIn(duration: 0.16)) { here = false }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.46) {
            var quiet = Transaction()
            quiet.disablesAnimations = true
            withTransaction(quiet) { dismiss() }
        }
    }

    #if DEBUG
    /// `-debug.play journey`: each cue is the next thing a person would do.
    private func film() {
        var cue = 0
        FilmCue.then {
            guard here else { return }
            cue += 1
            walked = true
            let last = min(state.trips, world.before + Souvenir.perMap)
            switch cue {
            case 1: swipe(330, 0.3, flick: 420)
            case 2: Haptics.tap(); world.backToMei()
            case 3: world.arrivalRead(); world.go(to: max(world.before + 1, last - 2))
            case 4: world.goBack()
            case 5: world.pat()
            default: leave()
            }
        }
    }
    private func swipe(_ dy: Double, _ seconds: Double, flick: Double) {
        let steps = Int(seconds * 60)
        for n in 1...steps {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(n) / 60) {
                world.drag(dy * Ease.inOutSine(Double(n) / Double(steps)))
                if n == steps { world.drop(flick) }
            }
        }
    }
    #endif
}
