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

    private static let gap: CGFloat = 148       // between two stops, up the screen
    private static let top: CGFloat = 170       // above the last stop: room for Goj at the end
    private static let bottom: CGFloat = 150    // under Home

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

    /// Where stop `i` sits (0 is Home, at the bottom); they swing left and right on the way up.
    private func point(_ i: Int, width: CGFloat, height: CGFloat) -> CGPoint {
        let x: CGFloat = i == 0 ? 0.5 : (i % 2 == 1 ? 0.3 : 0.7)
        return CGPoint(x: width * x, y: height - Self.bottom - CGFloat(i) * Self.gap)
    }

    /// The stretch of path from stop `i` to the next: an S-curve that leaves and arrives upright.
    private func stretch(_ i: Int, width: CGFloat, height: CGFloat) -> (CGPoint, CGPoint, CGPoint, CGPoint) {
        let a = point(i, width: width, height: height), b = point(i + 1, width: width, height: height)
        let bend = Self.gap * 0.55
        return (a, CGPoint(x: a.x, y: a.y - bend), CGPoint(x: b.x, y: b.y + bend), b)
    }

    private func curve(_ s: (CGPoint, CGPoint, CGPoint, CGPoint)) -> Path {
        var p = Path()
        p.move(to: s.0)
        p.addCurve(to: s.3, control1: s.1, control2: s.2)
        return p
    }

    private func spot(on s: (CGPoint, CGPoint, CGPoint, CGPoint), at t: CGFloat) -> CGPoint {
        let u = 1 - t
        let a = u * u * u, b = 3 * u * u * t, c = 3 * u * t * t, d = t * t * t
        return CGPoint(x: a * s.0.x + b * s.1.x + c * s.2.x + d * s.3.x,
                       y: a * s.0.y + b * s.1.y + c * s.2.y + d * s.3.y)
    }

    private func map(width: CGFloat) -> some View {
        let height = Self.top + Self.bottom + CGFloat(count) * Self.gap
        let trips = min(state.trips, count)
        let walked = done ? 0 : CGFloat(state.paws) / CGFloat(max(1, store.pawsPerTrip))
        // Goj starts one stride back and walks up to where he is.
        let shown = arrived ? walked : max(0, walked - 0.22)
        let here = done ? point(count, width: width, height: height)
                        : spot(on: stretch(trips, width: width, height: height), at: shown)

        return ZStack(alignment: .topLeading) {
            // The whole road, dashed and pale; the part already walked, solid white on top.
            ForEach(0..<count, id: \.self) { i in
                let s = curve(stretch(i, width: width, height: height))
                s.stroke(.white.opacity(0.35), style: StrokeStyle(lineWidth: 5, lineCap: .round, dash: [2, 13]))
                if i < trips {
                    s.stroke(.white, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                } else if i == trips, shown > 0 {
                    s.trimmedPath(from: 0, to: shown).stroke(.white, style: StrokeStyle(lineWidth: 7, lineCap: .round))
                }
            }
            .accessibilityHidden(true)

            home.position(point(0, width: width, height: height))
            ForEach(1...count, id: \.self) { i in
                stop(i).position(point(i, width: width, height: height))
            }

            // Goj on the road, his feet on the line.
            GojDressed(wearing: store.worn)
                .frame(width: 80, height: 85)
                .shadow(color: Theme.periShadow, radius: 6, x: 0, y: 5)
                .position(x: here.x, y: here.y - (done ? 84 : 35))      // at the end he stands above the last postcard
                .allowsHitTesting(false)
                .accessibilityLabel(done ? "Goj has been to all ten places"
                                         : "Goj is \(state.paws) of \(store.pawsPerTrip) paws along the way to \(Souvenir.all[trips].place)")
            // What the screen scrolls to. (`position` would make it as big as the whole map.)
            // Its bottom edge is 330 pt under Goj, so scrolling that edge to the screen's bottom centres him.
            Color.clear.frame(width: 1, height: here.y + 330).id("goj").allowsHitTesting(false)
        }
        .frame(width: width, height: height)
    }

    private var home: some View {
        VStack(spacing: 6) {
            Image("tab-home-on")
                .resizable().scaledToFit()
                .frame(width: 34, height: 34)
                .frame(width: 64, height: 64)
                .background(Circle().fill(.white))
                .shadow(color: Theme.periShadow, radius: 8, x: 0, y: 5)
            Text("Home")
                .font(Theme.font(14, .heavy, scales: false))
                .foregroundStyle(.white)
        }
        .offset(y: 13)          // the circle sits on the point, the name under it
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
                label(souvenir.place, strong: true, left: i % 2 == 1) {
                    Image(souvenir.postcard)
                        .resizable().scaledToFill()
                        .frame(width: 78, height: 78)
                        .clipShape(Circle())
                        .padding(4)
                        .background(Circle().fill(.white))
                        .shadow(color: Theme.periShadow, radius: 8, x: 0, y: 5)
                }
            }
            .buttonStyle(PressScale())
            .accessibilityLabel("Trip \(i), \(souvenir.place). Open the postcard")
        } else if i <= trips {
            label(souvenir.place, strong: true, left: i % 2 == 1) {
                Image("icon-gift")
                    .resizable().scaledToFit()
                    .frame(width: 34, height: 34)
                    .frame(width: 86, height: 86)
                    .background(Circle().fill(.white))
                    .shadow(color: Theme.periShadow, radius: 8, x: 0, y: 5)
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("Trip \(i), \(souvenir.place). A gift is waiting on Home")
        } else {
            let next = i == trips + 1
            label(next ? souvenir.place : "", strong: next, left: i % 2 == 1) {
                Text("\(i)")
                    .font(Theme.font(next ? 26 : 22, .black, scales: false))
                    .foregroundStyle(.white.opacity(next ? 1 : 0.75))
                    .frame(width: next ? 86 : 70, height: next ? 86 : 70)
                    .background(Circle().fill(.white.opacity(next ? 0.3 : 0.16)))
                    .background(Circle().fill(Theme.peri))       // hides the road running under it
                    .overlay(Circle().strokeBorder(.white.opacity(next ? 0.9 : 0.3),
                                                   style: StrokeStyle(lineWidth: next ? 2.5 : 1.5, dash: next ? [] : [5, 6])))
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(next ? "Next stop, trip \(i): \(souvenir.place)" : "Trip \(i), not reached yet")
        }
    }

    /// A stop's circle with its name beside it, on the outer side, where Goj never walks (the
    /// road leaves a stop straight up and down, so the sides are free). The circle stays on the road.
    private func label<Stop: View>(_ name: String, strong: Bool, left: Bool, @ViewBuilder circle: () -> Stop) -> some View {
        let words = Text(name.replacingOccurrences(of: " ", with: "\n"))
            .font(Theme.font(strong ? 15 : 13, .heavy, scales: false))
            .foregroundStyle(.white.opacity(strong ? 1 : 0.8))
            .multilineTextAlignment(left ? .trailing : .leading)
            .lineSpacing(-2)
            .fixedSize()
        return circle()
            .overlay(alignment: left ? .leading : .trailing) {
                // A zero-wide box at the circle's edge; the words spill out of it, away from the circle.
                words
                    .frame(width: 0, alignment: left ? .trailing : .leading)
                    .offset(x: left ? -10 : 10)
            }
    }
}
