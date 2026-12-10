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

    /// The map drawn by Claude in the room's style (owner, 2026-12-09, `design/goj-journey/claude/`,
    /// numbers in its `map.txt`): 1206 x 3600 px, shown the width of the screen.
    private static let mapSize = CGSize(width: 1206, height: 3600)
    private static let sky = Color(hex: 0xA3B6FB)           // the picture's top 150 px

    /// The eleven clearings on the painted road, in the picture's pixels: Home, then the ten places.
    private static let stops: [CGPoint] = [
        CGPoint(x: 603, y: 3330), CGPoint(x: 844, y: 3050), CGPoint(x: 362, y: 2770), CGPoint(x: 844, y: 2490),
        CGPoint(x: 362, y: 2210), CGPoint(x: 844, y: 1930), CGPoint(x: 362, y: 1650), CGPoint(x: 844, y: 1370),
        CGPoint(x: 362, y: 1090), CGPoint(x: 844, y: 810), CGPoint(x: 603, y: 530),
    ]

    /// The pieces that move, with the centres `map.txt` gives.
    private static let decos: [(name: String, x: CGFloat, y: CGFloat)] = [
        ("DecoKite", 170, 670), ("DecoCloud", 170, 1370), ("DecoCloud", 170, 3190),
        ("DecoLamp", 1030, 2160), ("DecoBalloons", 1030, 2690),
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
            LinearGradient(stops: [.init(color: Self.sky, location: 0),
                                   .init(color: Self.sky, location: 0.86),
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

    /// The point a share `t` of the way along the road from stop `i` to the next (the painted road
    /// runs straight from clearing to clearing).
    private func spot(from i: Int, at t: CGFloat, width: CGFloat) -> CGPoint {
        let a = point(i, width: width), b = point(i + 1, width: width), f = min(max(t, 0), 1)
        return CGPoint(x: a.x + (b.x - a.x) * f, y: a.y + (b.y - a.y) * f)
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
                .accessibilityHidden(true)

            ForEach(Self.decos.indices, id: \.self) { n in
                deco(n, k: k)
            }

            home.position(point(0, width: width))
            ForEach(1...count, id: \.self) { i in
                stop(i).position(point(i, width: width))
            }

            // Goj on the road, his feet on it.
            GojDressed(wearing: store.worn)
                .frame(width: 72, height: 76)
                .shadow(color: Color(hex: 0x2B2F7A, opacity: 0.3), radius: 5, x: 0, y: 4)
                .position(x: here.x, y: here.y - (done ? 96 : 26))      // at the end he stands above the last place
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

    /// A piece of scenery that moves by itself: the kite sways, clouds slide, the lantern breathes,
    /// the balloons bob. Still with Reduce Motion.
    private func deco(_ n: Int, k: CGFloat) -> some View {
        let d = Self.decos[n]
        let slow = Animation.easeInOut(duration: 2.6 + Double(n) * 0.5).repeatForever(autoreverses: true)
        return Image(d.name)
            .resizable()
            .frame(width: 300 * k, height: 300 * k)
            .rotationEffect(.degrees(d.name == "DecoKite" ? (drift ? 7 : -7) : d.name == "DecoBalloons" ? (drift ? 3 : -3) : 0),
                            anchor: d.name == "DecoKite" ? .top : .bottom)
            .scaleEffect(d.name == "DecoLamp" ? (drift ? 1.04 : 1) : 1, anchor: .bottom)
            .offset(x: d.name == "DecoCloud" ? (drift ? 14 : -10) : 0,
                    y: d.name == "DecoBalloons" || d.name == "DecoKite" ? (drift ? -5 : 4) : 0)
            .animation(slow, value: drift)
            .position(x: d.x * k, y: d.y * k)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }

    /// A place's sticker, its island standing on the clearing, floating a little.
    private func sticker(_ name: String, i: Int, size: CGFloat = 104, dim: Bool = false) -> some View {
        Image(name)
            .resizable()
            .frame(width: size, height: size)
            .opacity(dim ? 0.75 : 1)
            .offset(y: -size * 0.24 + (drift ? -2.5 : 2.5))
            .animation(.easeInOut(duration: 2.2 + Double(i % 3) * 0.4).repeatForever(autoreverses: true), value: drift)
            .frame(width: 76, height: 76)           // the touch area and the name's anchor: the clearing
    }

    private var home: some View {
        named("Home") { sticker("StopHome", i: 0) }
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
                named(souvenir.place) { sticker(art, i: i) }
            }
            .buttonStyle(PressScale())
            .accessibilityLabel("Trip \(i), \(souvenir.place). Open the postcard")
        } else if i <= trips {
            named(souvenir.place) {
                sticker(art, i: i)
                    .overlay(alignment: .topTrailing) {
                        Image("icon-gift")
                            .resizable().scaledToFit()
                            .frame(width: 20, height: 20)
                            .frame(width: 34, height: 34)
                            .background(Circle().fill(.white))
                            .shadow(color: Color(hex: 0x2B2F7A, opacity: 0.3), radius: 4, x: 0, y: 2)
                            .offset(x: 12, y: -22)
                    }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Trip \(i), \(souvenir.place). A gift is waiting on Home")
        } else {
            let next = i == trips + 1
            named(next ? souvenir.place : "") {
                sticker("StopLocked", i: i, size: next ? 96 : 80, dim: !next)
                    .background {
                        if next {
                            // The next stop calls: a soft ring that grows and fades.
                            Circle()
                                .stroke(.white, lineWidth: 3)
                                .frame(width: 84, height: 84)
                                .scaleEffect(drift ? 1.25 : 0.9)
                                .opacity(drift ? 0 : 0.9)
                                .animation(.easeOut(duration: 1.6).repeatForever(autoreverses: false), value: drift)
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
