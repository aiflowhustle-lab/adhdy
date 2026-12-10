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

    /// The owner's painted map (2026-12-09, `design/goj-journey/`, 1520 x 2688 px), drawn 1.5 screens
    /// wide so the stops have room; its road is centred on the screen.
    private static let mapSize = CGSize(width: 1520, height: 2688)
    private static let roadCentre: CGFloat = 820
    private static let zoom: CGFloat = 1.5

    /// The painted road from Home up to the last place, in the picture's pixels (measured from the
    /// picture). `true` marks a stop: Home, then the ten places. Nine sit on the painted clearings;
    /// the picture has only nine, so places 1 and 6 stand on plain road.
    private static let route: [(x: CGFloat, y: CGFloat, stop: Bool)] = [
        (760, 2404, true), (667, 2350, false), (575, 2295, false), (600, 2240, false), (700, 2180, false),
        (852, 2100, true), (1000, 2060, false),
        (1104, 1950, true), (1026, 1850, false), (937, 1800, false), (790, 1760, false), (645, 1730, false),
        (506, 1632, true), (600, 1565, false), (681, 1550, false), (961, 1500, false),
        (1077, 1411, true), (1039, 1350, false), (966, 1300, false), (880, 1250, false), (688, 1200, false),
        (582, 1112, true), (643, 1050, false),
        (800, 1000, true), (982, 985, false), (1049, 950, false),
        (1086, 882, true), (1001, 800, false), (696, 750, false),
        (579, 660, true), (629, 600, false), (907, 550, false),
        (1036, 493, true), (1047, 400, false), (965, 350, false),
        (858, 277, true),
    ]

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
            LinearGradient(colors: [Theme.periLight, Theme.peri], startPoint: .top, endPoint: .bottom)
                .ignoresSafeArea()
            GeometryReader { g in
                ScrollViewReader { reader in
                    ScrollView(showsIndicators: false) {
                        map(width: g.size.width)
                            .padding(.top, 118)         // room for the header
                    }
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

    private var header: some View {
        VStack(spacing: 10) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 17, weight: .heavy))
                        .foregroundStyle(.white)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(.white.opacity(0.22)))
                }
                .accessibilityLabel("Close")
                Spacer()
            }
            .overlay {
                Text("Goj's journey")
                    .font(Theme.font(20, .black))
                    .foregroundStyle(.white)
                    .accessibilityAddTraits(.isHeader)
            }
            Text(headline)
                .font(Theme.font(15, .heavy))
                .foregroundStyle(.white)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
                .background(Capsule().fill(.white.opacity(0.2)))
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .padding(.horizontal, 18)
        .padding(.top, 8)
        .padding(.bottom, 14)
        .frame(maxWidth: .infinity)
        .background(
            LinearGradient(stops: [.init(color: Theme.periLight, location: 0),
                                   .init(color: Theme.periLight, location: 0.86),
                                   .init(color: Theme.periLight.opacity(0), location: 1)],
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

    private func scale(_ width: CGFloat) -> CGFloat { width * Self.zoom / Self.mapSize.width }

    /// A pixel of the picture, in the map view's points.
    private func place(_ x: CGFloat, _ y: CGFloat, width: CGFloat) -> CGPoint {
        let k = scale(width)
        return CGPoint(x: width / 2 + (x - Self.roadCentre) * k, y: y * k)
    }

    /// Where stop `i` sits (0 is Home, at the bottom).
    private func point(_ i: Int, width: CGFloat) -> CGPoint {
        let stops = Self.route.filter(\.stop)
        let p = stops[min(max(i, 0), stops.count - 1)]
        return place(p.x, p.y, width: width)
    }

    /// The point a share `t` of the way along the road from stop `i` to the next.
    private func spot(from i: Int, at t: CGFloat, width: CGFloat) -> CGPoint {
        let marks = Self.route.indices.filter { Self.route[$0].stop }
        guard i + 1 < marks.count else { return point(i, width: width) }
        let pts = (marks[i]...marks[i + 1]).map { place(Self.route[$0].x, Self.route[$0].y, width: width) }
        let lengths = zip(pts, pts.dropFirst()).map { hypot($1.x - $0.x, $1.y - $0.y) }
        var left = lengths.reduce(0, +) * min(max(t, 0), 1)
        for (n, length) in lengths.enumerated() {
            if left <= length || n == lengths.count - 1 {
                let f = length > 0 ? left / length : 0
                return CGPoint(x: pts[n].x + (pts[n + 1].x - pts[n].x) * f, y: pts[n].y + (pts[n + 1].y - pts[n].y) * f)
            }
            left -= length
        }
        return pts[pts.count - 1]
    }

    private func map(width: CGFloat) -> some View {
        let height = Self.mapSize.height * scale(width)
        let trips = min(state.trips, count)
        let walked = done ? 0 : CGFloat(state.paws) / CGFloat(max(1, store.pawsPerTrip))
        // Goj starts one stride back and walks up to where he is.
        let shown = arrived ? walked : max(0, walked - 0.22)
        let here = done ? point(count, width: width) : spot(from: trips, at: shown, width: width)

        return ZStack(alignment: .topLeading) {
            Image("JourneyMap")
                .resizable()
                .frame(width: width * Self.zoom, height: height)
                .offset(x: width / 2 - Self.roadCentre * scale(width))
                .accessibilityHidden(true)

            home.position(point(0, width: width))
            ForEach(1...count, id: \.self) { i in
                stop(i).position(point(i, width: width))
            }

            // Goj on the road, his feet on it.
            GojDressed(wearing: store.worn)
                .frame(width: 72, height: 76)
                .shadow(color: Color(hex: 0x2B2F7A, opacity: 0.35), radius: 5, x: 0, y: 4)
                .position(x: here.x, y: here.y - (done ? 76 : 24))      // at the end he stands above the last place
                .allowsHitTesting(false)
                .accessibilityLabel(done ? "Goj has been to all ten places"
                                         : "Goj is \(state.paws) of \(store.pawsPerTrip) paws along the way to \(Souvenir.all[trips].place)")
            // What the screen scrolls to. (`position` would make it as big as the whole map.)
            // Its bottom edge is 330 pt under Goj, so scrolling that edge to the screen's bottom centres him.
            Color.clear.frame(width: 1, height: min(height, here.y + 330)).id("goj").allowsHitTesting(false)
        }
        .frame(width: width, height: height, alignment: .topLeading)
        .clipped()
    }

    private var home: some View {
        named("Home", strong: true) {
            Image("tab-home-on")
                .resizable().scaledToFit()
                .frame(width: 32, height: 32)
                .frame(width: 60, height: 60)
                .background(Circle().fill(.white))
                .shadow(color: Color(hex: 0x2B2F7A, opacity: 0.3), radius: 6, x: 0, y: 4)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Home, where the journey starts")
    }

    @ViewBuilder
    private func stop(_ i: Int) -> some View {
        let souvenir = Souvenir.all[i - 1]
        let trips = min(state.trips, count)
        if i <= state.cards {
            Button {
                Haptics.tap()
                postcard = souvenir
            } label: {
                named(souvenir.place, strong: true) {
                    Image(souvenir.postcard)
                        .resizable().scaledToFill()
                        .frame(width: 66, height: 66)
                        .clipShape(Circle())
                        .padding(4)
                        .background(Circle().fill(.white))
                        .shadow(color: Color(hex: 0x2B2F7A, opacity: 0.3), radius: 6, x: 0, y: 4)
                }
            }
            .buttonStyle(PressScale())
            .accessibilityLabel("Trip \(i), \(souvenir.place). Open the postcard")
        } else if i <= trips {
            named(souvenir.place, strong: true) {
                Image("icon-gift")
                    .resizable().scaledToFit()
                    .frame(width: 32, height: 32)
                    .frame(width: 74, height: 74)
                    .background(Circle().fill(.white))
                    .shadow(color: Color(hex: 0x2B2F7A, opacity: 0.3), radius: 6, x: 0, y: 4)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Trip \(i), \(souvenir.place). A gift is waiting on Home")
        } else {
            let next = i == trips + 1
            named(next ? souvenir.place : "", strong: true) {
                Text("\(i)")
                    .font(Theme.font(next ? 24 : 20, .black, scales: false))
                    .foregroundStyle(next ? Theme.action : Color(hex: 0x8C93C9))
                    .frame(width: next ? 70 : 56, height: next ? 70 : 56)
                    .background(Circle().fill(.white.opacity(next ? 1 : 0.7)))
                    .overlay(Circle().strokeBorder(next ? Theme.action : Color(hex: 0x8C93C9),
                                                   style: StrokeStyle(lineWidth: next ? 3 : 2, dash: next ? [] : [5, 5])))
                    .shadow(color: Color(hex: 0x2B2F7A, opacity: next ? 0.3 : 0), radius: 6, x: 0, y: 4)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(next ? "Next stop, trip \(i): \(souvenir.place)" : "Trip \(i), not reached yet")
        }
    }

    /// A stop's circle, centred on its point of the road, with its name on a small white pill under it
    /// (the painted map is busy, so plain white words would be lost).
    private func named<Stop: View>(_ name: String, strong: Bool, @ViewBuilder circle: () -> Stop) -> some View {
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
                        .offset(y: 16)
                }
            }
    }
}
