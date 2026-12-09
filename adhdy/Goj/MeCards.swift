import SwiftUI

// The Me screen's crafted pieces (owner, 2026-12-08): Goj's club card, the trip card and the
// notebook collection cards. Everything they show is real saved state.

// MARK: - Small shared pieces

/// A chevron in a pale round button, the way out of a card.
struct RoundChevron: View {
    var onColour = false
    var body: some View {
        SVGShape(d: "M9 5l7 7-7 7", viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
            .stroke(onColour ? Color.white : Theme.action, style: StrokeStyle(lineWidth: 2.8, lineCap: .round, lineJoin: .round))
            .frame(width: 14, height: 14)
            .frame(width: 34, height: 34)
            .background(Circle().fill(onColour ? Color.white.opacity(0.22) : Theme.periWash))
            .accessibilityHidden(true)
    }
}

// MARK: - Goj club card

/// The profile as a membership card: a clip on top, Goj's portrait, the name, a faint paw stamp,
/// and three tabs of real numbers at the bottom.
struct GojIDCard: View {
    enum Tab: String, CaseIterable {
        case stats = "Stats", rhythm = "Rhythm", style = "Style"
    }

    @EnvironmentObject private var store: HabitStore
    @Environment(\.dynamicTypeSize) private var typeSize
    @AppStorage("goj.me.cardTab") private var storedTab = Tab.stats.rawValue
    var name: String
    var onName: () -> Void

    private var tab: Tab { Tab(rawValue: storedTab) ?? .stats }
    private var level: Int { store.tripIndex + 1 }
    private var levelName: String {
        let names = ["New kitten", "Curious cat", "Cool cat", "Smooth cat", "Star cat", "Legend cat"]
        return names[min(level - 1, names.count - 1)]
    }
    private var daysWithGoj: Int {
        let cal = Calendar.current
        let d = cal.dateComponents([.day], from: cal.startOfDay(for: store.startDate), to: cal.startOfDay(for: Date())).day ?? 0
        return max(1, d + 1)
    }

    var body: some View {
        VStack(spacing: 0) {
            Button(action: onName) {
                HStack(alignment: .center, spacing: 16) {
                    portrait
                    VStack(alignment: .leading, spacing: 5) {
                        Text("GOJ CLUB CARD")
                            .font(Theme.font(11, .black))
                            .tracking(1.4)
                            .foregroundStyle(Theme.action)
                        HStack(spacing: 8) {
                            Text(name.isEmpty ? "Add your name" : name)
                                .font(Theme.font(name.isEmpty ? 21 : 27, .black))
                                .foregroundStyle(name.isEmpty ? Theme.muted : Theme.ink)
                                .lineLimit(1)
                                .minimumScaleFactor(0.6)
                            SVGShape(d: "M4 20h4L19 9l-4-4L4 16zM13.5 6.5l4 4", viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
                                .stroke(Theme.action, style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
                                .frame(width: 13, height: 13)
                                .frame(width: 26, height: 26)
                                .background(Circle().fill(Theme.periWash))
                        }
                        Text("Level \(level) · \(levelName)")
                            .font(Theme.font(15, .heavy))
                            .foregroundStyle(Theme.ink)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                        Text(daysWithGoj == 1 ? "Day 1 with Goj" : "Day \(daysWithGoj) with Goj")
                            .font(Theme.font(13, .bold))
                            .foregroundStyle(Theme.muted)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 18)
                .padding(.top, 30)
                .padding(.bottom, 16)
                .background(alignment: .bottomTrailing) { stamp }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel("\(name.isEmpty ? "No name yet" : name). Level \(level), \(levelName). Day \(daysWithGoj) with Goj")
            .accessibilityHint("Change your name")
            .accessibilityAddTraits(.isButton)

            cells
                .padding(.horizontal, 12)
                .padding(.bottom, 14)

            tabs
                .padding(8)
        }
        .meCard()
        .overlay(alignment: .top) { clip.offset(y: -12) }
    }

    // MARK: Pieces

    /// The clip a card hangs from.
    private var clip: some View {
        RoundedRectangle(cornerRadius: 11, style: .continuous)
            .fill(Theme.periSoft)
            .frame(width: 62, height: 28)
            .overlay(Capsule().fill(Color(hex: 0x4660D8)).frame(width: 28, height: 8))
            .overlay(alignment: .top) {
                Capsule().fill(.white.opacity(0.35)).frame(width: 40, height: 3).padding(.top, 4)
            }
            .shadow(color: Theme.periShadow, radius: 6, y: 4)
            .accessibilityHidden(true)
    }

    private var portrait: some View {
        Image("GojHead")
            .resizable()
            .scaledToFit()
            .frame(width: 84)
            .offset(y: 16)
            .frame(width: 92, height: 108)
            .background(
                LinearGradient(colors: [Theme.periLight, Theme.peri], startPoint: .top, endPoint: .bottom)
                    .overlay(alignment: .topLeading) {
                        SVGShape(d: sparklePath, viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
                            .fill(.white.opacity(0.8))
                            .frame(width: 14, height: 14)
                            .padding(10)
                    }
            )
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: 22, style: .continuous).strokeBorder(Theme.periWash, lineWidth: 3))
            .accessibilityHidden(true)
    }

    /// A faint paw stamp, like the mark on a membership card.
    private var stamp: some View {
        ZStack {
            Circle().strokeBorder(Theme.periWash, style: StrokeStyle(lineWidth: 2.5, dash: [5, 5]))
            PawShape().fill(Theme.periWash).frame(width: 40, height: 40)
        }
        .frame(width: 78, height: 78)
        .rotationEffect(.degrees(-16))
        .offset(x: -14, y: -8)
        .accessibilityHidden(true)
    }

    private var cells: some View {
        let items: [(String, String)]
        switch tab {
        case .stats:
            items = [("\(store.tripIndex * store.pawsPerTrip + store.paws)", "paws earned"),
                     ("\(store.longestStreak)", store.longestStreak == 1 ? "day best streak" : "days best streak"),
                     ("\(store.choreLogs.count)", store.choreLogs.count == 1 ? "quest done" : "quests done")]
        case .rhythm:
            items = [(bestTime ?? "Not yet", "best time"),
                     ("\(tickedThisWeek)", "ticked this week"),
                     ("\(moodsThisMonth)", moodsThisMonth == 1 ? "mood check-in" : "mood check-ins")]
        case .style:
            items = [(store.worn.first?.name ?? "Nothing", "wearing now"),
                     ("\(store.ownedOutfits.count)/\(OutfitID.allCases.count)", "outfits"),
                     ("\(store.stars)", store.stars == 1 ? "star to spend" : "stars to spend")]
        }
        let stacked = typeSize >= .xxLarge
        let layout = stacked ? AnyLayout(VStackLayout(spacing: 6)) : AnyLayout(HStackLayout(spacing: 6))
        return layout {
            ForEach(Array(items.enumerated()), id: \.offset) { _, item in
                VStack(spacing: 0) {
                    Text(item.0)
                        .font(Theme.font(20, .black))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.6)
                    Text(item.1)
                        .font(Theme.font(12, .heavy))
                        .foregroundStyle(Theme.muted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .padding(.horizontal, 6)
                .frame(maxWidth: .infinity, minHeight: 56)
                .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Theme.periWash.opacity(0.55)))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel("\(item.0) \(item.1)")
            }
        }
        .id(tab)
        .transition(.opacity)
    }

    private var tabs: some View {
        HStack(spacing: 4) {
            ForEach(Tab.allCases, id: \.self) { t in
                Button {
                    guard t != tab else { return }
                    Haptics.tap()
                    withAnimation(.easeOut(duration: 0.18)) { storedTab = t.rawValue }
                } label: {
                    Text(t.rawValue.uppercased())
                        .font(Theme.font(14, .black))
                        .tracking(0.8)
                        .foregroundStyle(t == tab ? Color.white : Theme.action)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, minHeight: 44)
                        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(t == tab ? AnyShapeStyle(Theme.periSoft) : AnyShapeStyle(Color.clear)))
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(t.rawValue)
                .accessibilityAddTraits(t == tab ? [.isSelected, .isButton] : .isButton)
            }
        }
        .padding(4)
        .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Theme.periWash))
    }

    // MARK: Numbers

    /// The part of the day with the most ticks in the last 30 days.
    private var bestTime: String? {
        let cal = Calendar.current
        let since = cal.date(byAdding: .day, value: -30, to: Date()) ?? Date()
        var counts: [String: Int] = [:]
        for c in store.completions where c.date >= since {
            let hour = cal.component(.hour, from: c.date)
            counts[hour < 12 ? "Mornings" : (hour < 17 ? "Afternoons" : "Evenings"), default: 0] += 1
        }
        return counts.max { $0.value < $1.value }?.key
    }

    private var tickedThisWeek: Int {
        guard let monday = store.thisWeek.first else { return 0 }
        let start = Calendar.current.startOfDay(for: monday)
        return store.completions.filter { $0.date >= start }.count
    }

    private var moodsThisMonth: Int {
        let cal = Calendar.current
        guard let month = cal.dateInterval(of: .month, for: Date()) else { return 0 }
        let count = cal.range(of: .day, in: .month, for: Date())?.count ?? 30
        return (0..<count).compactMap { cal.date(byAdding: .day, value: $0, to: month.start) }
            .filter { store.mood(on: $0) != nil }.count
    }
}

// MARK: - Trip card

/// Goj's current trip as a little scene: a dotted path of five steps (one per habit), Goj on the
/// step he has reached, the gift at the end and the paw count in the corner. A pale sky, so the
/// page has no heavy dark block (owner, 2026-12-08).
struct TripCard: View {
    @EnvironmentObject private var store: HabitStore

    private let height: CGFloat = 158

    var body: some View {
        let steps = store.pawsPerTrip / store.pawsPerHabit
        let reached = min(steps - 1, store.paws / store.pawsPerHabit)
        GeometryReader { geo in
            let w = geo.size.width
            let point: (CGFloat) -> CGPoint = { t in
                CGPoint(x: 38 + t * (w - 38 - 50), y: 108 - 40 * t + 11 * sin(t * .pi * 3))
            }
            ZStack(alignment: .topLeading) {
                // Clouds
                Capsule().fill(.white.opacity(0.9)).frame(width: 96, height: 30).offset(x: w - 150, y: 18)
                Capsule().fill(.white.opacity(0.9)).frame(width: 60, height: 24).offset(x: w - 96, y: 34)
                Capsule().fill(.white.opacity(0.8)).frame(width: 120, height: 34).offset(x: -30, y: 118)

                Path { p in
                    p.move(to: point(0))
                    for i in 1...40 { p.addLine(to: point(CGFloat(i) / 40)) }
                }
                .stroke(Theme.peri.opacity(0.55), style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [1, 9]))

                ForEach(0..<steps, id: \.self) { i in
                    let pt = point(CGFloat(i) / CGFloat(steps))
                    Circle()
                        .fill(i <= reached ? Theme.peri : Color(hex: 0xBFCBF8))
                        .frame(width: i == reached ? 16 : 11, height: i == reached ? 16 : 11)
                        .overlay(Circle().fill(.white).frame(width: 7, height: 7).opacity(i == reached ? 1 : 0))
                        .position(pt)
                }

                Image("icon-gift")
                    .resizable().scaledToFit()
                    .frame(width: 26, height: 26)
                    .frame(width: 42, height: 42)
                    .background(Circle().fill(.white).shadow(color: Theme.periShadow.opacity(0.6), radius: 6, y: 3))
                    .position(point(1))

                let here = point(CGFloat(reached) / CGFloat(steps))
                Image("GojHead")
                    .resizable().scaledToFit()
                    .frame(width: 46)
                    .position(x: here.x, y: here.y - 30)

                HStack(spacing: 6) {
                    Image("icon-map").resizable().scaledToFit().frame(width: 18, height: 18)
                    Text("Trip \(store.tripIndex + 1) · \(store.tripName)")
                        .font(Theme.font(13, .black))
                        .foregroundStyle(Theme.action)
                        .lineLimit(1)
                }
                .padding(.horizontal, 12)
                .frame(height: 30)
                .background(Capsule().fill(.white).shadow(color: Theme.periShadow.opacity(0.35), radius: 5, y: 2))
                .padding(14)
            }
        }
        .frame(height: height)
        .background(LinearGradient(colors: [Color(hex: 0xD9E2FF), Color(hex: 0xF1F4FF)], startPoint: .top, endPoint: .bottom))
        .overlay(alignment: .bottomTrailing) {
            HStack(spacing: 5) {
                Text("\(store.paws)/\(store.pawsPerTrip)")
                    .font(Theme.font(15, .black))
                    .foregroundStyle(.white)
                    .monospacedDigit()
                PawShape().fill(.white).frame(width: 16, height: 16)
            }
            .padding(.leading, 16)
            .padding(.trailing, 18)
            .frame(height: 38)
            .background(UnevenRoundedRectangle(topLeadingRadius: 22, style: .continuous).fill(Theme.periSoft))
        }
        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .overlay(RoundedRectangle(cornerRadius: 30, style: .continuous).strokeBorder(.white, lineWidth: 4))
        .shadow(color: Theme.periShadow, radius: 15, y: 10)
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Trip \(store.tripIndex + 1), \(store.tripName). \(store.paws) of \(store.pawsPerTrip) paws. A gift waits at the end.")
    }
}

// MARK: - Notebook cards

/// A collection as a ring-bound notebook page: rings on top, a title, the slots, and a solid
/// footer bar with the count and the way in.
struct NotebookCard<Slots: View, Badge: View>: View {
    var title: String
    var note: String
    var count: String
    var action: () -> Void
    @ViewBuilder var badge: () -> Badge
    @ViewBuilder var slots: () -> Slots

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .firstTextBaseline) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(title)
                            .font(Theme.font(21, .black))
                            .foregroundStyle(Theme.ink)
                        Text(note)
                            .font(Theme.font(13, .bold))
                            .foregroundStyle(Theme.muted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 8)
                    badge()
                }
                .padding(.horizontal, 20)
                .padding(.top, 30)

                slots()
                    .padding(.horizontal, 16)
                    .padding(.top, 14)
                    .padding(.bottom, 16)

                HStack {
                    Text(count)
                        .font(Theme.font(17, .black))
                        .foregroundStyle(.white)
                        .monospacedDigit()
                    Spacer()
                    RoundChevron(onColour: true)
                }
                .padding(.leading, 18)
                .padding(.trailing, 10)
                .frame(minHeight: 52)
                .background(
                    UnevenRoundedRectangle(topLeadingRadius: 16, bottomLeadingRadius: 24,
                                           bottomTrailingRadius: 24, topTrailingRadius: 16, style: .continuous)
                        .fill(Theme.periSoft)
                )
                .padding(6)
            }
            .meCard()
            .overlay(alignment: .top) { rings }
            .contentShape(Rectangle())
        }
        .buttonStyle(PressScale())
    }

    private var rings: some View {
        HStack(spacing: 0) {
            ForEach(0..<7, id: \.self) { _ in
                ZStack(alignment: .bottom) {
                    Circle().fill(Color(hex: 0xC9D3F8)).frame(width: 10, height: 10)
                    Capsule()
                        .fill(LinearGradient(colors: [.white, Color(hex: 0xDCE3FB)], startPoint: .leading, endPoint: .trailing))
                        .frame(width: 8, height: 24)
                        .shadow(color: Theme.periShadow, radius: 2, y: 1)
                        .offset(y: -4)
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.horizontal, 26)
        .offset(y: -10)
        .accessibilityHidden(true)
    }
}

/// Goj's outfits: owned ones in colour, the rest as pale shapes with their price.
struct ClosetNotebook: View {
    @EnvironmentObject private var store: HabitStore
    var action: () -> Void

    var body: some View {
        let owned = store.ownedOutfits.count
        NotebookCard(title: "Goj's closet",
                     note: owned == 0 ? "Stars from trips buy outfits" : "Tap to dress Goj",
                     count: "\(owned) / \(OutfitID.allCases.count)",
                     action: action) {
            HStack(spacing: 5) {
                GlossyIcon(name: "glossy-star", size: 20)
                Text("\(store.stars)")
                    .font(Theme.font(15, .black))
                    .foregroundStyle(Theme.ink)
                    .monospacedDigit()
            }
            .padding(.leading, 8)
            .padding(.trailing, 12)
            .frame(height: 32)
            .background(Capsule().fill(Theme.periWash))
        } slots: {
            HStack(alignment: .top, spacing: 8) {
                ForEach(OutfitID.allCases) { outfit in
                    let has = store.owns(outfit)
                    VStack(spacing: 6) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 20, style: .continuous)
                                .fill(has ? AnyShapeStyle(LinearGradient(colors: [outfit.tile.opacity(0.55), outfit.tile],
                                                                        startPoint: .top, endPoint: .bottom))
                                          : AnyShapeStyle(Theme.periWash.opacity(0.6)))
                            if has {
                                Image(outfit.icon).resizable().scaledToFit().padding(13)
                            } else {
                                Image(outfit.icon).renderingMode(.template).resizable().scaledToFit().padding(13)
                                    .foregroundStyle(Color(hex: 0xC3CDF4))
                            }
                        }
                        .aspectRatio(1, contentMode: .fit)
                        .overlay(alignment: .topTrailing) {
                            if store.isWearing(outfit) {
                                Circle().fill(Theme.doneGreen).frame(width: 18, height: 18)
                                    .overlay(
                                        SVGShape(d: "M5 12l5 5 9-10", viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
                                            .stroke(.white, style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
                                            .frame(width: 10, height: 10)
                                    )
                                    .overlay(Circle().stroke(.white, lineWidth: 2))
                                    .offset(x: 4, y: -4)
                            }
                        }
                        if has {
                            Text(outfit.name)
                                .font(Theme.font(12, .heavy))
                                .foregroundStyle(Theme.ink)
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        } else {
                            HStack(spacing: 3) {
                                GlossyIcon(name: "glossy-star", size: 13)
                                Text("\(outfit.price)")
                                    .font(Theme.font(12, .heavy))
                                    .foregroundStyle(Theme.muted)
                            }
                        }
                    }
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Goj's closet. \(owned) of \(OutfitID.allCases.count) outfits. \(store.stars) stars to spend")
        .accessibilityHint("Opens the closet")
        .accessibilityAddTraits(.isButton)
    }
}

/// The ten chores from the wheel and the Lucky Paw cards: each one fills in once it has been done.
struct QuestNotebook: View {
    @EnvironmentObject private var store: HabitStore
    var action: () -> Void

    var body: some View {
        let done = Set(store.choreLogs.map(\.chore))
        let found = Chore.all.filter { done.contains($0.sentence) }.count
        NotebookCard(title: "Quest log",
                     note: found == 0 ? "Spin the wheel or scratch a card" : "Every chore you have met",
                     count: "\(found) / \(Chore.all.count)",
                     action: action) {
            EmptyView()
        } slots: {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: 5), spacing: 8) {
                ForEach(Chore.all) { chore in
                    let has = done.contains(chore.sentence)
                    ZStack {
                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                            .fill(has ? chore.fill : Theme.periWash.opacity(0.6))
                        if has {
                            SVGShape(d: chore.icon, viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
                                .stroke(chore.ink, style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))
                                .frame(width: 26, height: 26)
                        } else {
                            Text("?")
                                .font(Theme.font(22, .black, scales: false))
                                .foregroundStyle(Color(hex: 0xB4C0F1))
                        }
                    }
                    .aspectRatio(1, contentMode: .fit)
                }
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Quest log. \(found) of \(Chore.all.count) chores done at least once")
        .accessibilityHint("Opens Quests")
        .accessibilityAddTraits(.isButton)
    }
}
