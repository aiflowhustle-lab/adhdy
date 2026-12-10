import SwiftUI

/// Goj's journey (Pack 8, 2026-12-09): the ten places as stops on one winding path that climbs the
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
    @State private var arrived = false          // Goj walks the last stretch when the screen opens

    /// The calm map drawn by Claude (owner, 2026-12-09, `design/goj-journey/wide/`, numbers in its
    /// `map.txt`): flat ground, a thin road, no outlines. 1206 x 4400 px, shown the width of the screen.
    private static let mapSize = CGSize(width: 1206, height: 4400)
    private static let sky = Color(hex: 0xA3B6FB)           // the picture's top 150 px

    /// The eleven clearings on the painted road, in the picture's pixels: Home, then the ten places.
    private static let stops: [CGPoint] = [
        CGPoint(x: 603, y: 4080), CGPoint(x: 986, y: 3720), CGPoint(x: 220, y: 3360), CGPoint(x: 986, y: 3000), CGPoint(x: 220, y: 2640), CGPoint(x: 986, y: 2280), CGPoint(x: 220, y: 1920), CGPoint(x: 986, y: 1560), CGPoint(x: 220, y: 1200), CGPoint(x: 986, y: 840), CGPoint(x: 603, y: 560),
    ]

    /// The four small dots painted between each two clearings (from `map.txt`), bottom to top:
    /// a habit's 5 paws move Goj one dot.
    private static let dots: [[CGPoint]] = [
        [CGPoint(x: 839, y: 4080), CGPoint(x: 968, y: 4077), CGPoint(x: 1077, y: 4012), CGPoint(x: 1116, y: 3891)],
        [CGPoint(x: 674, y: 3720), CGPoint(x: 467, y: 3720), CGPoint(x: 261, y: 3720), CGPoint(x: 102, y: 3606)],
        [CGPoint(x: 532, y: 3360), CGPoint(x: 739, y: 3360), CGPoint(x: 945, y: 3360), CGPoint(x: 1104, y: 3246)],
        [CGPoint(x: 674, y: 3000), CGPoint(x: 467, y: 3000), CGPoint(x: 261, y: 3000), CGPoint(x: 102, y: 2886)],
        [CGPoint(x: 532, y: 2640), CGPoint(x: 739, y: 2640), CGPoint(x: 945, y: 2640), CGPoint(x: 1104, y: 2526)],
        [CGPoint(x: 674, y: 2280), CGPoint(x: 467, y: 2280), CGPoint(x: 261, y: 2280), CGPoint(x: 102, y: 2166)],
        [CGPoint(x: 532, y: 1920), CGPoint(x: 739, y: 1920), CGPoint(x: 945, y: 1920), CGPoint(x: 1104, y: 1806)],
        [CGPoint(x: 674, y: 1560), CGPoint(x: 467, y: 1560), CGPoint(x: 261, y: 1560), CGPoint(x: 102, y: 1446)],
        [CGPoint(x: 532, y: 1200), CGPoint(x: 739, y: 1200), CGPoint(x: 945, y: 1200), CGPoint(x: 1104, y: 1086)],
        [CGPoint(x: 815, y: 826), CGPoint(x: 752, y: 808), CGPoint(x: 696, y: 774), CGPoint(x: 654, y: 723)],
    ]
    @State private var drift = false                        // flips once; the repeating animations run on it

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
                    .ignoresSafeArea(edges: .bottom)    // the map runs to the very bottom of the screen
                    .onAppear {
                        reader.scrollTo("goj", anchor: .bottom)
                        // Once more when the map has its full height: near Home the first try stops short.
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                            reader.scrollTo("goj", anchor: .bottom)
                        }
                        guard !reduceMotion else { arrived = true; return }
                        withAnimation(.easeInOut(duration: 1.1).delay(0.35)) { arrived = true }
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
                    Text("Goj's journey")
                        .font(Theme.font(21, .black, scales: false))
                        .foregroundStyle(Theme.ink)
                        .offset(y: 3)
                        .accessibilityLabel("Goj's journey. \(headline)")
                        .accessibilityAddTraits(.isHeader)
                }
        }
        .frame(maxWidth: .infinity)
        .overlay(alignment: .topLeading) {
            Button { dismiss() } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 17, weight: .heavy))
                    .foregroundStyle(.white)
                    .frame(width: 44, height: 44)
                    .background(Circle().fill(.white.opacity(0.28)))
            }
            .accessibilityLabel("Close")
            .padding(.leading, 12)
            .padding(.top, 30)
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
        if done { return "All ten places. What a traveller." }
        let left = max(0, store.pawsPerTrip - state.paws)
        let place = Souvenir.all[state.trips].place
        if state.paws == 0 { return "Next stop: \(place)" }
        return left == 1 ? "1 paw to \(place)" : "\(left) paws to \(place)"
    }

    // MARK: Map

    private func scale(_ width: CGFloat) -> CGFloat { width / Self.mapSize.width }

    /// Where stop `i` sits (0 is Home, at the bottom).
    private func point(_ i: Int, width: CGFloat) -> CGPoint {
        let p = Self.stops[min(max(i, 0), Self.stops.count - 1)], k = scale(width)
        return CGPoint(x: p.x * k, y: p.y * k)
    }

    /// The point a share `t` of the way from stop `i` to the next, going from dot to dot.
    private func spot(from i: Int, at t: CGFloat, width: CGFloat) -> CGPoint {
        guard i < Self.dots.count else { return point(i, width: width) }
        let k = scale(width)
        let pts = [point(i, width: width)] + Self.dots[i].map { CGPoint(x: $0.x * k, y: $0.y * k) } + [point(i + 1, width: width)]
        let f = min(max(t, 0), 1) * CGFloat(pts.count - 1)
        let n = min(Int(f), pts.count - 2), part = f - CGFloat(n)
        return CGPoint(x: pts[n].x + (pts[n + 1].x - pts[n].x) * part, y: pts[n].y + (pts[n + 1].y - pts[n].y) * part)
    }

    private func map(width: CGFloat) -> some View {
        let k = scale(width)
        let height = Self.mapSize.height * k
        let trips = min(state.trips, count)
        let walked = done ? 0 : CGFloat(state.paws) / CGFloat(max(1, store.pawsPerTrip))
        // Goj starts one stride back and walks up to where he is.
        let shown = arrived ? walked : max(0, walked - 0.22)
        let here = done ? point(count, width: width) : spot(from: trips, at: shown, width: width)

        return ZStack(alignment: .topLeading) {
            Image("JourneyMap")
                .resizable()
                .frame(width: width, height: height)
                // Under the map its own last row of pixels carries on, so pulling the page up never
                // shows a band of sky under the bushes (owner, 2026-12-09, as on Home).
                // Under the map its own last row of pixels carries on, so pulling the page up never
                // shows a band of sky under it (owner, 2026-12-09, as on Home).
                .overlay(alignment: .bottom) {
                    Image("JourneyMapBottom")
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
                        Image("JourneyFront")
                            .resizable()
                            .frame(width: width, height: 215 * k)
                            .offset(y: max(0, UIScreen.main.bounds.height - m.frame(in: .global).maxY))
                    }
                    .frame(width: width, height: 215 * k)
                    .allowsHitTesting(false)
                }
                .accessibilityHidden(true)

            // The dots he has stepped on in this stretch turn gold.
            if !done {
                ForEach(0..<min(4, state.paws / 5), id: \.self) { n in
                    Circle()
                        .fill(Theme.paw)
                        .frame(width: 9, height: 9)
                        .position(x: Self.dots[trips][n].x * k, y: Self.dots[trips][n].y * k)
                }
                .accessibilityHidden(true)
            }

            home.position(point(0, width: width))
            ForEach(1...count, id: \.self) { i in
                stop(i).position(point(i, width: width))
            }

            // Goj on the road, his feet on it.
            GojDressed(wearing: store.worn)
                .frame(width: 72, height: 76)
                .shadow(color: Color(hex: 0x2B2F7A, opacity: 0.3), radius: 5, x: 0, y: 4)
                .position(x: here.x + (!done && shown == 0 ? (here.x < width / 2 ? 46 : -46) : 0), y: here.y - (done ? 96 : 26))      // at the end he stands above the last place
                .allowsHitTesting(false)
                .accessibilityLabel(done ? "Goj has been to all ten places"
                                         : "Goj is \(state.paws) of \(store.pawsPerTrip) paws along the way to \(Souvenir.all[trips].place)")
            // What the screen scrolls to. (`position` would make it as big as the whole map.)
            // Its bottom edge is 330 pt under Goj, so scrolling that edge to the screen's bottom centres him.
            Color.clear.frame(width: 1, height: min(height, here.y + 330)).id("goj").allowsHitTesting(false)
        }
        .frame(width: width, height: height, alignment: .topLeading)
        .onAppear { if !reduceMotion { drift = true } }
    }

    /// A place's sticker, its island standing on the clearing, floating a little.
    private func sticker(_ name: String, i: Int, size: CGFloat = 82, dim: Bool = false) -> some View {
        Image(name)
            .resizable()
            .frame(width: size, height: size)
            .opacity(dim ? 0.75 : 1)
            .offset(y: -size * 0.1 + (drift ? -2 : 2))
            .animation(.easeInOut(duration: 2.2 + Double(i % 3) * 0.4).repeatForever(autoreverses: true), value: drift)
            .frame(width: 66, height: 66)           // the touch area and the name's anchor: the circle
    }

    private var home: some View {
        sticker("StopHome", i: 0)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Home, where the journey starts")
    }

    @ViewBuilder
    private func stop(_ i: Int) -> some View {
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
            named(next ? souvenir.place : "") {
                sticker("StopLocked", i: i, size: next ? 74 : 62, dim: !next)
                    .overlay(alignment: .topTrailing) {
                        if next {
                            // The next stop is flagged; the flag waves a little.
                            Image("JourneyFlag")
                                .resizable()
                                .frame(width: 40, height: 48)
                                .rotationEffect(.degrees(drift ? 5 : -3), anchor: .bottomLeading)
                                .animation(.easeInOut(duration: 1.8).repeatForever(autoreverses: true), value: drift)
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
    private func named<Stop: View>(_ name: String, @ViewBuilder circle: () -> Stop) -> some View {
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
                        .offset(y: 14)
                }
            }
    }
}

