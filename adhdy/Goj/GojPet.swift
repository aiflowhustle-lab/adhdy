import SwiftUI

/// Goj in Home's sky scene. Standing as usual he is `GojHomeRig`: his parts, so the tail sways, an ear
/// flicks, the arm with the sunglasses swings and only his eyes change (owner's parts, 2026-12-09).
/// Every other pose is one of sixteen whole pictures of the same size (design/goj-frames) on top of
/// each other, shown by opacity, so a swap never flickers; the parts stacked are the idle picture to
/// the pixel, so going from one to the other does not jump.
/// Idle: now and then he blinks, looks around or down at the list, flicks an ear or gets sleepy.
/// Tap ("Pet Goj"): happy face, a hop and three floating hearts.
/// `cheering` (a task was just ticked) shows the cheer face and holds the idle actions.
/// `cheerFace` picks which of the three cheers that is. `playID` + `playSteps`: HomeView bumps the id to
/// play a short scene (a wave, a dance). `sleepy`: asleep at night until tapped or a task is ticked.
/// `resting`: sits with the moon (a past rest day). `nudge`: points at the cards once after a while.
/// HomeView adds the breathing, the cheer bounce and the shadow around this view.
struct GojPet: View {
    var cheering: Bool
    var cheerFace: Face = .cheer
    var playID = 0
    var playSteps: [(Face, Double)] = []
    var sleepy = false
    var resting = false
    var nudge = false
    /// The outfit Goj has on (owner's four layers, 2026-12-09, design/goj-outfits): drawn over him on
    /// the frames where his body stands as in the idle one; the rug lies under his feet all the time.
    var wearing: [OutfitID] = []

    /// Frames whose body matches the idle frame, so a clothing layer sits right.
    private static let wearable: Set<Face> = [.idle, .blink, .sleepy, .lookL, .lookR, .lookDown, .ear, .happy,
                                              .wink, .surprised, .wave, .point, .streak, .proud]
    /// Faces drawn from his parts (GojHomeRig), not from a whole picture.
    private static let rigged: Set<Face> = [.idle, .blink, .sleepy, .lookL, .lookR, .lookDown, .ear, .happy,
                                            .cheer, .cheer2, .cheer3, .dance1, .dance2, .proud, .streak,
                                            .wave, .wink,
                                            .yawn, .stretch, .sleep, .rest, .surprised, .point, .miss]
    private static let pictures = Face.allCases.filter { !rigged.contains($0) }
    private var worn: [OutfitID] {
        #if DEBUG
        if let forced = UserDefaults.standard.string(forKey: "debug.gojWear") {
            return forced.split(separator: ",").compactMap { OutfitID(rawValue: String($0)) }
        }
        #endif
        return wearing
    }

    enum Face: String, CaseIterable {
        case idle = "Idle", blink = "Blink", sleepy = "Sleepy", lookL = "LookL", lookR = "LookR",
             ear = "Ear", happy = "Happy", cheer = "Cheer",
             cheer2 = "Cheer2", cheer3 = "Cheer3", dance1 = "Dance1", dance2 = "Dance2", miss = "Miss",
             point = "Point", proud = "Proud", rest = "Rest", sleep = "Sleep", streak = "Streak",
             stretch = "Stretch", surprised = "Surprised", wave = "Wave", wink = "Wink", yawn = "Yawn",
             lookDown = "LookDown"          // parts only: there is no whole picture of it
        var asset: String { "GojHome" + rawValue }
    }

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    @State private var face: Face = .idle
    @State private var faceTask: Task<Void, Never>?
    @State private var onScreen = false
    @State private var petStart: Date?       // drives the hop and the hearts

    private var active: Bool { onScreen && scenePhase == .active }
    @State private var woke = false          // tapped or cheered awake tonight
    @State private var nudged = false
    @State private var idleTicks = 0
    @State private var earFlicks = 0

    private var rigEyes: GojHomeRig.Eyes {
        switch shown {
        case .blink: return .closed
        case .sleepy: return .half
        case .lookL: return .lookL
        case .lookR: return .lookR
        case .lookDown: return .down
        case .happy, .cheer, .cheer2, .dance1, .dance2, .streak: return .happy
        case .cheer3, .wink: return .wink
        case .proud, .rest, .point: return .half
        case .stretch: return .happy
        case .sleep: return .closed
        case .yawn: return .squint
        case .surprised: return .wide
        case .miss: return .sparkle
        default: return .open
        }
    }

    /// What the rig acts out for the face showing.
    private var rigAct: GojHomeRig.Act {
        switch shown {
        case .cheer: return .cheer(0)
        case .cheer2: return .cheer(1)
        case .cheer3: return .cheer(2)
        case .dance1, .dance2: return .dance
        case .proud: return .proud
        case .streak: return .streak
        case .wave: return .wave
        case .yawn: return .yawn
        case .stretch: return .stretch
        case .sleep: return .sleep
        case .rest: return .rest
        case .surprised: return .surprised
        case .point: return .point
        case .miss: return .miss
        default: return .stand
        }
    }

    /// The face he rests on between actions.
    private var base: Face {
        if sleepy && !woke { return .sleep }
        return resting ? .rest : .idle
    }
    private var shown: Face {
        #if DEBUG
        if let forced = UserDefaults.standard.string(forKey: "debug.gojFace"), let f = Face(rawValue: forced) { return f }
        #endif
        if cheering { return cheerFace }
        return face == .idle ? base : face
    }

    var body: some View {
        Button(action: pet) {
            GeometryReader { g in
                TimelineView(.animation(paused: petStart == nil || reduceMotion)) { tl in
                    let t = elapsed(tl.date)
                    ZStack(alignment: .topLeading) {
                        frames
                            .scaleEffect(x: hopScale(t).width, y: hopScale(t).height, anchor: .bottom)
                            .offset(y: hopLift(t))
                        hearts(t, in: g.size)
                    }
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(NoPressDim())        // .plain fades him while pressed
        .accessibilityLabel("Pet Mei")
        .accessibilityValue(cheering ? "Cheering" : "")
        .onAppear { onScreen = true }
        .onDisappear { onScreen = false; faceTask?.cancel(); face = .idle }
        .onChange(of: playID) { _, _ in
            guard !playSteps.isEmpty, base != .sleep else { return }
            show(playSteps)
        }
        .onChange(of: cheering) { _, now in
            if now { woke = true; return }
            // The cheer is over: a glance down at the list, unless a scene has started.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                if !cheering, face == .idle, base == .idle, active { show([(.lookDown, 1.1)]) }
            }
        }
        .onChange(of: shown) { _, now in if now == .ear { earFlicks += 1 } }
        // The idle loop runs only while Home is on screen and the app is in front.
        .task(id: active) {
            guard active else { return }
            await idleLoop()
        }
    }

    // MARK: Faces

    private var frames: some View {
        ZStack {
            ForEach(worn.filter { $0.slot == .floor }) { Image($0.layer).resizable().scaledToFit() }
            // On the rig his clothes are part of the figure, so they tilt and hop with him.
            GojHomeRig(eyes: rigEyes, act: rigAct, wear: worn.filter { $0.slot != .floor }.map(\.layer),
                       happy: shown == .happy || shown == .wink, earTwitch: earFlicks,
                       moving: active && Self.rigged.contains(shown))
                .opacity(Self.rigged.contains(shown) ? 1 : 0)
            ForEach(Self.pictures, id: \.self) { f in
                Image(f.asset)
                    .resizable()
                    .scaledToFit()
                    .opacity(f == shown ? 1 : 0)
            }
            ForEach(worn.filter { $0.slot != .floor }) { outfit in
                Image(outfit.layer)
                    .resizable()
                    .scaledToFit()
                    .opacity(Self.wearable.contains(shown) && !Self.rigged.contains(shown) ? 1 : 0)
            }
        }
        .compositingGroup()       // one figure: Home's shadow falls behind him, not from part to part
    }

    /// Every 2.2–4.4 s, if Goj is idle (not cheering, not being petted), play one action.
    private func idleLoop() async {
        while !Task.isCancelled {
            let wait = Double.random(in: 2.2...4.4)
            try? await Task.sleep(nanoseconds: UInt64(wait * 1_000_000_000))
            guard !Task.isCancelled, face == .idle, !cheering, base == .idle else { continue }
            idleTicks += 1
            if nudge, !nudged, idleTicks >= 7 {       // about 25 s of nothing: point at the cards, once
                nudged = true
                show([(.point, 1.6)])
                continue
            }
            // A blink closes through half-shut eyes. Under a hat his ears stay still.
            let blink: [(Face, Double)] = [(.sleepy, 0.05), (.blink, 0.09), (.sleepy, 0.05)]
            let hat = worn.contains { $0.slot == .head }
            switch Double.random(in: 0..<1) {
            case ..<0.48: show(blink)
            case ..<0.60: show(blink + [(.idle, 0.16)] + blink)
            case ..<0.70: show([(.lookL, 1.4)])
            case ..<0.80: show([(.lookR, 1.4)])
            case ..<0.89: show([(.lookDown, 1.3)])
            case ..<0.96: show(hat ? blink : [(.ear, 0.5)])
            default:      show([(.sleepy, 1.8)])
            }
        }
    }

    /// Plays faces in order, each for its time, then goes back to idle. A new call replaces the old one.
    private func show(_ steps: [(Face, Double)]) {
        faceTask?.cancel()
        faceTask = Task { @MainActor in
            for (f, seconds) in steps {
                face = f
                try? await Task.sleep(nanoseconds: UInt64(seconds * 1_000_000_000))
                if Task.isCancelled { return }
            }
            face = .idle
        }
    }

    // MARK: Petting

    private func pet() {
        Haptics.purr()          // no sound (owner, 2026-12-15: "just leave the vibration")
        if base == .sleep {
            woke = true
            show([(.surprised, 0.7), (.happy, 1.2)])
        } else if Int.random(in: 0..<4) == 0 {
            show([(.wink, 1.1)])
        } else {
            show([(.happy, 1.5)])
        }
        guard !reduceMotion else { return }
        let start = Date()
        petStart = start           // restarts the hop and the hearts
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.65) {
            if petStart == start { petStart = nil }
        }
    }

    private func elapsed(_ now: Date) -> Double? {
        guard !reduceMotion else { return nil }
        return petStart.map { now.timeIntervalSince($0) }
    }

    // Hop: squash, up about 18 pt, land with a small squash, 0.6 s, from the bottom centre.
    private static let hopDuration = 0.6
    private static let hopY: [(Double, Double)] = [(0, 0), (0.25, 0), (0.55, -18), (0.8, 0), (1, 0)]
    private static let hopX: [(Double, Double)] = [(0, 1), (0.25, 1.06), (0.55, 0.97), (0.8, 1.04), (1, 1)]
    private static let hopH: [(Double, Double)] = [(0, 1), (0.25, 0.92), (0.55, 1.04), (0.8, 0.96), (1, 1)]

    private func hopScale(_ t: Double?) -> CGSize {
        guard let t, t < Self.hopDuration else { return CGSize(width: 1, height: 1) }
        let p = t / Self.hopDuration
        return CGSize(width: Keyframes.value(p, Self.hopX), height: Keyframes.value(p, Self.hopH))
    }

    private func hopLift(_ t: Double?) -> CGFloat {
        guard let t, t < Self.hopDuration else { return 0 }
        return CGFloat(Keyframes.value(t / Self.hopDuration, Self.hopY))
    }

    // MARK: Hearts

    // Centre x and top y as fractions of Goj's frame (over his head), size in pt, delay in s.
    private static let heartSpots: [(CGFloat, CGFloat, CGFloat, Double)] = [
        (0.34, 0.10, 22, 0), (0.50, 0.02, 28, 0.12), (0.66, 0.10, 20, 0.24),
    ]
    private static let floatY: [(Double, Double)] = [(0, 10), (0.2, -10), (1, -90)]
    private static let floatScale: [(Double, Double)] = [(0, 0.5), (0.2, 1.1), (1, 0.9)]
    private static let floatOpacity: [(Double, Double)] = [(0, 0), (0.2, 1), (1, 0)]

    @ViewBuilder
    private func hearts(_ t: Double?, in size: CGSize) -> some View {
        if let t {
            ForEach(Self.heartSpots.indices, id: \.self) { i in
                let spot = Self.heartSpots[i]
                let p = (t - spot.3) / 1.3
                if p > 0, p < 1 {
                    GojHeart()
                        .frame(width: spot.2, height: spot.2 * 50 / 64)
                        .scaleEffect(Keyframes.value(p, Self.floatScale))
                        .opacity(Keyframes.value(p, Self.floatOpacity))
                        .offset(x: size.width * spot.0 - spot.2 / 2,
                                y: size.height * spot.1 + CGFloat(Keyframes.value(p, Self.floatY)))
                }
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}

/// A button style that leaves the label as it is while pressed (the hop is the feedback).
struct NoPressDim: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View { configuration.label }
}

/// The design's pink heart (#ffb3c6 with a #a8546f outline).
struct GojHeart: View {
    private static let d = "M0,14 C-26,-4 -30,-22 -16,-30 C-8,-35 0,-30 0,-22 C0,-30 8,-35 16,-30 C30,-22 26,-4 0,14 Z"
    private static let box = CGRect(x: -32, y: -32, width: 64, height: 50)

    var body: some View {
        GeometryReader { g in
            ZStack {
                SVGShape(d: Self.d, viewBox: Self.box).fill(Color(hex: 0xFFB3C6))
                SVGShape(d: Self.d, viewBox: Self.box)
                    .stroke(Color(hex: 0xA8546F), style: StrokeStyle(lineWidth: 4 * g.size.width / 64, lineJoin: .round))
            }
        }
    }
}
