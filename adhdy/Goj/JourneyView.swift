import SwiftUI

/// Goj's journey (Pack 8, 2026-12-09): the places as stops on one winding path that climbs the
/// screen, Home at the bottom. Goj stands on the path where the paws have taken him: every paw moves
/// him a little toward the next place, so the level bar's numbers become a walk you can see.
/// Stops he has been to show their postcard (a tap opens it big); a stop whose gift is not opened
/// yet shows the gift; the next one is named; the ones after are pale "Trip N" circles.
/// No new art: the postcards, the house icon and Home's Goj in parts.
/// Debug: `-debug.journey 3,15` puts him 15 paws into the fourth trip (postcards for the first three).
struct JourneyView: View {
    @EnvironmentObject private var store: HabitStore
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var postcard: Souvenir?
    @State private var openFind: RoadFind?      // the find whose name shows under its dot
    @State private var arrived = false          // Goj walks the last stretch when the screen opens

    /// The calm map drawn by Claude (owner, 2026-12-09, `design/goj-journey/wander/`, numbers in its
    /// `map.txt`): flat ground, a thin road, no outlines. 1206 x 6100 px, shown the width of the screen.
    private static let mapSize = CGSize(width: 1206, height: 6100)
    private static let sky = Color(hex: 0xA3B6FB)           // the picture's top 150 px

    /// One map: its pictures, the eleven clearings on its road (where it starts, then ten places) and
    /// the four painted dots between each two, bottom to top, in the picture's pixels (`map.txt`).
    /// A trip is five equal steps (`Trip`), and every dot Mei stepped on is a find to tap.
    private struct RoadMap {
        let art: String             // JourneyMap, JourneyMapBottom and JourneyFront, each plus this
        let start: String           // the first clearing's sticker
        let startLabel: String
        let stops: [CGPoint]
        let dots: [[CGPoint]]
    }
    /// The second map, across the sea, is pack 32 (`design/goj-journey/sea/`).
    private static let maps = [
      RoadMap(art: "", start: "StopHome", startLabel: "Home, where the journey starts", stops: [
        CGPoint(x: 603, y: 5720), CGPoint(x: 930, y: 5250), CGPoint(x: 300, y: 4800), CGPoint(x: 760, y: 4230), CGPoint(x: 240, y: 3700), CGPoint(x: 900, y: 3250), CGPoint(x: 420, y: 2700), CGPoint(x: 960, y: 2180), CGPoint(x: 260, y: 1680), CGPoint(x: 820, y: 1160), CGPoint(x: 603, y: 620),
      ], dots: [
        [CGPoint(x: 847, y: 5673), CGPoint(x: 972, y: 5615), CGPoint(x: 1076, y: 5522), CGPoint(x: 1111, y: 5390)],
        [CGPoint(x: 655, y: 5194), CGPoint(x: 483, y: 5150), CGPoint(x: 311, y: 5092), CGPoint(x: 169, y: 4997)],
        [CGPoint(x: 589, y: 4776), CGPoint(x: 771, y: 4730), CGPoint(x: 908, y: 4604), CGPoint(x: 945, y: 4421)],
        [CGPoint(x: 505, y: 4185), CGPoint(x: 352, y: 4133), CGPoint(x: 214, y: 4050), CGPoint(x: 132, y: 3918)],
        [CGPoint(x: 512, y: 3656), CGPoint(x: 683, y: 3656), CGPoint(x: 840, y: 3586), CGPoint(x: 975, y: 3475)],
        [CGPoint(x: 660, y: 3173), CGPoint(x: 524, y: 3131), CGPoint(x: 417, y: 3036), CGPoint(x: 361, y: 2902)],
        [CGPoint(x: 695, y: 2628), CGPoint(x: 876, y: 2606), CGPoint(x: 1043, y: 2535), CGPoint(x: 1126, y: 2383)],
        [CGPoint(x: 633, y: 2170), CGPoint(x: 418, y: 2130), CGPoint(x: 205, y: 2078), CGPoint(x: 87, y: 1904)],
        [CGPoint(x: 527, y: 1602), CGPoint(x: 692, y: 1579), CGPoint(x: 839, y: 1487), CGPoint(x: 950, y: 1366)],
        [CGPoint(x: 563, y: 1088), CGPoint(x: 422, y: 1015), CGPoint(x: 330, y: 891), CGPoint(x: 375, y: 748)],
      ]),
      RoadMap(art: "2", start: "StopHarbour", startLabel: "The harbour, where the second journey starts", stops: [
        CGPoint(x: 603, y: 5720), CGPoint(x: 280, y: 5260), CGPoint(x: 880, y: 4790), CGPoint(x: 350, y: 4300), CGPoint(x: 930, y: 3760), CGPoint(x: 520, y: 3230), CGPoint(x: 250, y: 2680), CGPoint(x: 860, y: 2210), CGPoint(x: 380, y: 1700), CGPoint(x: 900, y: 1170), CGPoint(x: 603, y: 620),
      ], dots: [
        [CGPoint(x: 427, y: 5754), CGPoint(x: 254, y: 5712), CGPoint(x: 154, y: 5570), CGPoint(x: 166, y: 5392)],
        [CGPoint(x: 532, y: 5256), CGPoint(x: 786, y: 5264), CGPoint(x: 1024, y: 5177), CGPoint(x: 1071, y: 4936)],
        [CGPoint(x: 632, y: 4770), CGPoint(x: 385, y: 4798), CGPoint(x: 169, y: 4682), CGPoint(x: 158, y: 4439)],
        [CGPoint(x: 603, y: 4307), CGPoint(x: 853, y: 4327), CGPoint(x: 1056, y: 4189), CGPoint(x: 1078, y: 3940)],
        [CGPoint(x: 643, y: 3718), CGPoint(x: 358, y: 3751), CGPoint(x: 152, y: 3580), CGPoint(x: 247, y: 3320)],
        [CGPoint(x: 788, y: 3176), CGPoint(x: 943, y: 2967), CGPoint(x: 788, y: 2764), CGPoint(x: 522, y: 2700)],
        [CGPoint(x: 185, y: 2503), CGPoint(x: 287, y: 2345), CGPoint(x: 472, y: 2281), CGPoint(x: 668, y: 2254)],
        [CGPoint(x: 1061, y: 2112), CGPoint(x: 1055, y: 1879), CGPoint(x: 858, y: 1756), CGPoint(x: 619, y: 1724)],
        [CGPoint(x: 159, y: 1602), CGPoint(x: 177, y: 1359), CGPoint(x: 391, y: 1229), CGPoint(x: 645, y: 1194)],
        [CGPoint(x: 1058, y: 1084), CGPoint(x: 1065, y: 895), CGPoint(x: 962, y: 737), CGPoint(x: 793, y: 649)],
      ]),
    ]
    /// Places on one map.
    private static let perMap = Souvenir.perMap
    /// The map the person turned to; nil is the one Mei is on.
    @State private var turnedTo: Int?
    private var meiMap: Int { min(state.trips / Self.perMap, Self.maps.count - 1) }
    private var page: Int { turnedTo ?? meiMap }
    private var road: RoadMap { Self.maps[page] }
    private var meiIsHere: Bool { page == meiMap }
    /// Trips finished before this map starts.
    private var before: Int { page * Self.perMap }

    private func turn() {
        Haptics.tap()
        openFind = nil
        withAnimation(.easeInOut(duration: reduceMotion ? 0.2 : 0.35)) { turnedTo = page == 0 ? 1 : 0 }
    }

    // Trips finished, postcards in hand, paws into the trip he is on.
    private var state: (trips: Int, cards: Int, paws: Int) {
        #if DEBUG
        if let forced = UserDefaults.standard.string(forKey: "debug.journey") {
            let p = forced.split(separator: ",").compactMap { Int($0) }
            if p.count == 2 { return (p[0], p[0], p[1]) }
        }
        #endif
        return (store.tripIndex, store.souvenirs.count, store.paws)
    }

    /// Paws the trip Mei is on takes.
    private var cost: Int { Trip.cost(state.trips) }
    /// Dots found in the current trip (they stay found when a tick is taken back).
    private var found: Int {
        state.trips == store.tripIndex ? store.dotsFound : Trip.dotsPassed(paws: state.paws, trip: state.trips)
    }
    private var finds: [RoadFind] {
        (before..<max(before, min(state.trips + 1, before + Self.perMap))).flatMap { t in
            (0..<(t < state.trips ? Trip.dots : found)).map { RoadFind(trip: t, dot: $0) }
        }
    }

    private func show(_ find: RoadFind?) {
        withAnimation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(response: 0.35, dampingFraction: 0.7)) { openFind = find }
    }

    private var count: Int { Souvenir.all.count }
    private var done: Bool { state.trips >= count }

    var body: some View {
        ZStack(alignment: .top) {
            Self.sky.ignoresSafeArea()
            GeometryReader { g in
                ScrollViewReader { reader in
                    ScrollView(showsIndicators: false) {
                        map(width: g.size.width)
                            .padding(.top, 60)          // the header covers the map's plain sky
                    }
                    .id(page)                           // a turned map opens at its own place
                    .transition(.opacity)
                    .ignoresSafeArea(edges: .bottom)    // the map runs to the very bottom of the screen
                    .onAppear {
                        reader.scrollTo("goj", anchor: .bottom)
                        // Once more when the map has its full height: near Home the first try stops short.
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                            reader.scrollTo("goj", anchor: .bottom)
                        }
                        guard !reduceMotion, !arrived else { arrived = true; return }
                        withAnimation(.easeInOut(duration: 1.1).delay(0.35)) { arrived = true }
                        // The newest find of this trip shows its name as Mei gets there.
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                            if openFind == nil, found > 0, !done { show(RoadFind(trip: state.trips, dot: found - 1)) }
                        }
                    }
                }
            }
            header
        }
        .fullScreenCover(item: $postcard) { PostcardView(souvenir: $0) }
    }

    // MARK: Header

    /// The title on Claude's paper banner (owner, 2026-12-09: the screen needed crafted pieces, not a
    /// plain title). The "Next stop" tag under it was tried and the owner had it taken off the same day.
    private var header: some View {
        VStack(spacing: -6) {
            Image("JourneySign")
                .resizable()
                .frame(width: 300, height: 100)
                .overlay {
                    Text("\(MeiName.shown)'s journey")
                        .font(Theme.font(21, .black, scales: false))
                        .foregroundStyle(Theme.ink)
                        .offset(y: 3)
                        .accessibilityLabel("\(MeiName.shown)'s journey. \(headline)")
                        .accessibilityAddTraits(.isHeader)
                }
        }
        .frame(maxWidth: .infinity)
        .overlay(alignment: .topLeading) {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 17, weight: .heavy))
                    .foregroundStyle(Theme.ink)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(Theme.pill))
            }
            .accessibilityLabel("Close")
            .padding(.leading, 12)
            .padding(.top, 30)
        }
        // Once Mei has crossed the sea, the other map is one tap away.
        .overlay(alignment: .topTrailing) {
            if state.trips >= Self.perMap {
                Button(action: turn) {
                    Image(systemName: "map.fill")
                        .font(.system(size: 17, weight: .heavy))
                        .foregroundStyle(Theme.ink)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(Theme.pill))
                }
                .accessibilityLabel(page == 0 ? "See the second map" : "See the first map")
                .padding(.trailing, 12)
                .padding(.top, 30)
            }
        }
        .padding(.bottom, 12)
        .background(
            LinearGradient(stops: [.init(color: Self.sky, location: 0),
                                   .init(color: Self.sky, location: 0.7),
                                   .init(color: Self.sky.opacity(0), location: 1)],
                           startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea(edges: .top)
        )
    }

    private var headline: String {
        if done { return "All twenty places. What a traveller." }
        let left = max(0, cost - state.paws)
        let place = Souvenir.all[state.trips].place
        if state.paws == 0 { return "Next stop: \(place)" }
        return left == 1 ? "1 paw to \(place)" : "\(left) paws to \(place)"
    }

    // MARK: Map

    private func scale(_ width: CGFloat) -> CGFloat { width / Self.mapSize.width }

    /// Where this map's stop `i` sits (0 is where it starts, at the bottom).
    private func point(_ i: Int, width: CGFloat) -> CGPoint {
        let p = road.stops[min(max(i, 0), road.stops.count - 1)], k = scale(width)
        return CGPoint(x: p.x * k, y: p.y * k)
    }

    /// The point a share `t` of the way from stop `i` to the next, going from dot to dot.
    private func spot(from i: Int, at t: CGFloat, width: CGFloat) -> CGPoint {
        guard road.dots.indices.contains(i) else { return point(i, width: width) }
        let k = scale(width)
        let pts = [point(i, width: width)] + road.dots[i].map { CGPoint(x: $0.x * k, y: $0.y * k) } + [point(i + 1, width: width)]
        let f = min(max(t, 0), 1) * CGFloat(pts.count - 1)
        let n = min(Int(f), pts.count - 2), part = f - CGFloat(n)
        return CGPoint(x: pts[n].x + (pts[n + 1].x - pts[n].x) * part, y: pts[n].y + (pts[n + 1].y - pts[n].y) * part)
    }

    private func map(width: CGFloat) -> some View {
        let k = scale(width)
        let height = Self.mapSize.height * k
        let trips = min(state.trips, count)
        let walked = done ? 0 : CGFloat(state.paws) / CGFloat(cost)
        // Goj starts one stride back and walks up to where he is.
        let shown = arrived ? walked : max(0, walked - 0.22)
        let here = done || !meiIsHere ? point(Self.perMap, width: width) : spot(from: trips - before, at: shown, width: width)

        let meiX = here.x + (!done && shown == 0 ? (here.x < width / 2 ? 1 : -1) * (trips == before ? 58 : 46) : 0)
        let mei = CGRect(x: meiX - 36, y: here.y - (done ? 96 : 26) - 38, width: 72, height: 76)

        return ZStack(alignment: .topLeading) {
            Image("JourneyMap" + road.art)
                .resizable()
                .frame(width: width, height: height)
                // Under the map its own last row of pixels carries on, so pulling the page up never
                // shows a band of sky under the bushes (owner, 2026-12-09, as on Home).
                // Under the map its own last row of pixels carries on, so pulling the page up never
                // shows a band of sky under it (owner, 2026-12-09, as on Home).
                .overlay(alignment: .bottom) {
                    Image("JourneyMapBottom" + road.art)
                        .resizable()
                        .frame(width: width, height: 700)
                        .offset(y: 699)
                }
                // The bushes at the map's end are drawn again on top (`JourneyFront`, cut from the
                // map): scrolled up, they leave with the map; pulled past the end, they slide down
                // by as much as the map rose, so they stay at the bottom of the screen (owner,
                // 2026-12-09, as on Finch's map).
                .overlay(alignment: .bottom) {
                    GeometryReader { m in
                        Image("JourneyFront" + road.art)
                            .resizable()
                            .frame(width: width, height: 240 * k)
                            .offset(y: max(0, UIScreen.main.bounds.height - m.frame(in: .global).maxY))
                    }
                    .frame(width: width, height: 240 * k)
                    .allowsHitTesting(false)
                }
                .accessibilityHidden(true)

            // Every dot Mei has stepped on is gold, and a tap tells what was found there.
            ForEach(finds) { find in
                let on = openFind == find
                Button {
                    Haptics.tap()
                    show(on ? nil : find)
                } label: {
                    Circle()
                        .fill(Theme.paw)
                        .overlay(Circle().strokeBorder(.white, lineWidth: 2))
                        .frame(width: 14, height: 14)
                        .scaleEffect(on ? 1.35 : 1)
                        .frame(width: 44, height: 44)
                        .contentShape(Circle())
                }
                .buttonStyle(PressScale())
                .accessibilityLabel("\(MeiName.shown) found \(find.thing)")
                .position(x: road.dots[find.trip - before][find.dot].x * k, y: road.dots[find.trip - before][find.dot].y * k)
            }

            home.position(point(0, width: width))
            ForEach(1...Self.perMap, id: \.self) { i in
                stop(before + i, nameAbove: meiIsHere && nameHits(i, mei: mei)).position(point(i, width: width))
            }

            if meiIsHere {
            // Goj on the road, his feet on it.
            GojDressed(wearing: store.worn)
                .frame(width: 72, height: 76)
                .shadow(color: Color(hex: 0x2B2F7A, opacity: 0.3), radius: 5, x: 0, y: 4)
                .position(x: mei.midX, y: mei.midY)      // at the end he stands above the last place
                .allowsHitTesting(false)
                .accessibilityLabel(done ? "\(MeiName.shown) has been to all twenty places"
                                         : "\(MeiName.shown) is \(state.paws) of \(cost) paws along the way to \(Souvenir.all[trips].place)")
            }
            if let find = openFind { findLabel(find, width: width, mei: meiIsHere ? mei : nil) }

            // What the screen scrolls to. (`position` would make it as big as the whole map.)
            // Its bottom edge is 330 pt under Goj, so scrolling that edge to the screen's bottom centres him.
            Color.clear.frame(width: 1, height: min(height, here.y + 330)).id("goj").allowsHitTesting(false)
        }
        .frame(width: width, height: height, alignment: .topLeading)
    }

    /// Room a line of small heavy words takes, with a little to spare.
    private func wide(_ words: String, size: CGFloat, pad: CGFloat) -> CGFloat {
        let font = UIFont(name: "Nunito-ExtraBold", size: size) ?? .systemFont(ofSize: size, weight: .heavy)
        return (words as NSString).size(withAttributes: [.font: font]).width + pad * 2
    }

    /// Whether Mei stands on the next stop's name (then it goes over the stop).
    private func nameHits(_ i: Int, mei: CGRect) -> Bool {
        guard before + i == min(state.trips, count) + 1 else { return false }
        let p = point(i, width: UIScreen.main.bounds.width), w = wide(Souvenir.all[before + i - 1].place, size: 12, pad: 9)
        return CGRect(x: p.x - w / 2, y: p.y + 24, width: w, height: 24).intersects(mei)
    }

    /// Under its dot when that is free, else the nearest place that covers no stop, no name and not Mei.
    private func labelPlace(_ thing: String, dot: CGPoint, width: CGFloat, mei: CGRect?) -> CGPoint {
        let half = wide(thing, size: 14, pad: 13) / 2 + 2
        var taken = (0...Self.perMap).map { i -> CGRect in
            let p = point(i, width: width)
            return CGRect(x: p.x - 41, y: p.y - 49, width: 82, height: i == min(state.trips, count) - before + 1 ? 97 : 84)
        }
        if let mei { taken.append(mei.insetBy(dx: 4, dy: 4)) }
        func free(_ c: CGPoint) -> Bool { let r = CGRect(x: c.x - half, y: c.y - 16, width: half * 2, height: 32); return !taken.contains { $0.intersects(r) } }
        func at(_ dx: CGFloat, _ dy: CGFloat) -> CGPoint { CGPoint(x: min(max(dot.x + dx, half + 10), width - half - 10), y: dot.y + dy) }
        let tries = [30, 44, 58, 72, 86].flatMap { dy in [0, 30, -30, 60, -60, 90, -90].map { at(CGFloat($0), CGFloat(dy)) } } + [at(0, -84), at(50, -84), at(-50, -84)]
        return tries.first(where: free) ?? at(0, 30)
    }

    /// What was found, on a white pill under its dot (Mei stands above it), kept inside the screen.
    private func findLabel(_ find: RoadFind, width: CGFloat, mei: CGRect?) -> some View {
        let k = scale(width), p = road.dots[find.trip - before][find.dot]
        let place = labelPlace(find.thing, dot: CGPoint(x: p.x * k, y: p.y * k), width: width, mei: mei)
        return Text(find.thing.prefix(1).uppercased() + find.thing.dropFirst())
            .font(Theme.font(14, .heavy, scales: false))
            .foregroundStyle(Theme.ink)
            .lineLimit(1)
            .fixedSize()
            .padding(.horizontal, 13)
            .padding(.vertical, 7)
            .background(Capsule().fill(.white))
            .shadow(color: Color(hex: 0x2B2F7A, opacity: 0.25), radius: 6, x: 0, y: 3)
            .id(find.id)
            .transition(.scale(scale: 0.6, anchor: .top).combined(with: .opacity))
            .position(place)
            .allowsHitTesting(false)
            .accessibilityHidden(true)          // the dot's own label says it
    }

    /// A place's sticker, its island standing on the clearing, floating a little.
    private func sticker(_ name: String, i: Int, size: CGFloat = 82, dim: Bool = false) -> some View {
        Image(name)
            .resizable()
            .frame(width: size, height: size)
            .opacity(dim ? 0.75 : 1)
            .offset(y: -size * 0.1)
            .modifier(Sway(period: 4.4 + Double(i % 3) * 0.8, lift: 2))
            .frame(width: 66, height: 66)           // the touch area and the name's anchor: the circle
    }

    private var home: some View {
        sticker(road.start, i: 0)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(road.startLabel)
    }

    @ViewBuilder
    private func stop(_ i: Int, nameAbove: Bool = false) -> some View {
        let souvenir = Souvenir.all[i - 1]
        let trips = min(state.trips, count)
        let art = "Stop" + souvenir.place.replacingOccurrences(of: " ", with: "")
        if i <= state.cards {
            Button {
                Haptics.tap()
                postcard = souvenir
            } label: {
                sticker(art, i: i)
            }
            .buttonStyle(PressScale())
            .accessibilityLabel("Trip \(i), \(souvenir.place). Open the postcard")
        } else if i <= trips {
            Group {
                sticker(art, i: i)
                    .overlay(alignment: .topTrailing) {
                        Image("icon-gift")
                            .resizable().scaledToFit()
                            .frame(width: 20, height: 20)
                            .frame(width: 34, height: 34)
                            .background(Circle().fill(.white))
                            .shadow(color: Color(hex: 0x2B2F7A, opacity: 0.3), radius: 4, x: 0, y: 2)
                            .offset(x: 12, y: -14)
                    }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Trip \(i), \(souvenir.place). A gift is waiting on Home")
        } else {
            let next = i == trips + 1
            named(next ? souvenir.place : "", above: nameAbove) {
                sticker("StopLocked", i: i, size: next ? 74 : 62, dim: !next)
                    .overlay(alignment: .topTrailing) {
                        if next {
                            // The next stop is flagged; the flag waves a little.
                            Image("JourneyFlag")
                                .resizable()
                                .frame(width: 40, height: 48)
                                .modifier(Sway(period: 3.6, turn: 4, lean: 1))
                                .offset(x: 16, y: -30)
                        }
                    }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(next ? "Next stop, trip \(i): \(souvenir.place)" : "Trip \(i), not reached yet")
        }
    }

    /// A stop's circle, centred on its point of the road, with its name on a small white pill under it
    /// (the painted map is busy, so plain white words would be lost).
    private func named<Stop: View>(_ name: String, above: Bool, @ViewBuilder circle: () -> Stop) -> some View {
        circle()
            .overlay(alignment: .bottom) {
                if !name.isEmpty {
                    Text(name)
                        .font(Theme.font(12, .heavy, scales: false))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                        .fixedSize()
                        .padding(.horizontal, 9)
                        .padding(.vertical, 3)
                        .background(Capsule().fill(.white))
                        .shadow(color: Color(hex: 0x2B2F7A, opacity: 0.2), radius: 3, x: 0, y: 2)
                        .offset(y: above ? -104 : 14)       // over the flag when Mei stands under the stop
                }
            }
    }
}

/// A slow float or wave read from the clock 15 times a second (2026-12-15), in place of endless
/// animations at the display's full speed. Still with Reduce Motion or in the background.
private struct Sway: ViewModifier {
    var period: Double
    var lift: CGFloat = 0           // points up and down
    var turn: Double = 0            // degrees either way, around the bottom left
    var lean: Double = 0            // degrees it rests at
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var phase

    func body(content: Content) -> some View {
        TimelineView(Beat(fps: 15, paused: reduceMotion || phase != .active)) { line in
            let s = reduceMotion ? 1 : cos(line.date.timeIntervalSinceReferenceDate / period * 2 * .pi)
            content
                .rotationEffect(.degrees(lean - turn * s), anchor: .bottomLeading)
                .offset(y: lift * s)
        }
    }
}
