import SwiftUI

extension GardenThing {
    /// The ones that were seen arriving, on this phone.
    static let key = "goj.garden.things"
    static var known: Set<Int> {
        get { Set(UserDefaults.standard.array(forKey: key) as? [Int] ?? []) }
        set { UserDefaults.standard.set(newValue.sorted(), forKey: key) }
    }
}

/// Mei's garden as a card on Me and on Good things: the newest flowers sway, Mei stands beside them,
/// and a tap lets the card grow into the whole garden (the same world, so nothing is cut).
struct GardenCard: View {
    /// Tells the screen around it that the garden is open.
    var open: Binding<Bool> = .constant(false)
    /// What today's bud does. Without it the garden opens the page to write.
    var write: (() -> Void)?

    @EnvironmentObject private var store: HabitStore
    @StateObject private var world = GardenWorld()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.stageCovered) private var covered
    @Environment(\.scenePhase) private var scenePhase
    @State private var frame = CGRect.zero
    @State private var visiting = false
    @State private var goWrite = false
    static let height: CGFloat = 240

    private var seen: Bool { frame.maxY > 0 && frame.minY < UIScreen.main.bounds.height }

    var body: some View {
        Button(action: enter) {
            TimelineView(Beat(fps: 30, paused: covered || visiting || !seen || reduceMotion || scenePhase != .active)) { beat in
                Canvas { g, size in
                    world.step(to: beat.date)
                    if !visiting { GardenScene(world: world, size: size, card: CGRect(origin: .zero, size: size)).draw(g) }
                }
            }
            .frame(height: Self.height)
            .overlay(alignment: .topLeading) {
                // Always there: put in again when the garden closes, they slid into their place.
                GardenCardWords(count: store.goodThings.count, waiting: store.goodThingToday == nil)
                    .opacity(visiting ? 0 : 1)
                    .animation(nil, value: visiting)
            }
            .contentShape(RoundedRectangle(cornerRadius: GardenScene.round, style: .continuous))
        }
        .buttonStyle(PressScale())
        .readFrame { frame = $0 }
        .accessibilityLabel("Good things. " + (store.goodThings.count == 1 ? "1 flower" : "\(store.goodThings.count) flowers") + " in \(MeiName.shown)'s garden")
        .accessibilityHint("Opens the garden")
        .onAppear(perform: plant)
        .onChange(of: store.goodThings) { _, _ in if !visiting { plant() } }
        .onChange(of: store.worn) { _, _ in plant() }
        .fullScreenCover(isPresented: $visiting, onDismiss: {
            open.wrappedValue = false
            plant()
            if goWrite { goWrite = false; write?() }
        }) {
            GardenView(world: world, card: frame, write: write == nil ? nil : { goWrite = true })
                .environmentObject(store)
                .environment(\.stageCovered, false)
                .presentationBackground(.clear)
        }
        #if DEBUG
        // `-debug.play gardencard`: the first cue opens it.
        .onAppear { if FilmCue.name?.hasPrefix("gardencard") == true { FilmCue.wait { enter() } } }
        #endif
    }

    private func plant() {
        world.still = reduceMotion
        world.known = GardenThing.known
        world.plant(store.goodThings, waiting: store.goodThingToday == nil, wear: store.worn.clothes)
    }

    private func enter() {
        guard !visiting else { return }
        Haptics.typeTick()
        open.wrappedValue = true
        // It does not slide up: the card itself grows.
        var quiet = Transaction()
        quiet.disablesAnimations = true
        withTransaction(quiet) { visiting = true }
    }
}

/// The words on the card. The garden has them too, for the moment in which they fade.
private struct GardenCardWords: View {
    var count: Int
    var waiting: Bool

    var body: some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 6) {
                Text("Good things")
                    .font(Theme.font(24, .black))
                    .foregroundStyle(Theme.onBlue)
                Text(waiting ? "One good thing today?" : count == 1 ? "1 flower" : "\(count) flowers")
                    .font(Theme.font(14, .heavy))
                    .onPill()
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.system(size: 14, weight: .black))
                .foregroundStyle(Theme.ink)
                .frame(width: 34, height: 34)
                .background(Circle().fill(Theme.pill))
        }
        .padding(18)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityHidden(true)
    }
}

/// The garden without a card: Test animations (with made-up flowers) and `-debug.open garden`.
struct GardenDemo: View {
    var count: Int?
    @StateObject private var world = GardenWorld()
    @State private var made: [GoodThing]?
    var body: some View {
        GardenView(world: world, card: nil, things: count == nil ? nil : made ?? GardenWorld.sample(count ?? 0))
            .onAppear { if let count { made = GardenWorld.sample(count) } }
    }
}

/// The whole garden. Swipe to walk, tap a flower to go to it, or let Mei show you a good one.
struct GardenView: View {
    @ObservedObject var world: GardenWorld
    /// Where the card is on the screen; without one the garden simply is there.
    let card: CGRect?
    /// Test animations: these flowers, and nothing is saved.
    var things: [GoodThing]?
    var waiting = false
    var write: (() -> Void)?

    @EnvironmentObject private var store: HabitStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @AppStorage("goj.garden.walked") private var walked = false
    @State private var here = false
    @State private var writing = false
    @State private var leaving = false
    @State private var whole = CGRect.zero
    @State private var from: CGPoint?
    private static var entered = false          // the long look over the garden: once for each time the app is opened

    private var all: [GoodThing] { things ?? store.goodThings }
    private var isWaiting: Bool { things == nil ? store.goodThingToday == nil : waiting }
    private var months: [(name: String, first: Int)] {
        var out: [(String, Int)] = [], last = ""
        for (n, t) in all.enumerated() {
            let name = t.date.formatted(.dateTime.month(.wide).year())
            if name != last { out.append((name, n)); last = name }
        }
        return out
    }

    var body: some View {
        ZStack {
            GeometryReader { geo in
                let place = card.map { $0.offsetBy(dx: -whole.minX, dy: -whole.minY) } ?? CGRect(origin: .zero, size: geo.size)
                TimelineView(Beat(fps: world.moving ? 60 : 30, paused: writing || scenePhase != .active)) { beat in
                    Canvas { g, size in
                        world.step(to: beat.date)
                        GardenScene(world: world, size: size, card: place).draw(g)
                    }
                }
                .contentShape(Rectangle())
                .gesture(touch(GardenScene(world: world, size: geo.size, card: place)))
                .readFrame { whole = $0 }
                if let card, whole != .zero {
                    GardenCardWords(count: all.count, waiting: isWaiting)
                        .frame(width: card.width, height: card.height, alignment: .top)
                        .offset(x: place.minX, y: place.minY)
                        .opacity(here ? 0 : 1)
                        .allowsHitTesting(false)
                }
            }
            .ignoresSafeArea()
            .accessibilityElement()
            .accessibilityChildren {
                ForEach(all.reversed()) { t in Text("\(t.text). \(GoodThingView.day(t.date))") }
            }
            controls
        }
        .opacity(reduceMotion && !here ? 0 : 1)
        .onAppear(perform: enter)
        .fullScreenCover(isPresented: $writing, onDismiss: plant) {
            GoodThingView(inGarden: true).environmentObject(store)
        }
    }

    // MARK: Buttons

    /// One quiet line over the buttons: what just came, how to walk, or that the next flower brings something.
    private var hint: String? {
        if world.flying { return nil }
        if let news = world.news { return news.line }
        let more = all.count < GardenThing.allCases.count
        if world.atBud { return more ? "This one brings a surprise." : nil }
        if !walked, all.count > 1 { return "Swipe to walk" }
        return more && !isWaiting && !world.here.later ? "The next one brings a surprise." : nil
    }

    private var controls: some View {
        VStack(spacing: 0) {
            HStack {
                Button(action: leave) { round("xmark") }
                    .accessibilityLabel("Close")
                Spacer()
                Text("\(MeiName.shown)'s garden")
                    .font(Theme.font(22, .black))
                    .foregroundStyle(Theme.onBlue)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                if months.count > 1 {
                    Menu {
                        ForEach(months.reversed(), id: \.first) { month in
                            Button(month.name) { world.fly(to: month.first) }
                        }
                    } label: { round("calendar") }
                        .accessibilityLabel("Go to a month")
                } else { Color.clear.frame(width: 44, height: 44) }
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .offset(y: here ? 0 : -30)
            Spacer()
            VStack(spacing: 10) {
                if let hint {
                    Text(hint)
                        .font(Theme.font(15, .heavy))
                        .onPill()
                        .id(hint)
                        .transition(.scale(scale: 0.9).combined(with: .opacity))
                }
                HStack(spacing: 10) {
                    let some = all.count + (isWaiting ? 1 : 0) > 1
                    if some { arrow("chevron.left", "Earlier good thing", on: world.here.earlier) { world.next(-1) } }
                    if world.atBud {
                        big(all.isEmpty ? "Plant the first one" : "Tell \(MeiName.shown)", strong: true, action: tell)
                            .transition(.scale(scale: 0.8).combined(with: .opacity))
                    } else if all.count >= 3 {
                        big("Show me a good one", strong: true, action: show)
                            .opacity(world.flying ? 0.55 : 1)
                            .scaleEffect(world.flying ? 0.96 : 1)
                            .disabled(world.flying)
                    } else { Spacer(minLength: 0) }
                    if world.atBud, all.count >= 3 {
                        arrow("sparkles", "Show me a good one", on: !world.flying, action: show)
                    } else if some { arrow("chevron.right", "Later good thing", on: world.here.later) { world.next(1) } }
                }
            }
            .animation(reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.72), value: world.atBud)
            .animation(.easeOut(duration: 0.2), value: world.flying)
            .animation(reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.72), value: hint)
            .padding(.horizontal, 18)
            .padding(.bottom, Phone.small ? 12 : 6)
            .offset(y: here ? 0 : 60)
        }
        .opacity(here ? 1 : 0)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
    }

    private func round(_ symbol: String) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 17, weight: .bold))
            .foregroundStyle(Theme.ink)
            .frame(width: 44, height: 44)
            .background(Circle().fill(Theme.pill))
            .contentShape(Circle())
    }
    private func arrow(_ symbol: String, _ name: String, on: Bool, action: @escaping () -> Void) -> some View {
        Button {
            withAnimation(.easeOut(duration: 0.2)) { walked = true }
            action()
        } label: {
            Image(systemName: symbol)
                .font(.system(size: 19, weight: .black))
                .foregroundStyle(Theme.action)
                .frame(width: 56, height: 56)
                .background(Circle().fill(Color.white))
                .contentShape(Circle())
        }
        .buttonStyle(PressScale())
        .disabled(!on)
        .opacity(on ? 1 : 0.4)
        .accessibilityLabel(name)
    }
    private func show() {
        withAnimation(.easeOut(duration: 0.2)) { walked = true }
        world.surprise()
    }
    private func big(_ words: String, strong: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(words)
                .font(Theme.font(18, .black))
                .foregroundStyle(strong ? Theme.action : Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
                .padding(.horizontal, 10)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .background(Capsule().fill(strong ? Color.white : Theme.pill))
        }
        .buttonStyle(PressScale())
    }

    // MARK: The finger

    private func touch(_ scene: GardenScene) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .local)
            .onChanged { v in
                guard !leaving else { return }
                if from == nil {
                    guard abs(v.translation.width) > 5 else { return }
                    from = v.location
                    if !walked { withAnimation(.easeOut(duration: 0.3)) { walked = true } }
                }
                if let from { world.drag((v.location.x - from.x) * 402 / max(320, scene.size.width)) }
            }
            .onEnded { v in
                guard !leaving else { from = nil; return }
                if from != nil {
                    from = nil
                    world.drop((v.predictedEndTranslation.width - v.translation.width) * 402 / max(320, scene.size.width))
                }
                // A finger never lands quite still: a small slip is a tap too.
                if here, hypot(v.translation.width, v.translation.height) < 14, world.tap(scene.stage(v.location)) { tell() }
            }
    }

    // MARK: Coming, writing, going

    private func plant() {
        world.still = reduceMotion
        if things == nil { world.known = GardenThing.known; world.brought = { GardenThing.known.insert($0) } }
        world.plant(all, waiting: isWaiting, wear: store.worn.clothes)
    }
    private func enter() {
        world.feel = { kind in
            switch kind {
            case .bloom: Haptics.slice()
            case .firm: Haptics.typeTick()
            case .purr: Haptics.purr()
            }
        }
        Haptics.prepareType(); Haptics.prepareSlice()
        plant()
        world.enter(from: card != nil, first: !Self.entered)
        let wait = reduceMotion || Self.entered ? 0.25 : 0.8
        Self.entered = true
        withAnimation(.spring(response: 0.5, dampingFraction: 0.8).delay(card == nil ? 0.3 : wait)) { here = true }
        #if DEBUG
        if FilmCue.name?.hasPrefix("garden") == true { film() }
        #endif
    }
    private func tell() {
        Haptics.typeTick()
        guard things == nil else { return }
        if let write { write(); leave() } else { writing = true }
    }
    private func leave() {
        guard !leaving else { return }
        leaving = true
        Haptics.tap()
        guard card != nil, !reduceMotion else {
            withAnimation(.easeOut(duration: 0.2)) { here = false }
            DispatchQueue.main.asyncAfter(deadline: .now() + (reduceMotion ? 0.22 : 0)) { gone(quietly: reduceMotion) }
            return
        }
        world.leave()
        withAnimation(.easeIn(duration: 0.16)) { here = false }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.56) { gone(quietly: true) }
    }
    private func gone(quietly: Bool) {
        var t = Transaction()
        t.disablesAnimations = quietly
        world.left()
        withTransaction(t) { dismiss() }
    }

    #if DEBUG
    /// `-debug.play garden`: each cue is the next thing a person would do. `gardencard` opens the card first.
    private func film() {
        var cue = 0
        FilmCue.then {
            guard here || cue > 0 else { return }
            if FilmCue.name == "gardencardleave" { return leave() }
            if FilmCue.name == "gardenwrite" { return tell() }
            if FilmCue.name == "gardenthings" {
                // Touch what stands here, then on to the one before.
                cue += 1; walked = true
                guard cue % 2 == 1, let t = GardenThing(rawValue: world.focus) else { return world.next(-1) }
                let q = world.thingSpot(world.focus)
                _ = world.tap(CGPoint(x: q.at.x + t.box.midX * q.size, y: q.at.y + (t.box.maxY - 14) * q.size))
                return
            }
            cue += 1
            walked = true
            switch cue {
            case 1: swipe(330, 0.26, flick: 700)
            case 2: swipe(-150, 0.5, flick: 0)
            case 3: world.surprise()
            case 4: _ = world.tap(world.spot(world.flowers[world.focus].x, 560, world.flowers[world.focus].depth))
            case 5: world.surprise()
            case 6: _ = world.tap(world.spot(world.mei.x, 560, world.mei.depth))
            default: leave()
            }
        }
    }
    private func swipe(_ dx: Double, _ seconds: Double, flick: Double) {
        let steps = Int(seconds * 60)
        for n in 1...steps {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(n) / 60) {
                world.drag(dx * Ease.inOutSine(Double(n) / Double(steps)))
                if n == steps { world.drop(flick) }
            }
        }
    }
    #endif
}
