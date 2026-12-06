import SwiftUI

/// Quests: the seasonal event, today's three quests, and Goj's closet.
struct QuestsView: View {
    @EnvironmentObject private var store: HabitStore
    @EnvironmentObject private var nav: GojNav
    @Environment(\.dynamicTypeSize) private var typeSize

    @State private var showMood = false
    @State private var showCloset = false
    @State private var buying: OutfitID? = nil
    @State private var notEnough: OutfitID? = nil

    /// The three looks shown on the page; "See all" opens every one.
    private let featured: [OutfitID] = [.scarf, .beanie, .bowTie]

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                header
                    .padding(.horizontal, 20)
                    .padding(.top, 14)
                    .padding(.bottom, 18)

                if let event = SeasonalEvent.current() {
                    EventCard(event: event)
                        .padding(.horizontal, 20)
                }

                SectionHeading(title: "Today") {
                    TimelineView(.periodic(from: .now, by: 60)) { context in
                        Text("New in \(Self.untilMidnight(from: context.date))")
                            .font(Theme.font(15, .heavy))
                            .foregroundStyle(Theme.muted)
                    }
                }

                VStack(spacing: 12) {
                    ForEach(store.todaysQuests) { quest in
                        QuestRow(quest: quest) { open(quest) }
                    }
                }
                .padding(.horizontal, 20)

                SectionHeading(title: "Goj's closet") {
                    Button("See all") {
                        Haptics.tap()
                        showCloset = true
                    }
                    .font(Theme.font(16, .heavy))
                    .foregroundStyle(Theme.link)
                    .frame(minHeight: 44)
                    .accessibilityLabel("See all of Goj's closet")
                }
                .padding(.bottom, -4)

                closetRow
                    .padding(.horizontal, 20)
            }
            .padding(.bottom, 130)
        }
        .background(GojPageBackground())
        .sheet(isPresented: $showMood) { MoodCheckInView().environmentObject(store) }
        .sheet(isPresented: $showCloset) {
            ClosetView().environmentObject(store)
        }
        .alert(buying.map { "Get the \($0.name.lowercased()) for \($0.price) stars?" } ?? "",
               isPresented: Binding(get: { buying != nil }, set: { if !$0 { buying = nil } })) {
            Button("Buy it") {
                if let b = buying, store.buy(b) { Haptics.success(); Chime.shared.play() }
                buying = nil
            }
            Button("Not now", role: .cancel) { buying = nil }
        } message: {
            Text("You have \(store.stars) stars.")
        }
        .alert("Not enough stars yet",
               isPresented: Binding(get: { notEnough != nil }, set: { if !$0 { notEnough = nil } })) {
            Button("OK", role: .cancel) { notEnough = nil }
        } message: {
            Text(notEnough.map { "The \($0.name.lowercased()) is \($0.price) stars. You have \(store.stars). Finish a trip with Goj for \(store.starsPerTrip) more." } ?? "")
        }
    }

    private var header: some View {
        HStack(alignment: .center) {
            Text("Quests")
                .font(Theme.font(40, .heavy))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
                .accessibilityAddTraits(.isHeader)
            Spacer(minLength: 8)
            StarsBadge(stars: store.stars)
        }
    }

    @ViewBuilder
    private var closetRow: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 12))
            : AnyLayout(HStackLayout(alignment: .top, spacing: 12))
        layout {
            ForEach(featured) { outfit in
                OutfitCard(outfit: outfit) { tap(outfit) }
            }
        }
    }

    private func open(_ quest: Quest) {
        Haptics.tap()
        switch quest.kind {
        case .tickHabits: nav.openTasks()
        case .focusMinutes: nav.openFocus(minutes: 10)
        case .moodCheckIn: showMood = true
        }
    }

    private func tap(_ outfit: OutfitID) {
        Haptics.tap()
        if store.owns(outfit) {
            withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) { store.wear(outfit) }
        } else if store.stars >= outfit.price {
            buying = outfit
        } else {
            notEnough = outfit
        }
    }

    static func untilMidnight(from date: Date) -> String {
        let cal = Calendar.current
        guard let midnight = cal.date(byAdding: .day, value: 1, to: cal.startOfDay(for: date)) else { return "" }
        let minutes = max(1, Int(midnight.timeIntervalSince(date) / 60))
        return minutes >= 60 ? "\(minutes / 60)h" : "\(minutes)m"
    }
}

// MARK: - Stars

struct StarsBadge: View {
    var stars: Int
    var body: some View {
        HStack(spacing: 8) {
            GlossyIcon(name: "glossy-star", size: 26)
            Text("\(stars)")
                .font(Theme.font(18, .heavy))
                .foregroundStyle(Theme.ink)
                .monospacedDigit()
                .contentTransition(.numericText())
        }
        .padding(.leading, 14)
        .padding(.trailing, 18)
        .frame(minHeight: 46)
        .glassPill()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(stars) stars")
    }
}

// MARK: - Event

struct EventCard: View {
    @EnvironmentObject private var store: HabitStore
    @Environment(\.dynamicTypeSize) private var typeSize
    var event: SeasonalEvent

    private var running: Bool { event.isRunning() }
    private var joined: Bool { store.hasJoined(event) }
    private var won: Bool { store.hasWon(event) }

    private var eyebrow: String {
        if !running {
            let d = event.daysUntilStart()
            return "\(event.season) · starts in \(d) \(d == 1 ? "day" : "days")"
        }
        let left = event.daysLeft()
        return "\(event.season) · \(left) \(left == 1 ? "day" : "days") left"
    }

    private var subtitle: String {
        if won { return event.prizeOutfit.map { "You won Goj's star \($0.name.lowercased()). So cool." } ?? "You won \(event.prizeStars) stars. So cool." }
        if joined { return "All 3 quests on \(event.daysNeeded) days. \(store.eventProgress(event)) of \(event.daysNeeded) so far." }
        return event.prize
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            scene
            VStack(alignment: .leading, spacing: 0) {
                Text(eyebrow.uppercased())
                    .font(Theme.font(12, .heavy))
                    .tracking(1.4)
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                    .padding(.horizontal, 12)
                    .frame(minHeight: 26)
                    .background(Capsule().fill(Color.white.opacity(0.2)))
                Text(event.name)
                    .font(Theme.font(26, .heavy))
                    .lineLimit(typeSize.isAccessibilitySize ? nil : 1)
                    .minimumScaleFactor(0.8)
                    .foregroundStyle(.white)
                    .shadow(color: Color(hex: 0x142B4D, opacity: 0.25), radius: 6, x: 0, y: 2)
                    .padding(.top, 14)
                Text(subtitle)
                    .font(Theme.font(15, .heavy))
                    .foregroundStyle(.white.opacity(0.95))
                    .shadow(color: Color(hex: 0x142B4D, opacity: 0.25), radius: 4, x: 0, y: 1)
                    .frame(maxWidth: 190, alignment: .leading)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.top, 2)
                if joined && !won {
                    GojProgressBar(fraction: CGFloat(store.eventProgress(event)) / CGFloat(event.daysNeeded), height: 8)
                        .frame(width: 150)
                        .padding(.top, 10)
                }
            }
            .padding(.leading, 18)
            .padding(.top, 16)
            .padding(.trailing, 40)
            .accessibilityElement(children: .combine)
        }
        .frame(maxWidth: .infinity, minHeight: 206, maxHeight: typeSize.isAccessibilitySize ? nil : 206, alignment: .topLeading)
        .clipShape(RoundedRectangle(cornerRadius: 30, style: .continuous))
        .shadow(color: Theme.accentBottom.opacity(0.18), radius: 16, x: 0, y: 10)
        .overlay(alignment: .bottomTrailing) { action.padding(.trailing, 16).padding(.bottom, 18) }
    }

    /// Stargazing art, shifted right so Goj sits on the right half; the left is the same sky and snow.
    private var scene: some View {
        GeometryReader { geo in
            let w = geo.size.width
            ZStack(alignment: .topLeading) {
                // Same sky as the art's left edge, so the shifted art blends in.
                LinearGradient(stops: [.init(color: Color(hex: 0x2A5087), location: 0),
                                       .init(color: Color(hex: 0x4A7FBD), location: 0.42),
                                       .init(color: Color(hex: 0x77B1E8), location: 0.82),
                                       .init(color: Color(hex: 0x8FC4F0), location: 1)],
                               startPoint: .top, endPoint: .bottom)
                Ellipse()
                    .fill(Color(hex: 0xE8F7FF))
                    .frame(width: w * 0.85, height: 110)
                    .offset(x: -w * 0.18, y: geo.size.height - 40)
                Image("SceneStargazing")
                    .resizable()
                    .frame(width: w, height: w * 900 / 1170)
                    .mask(
                        LinearGradient(stops: [.init(color: .clear, location: 0), .init(color: .black, location: 0.3)],
                                       startPoint: .leading, endPoint: .trailing)
                    )
                    .offset(x: w * 0.21, y: -10)
            }
        }
        .accessibilityHidden(true)
    }

    @ViewBuilder
    private var action: some View {
        if running && !joined {
            Button {
                Haptics.success()
                withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) { store.join(event) }
            } label: {
                Text("Join")
                    .font(Theme.font(18, .heavy))
                    .foregroundStyle(Theme.link)
                    .padding(.horizontal, 26)
                    .frame(minHeight: 48)
                    .background(Capsule().fill(Color.white))
                    .shadow(color: Color(hex: 0x142B4D, opacity: 0.18), radius: 10, x: 0, y: 6)
            }
            .buttonStyle(PressScale())
            .accessibilityLabel("Join \(event.name)")
        } else if won {
            Image(systemName: "checkmark")
                .font(.system(size: 18, weight: .heavy))
                .foregroundStyle(.white)
                .frame(width: 48, height: 48)
                .background(Circle().fill(Theme.accent))
                .accessibilityLabel("Won")
        } else if joined {
            Text("Joined")
                .font(Theme.font(15, .heavy))
                .foregroundStyle(Theme.link)
                .padding(.horizontal, 16)
                .frame(minHeight: 36)
                .background(Capsule().fill(Color.white.opacity(0.9)))
        }
    }
}

// MARK: - Quest row

struct QuestRow: View {
    var quest: Quest
    var action: () -> Void

    private var glossy: String {
        switch quest.kind {
        case .tickHabits: return "glossy-paw"
        case .focusMinutes: return "glossy-timer"
        case .moodCheckIn: return "glossy-heart"
        }
    }

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                GlossyIcon(name: glossy, size: 34)
                    .frame(width: 54, height: 54)
                    .rowFill(radius: 18)
                VStack(alignment: .leading, spacing: 10) {
                    Text(quest.title)
                        .font(Theme.font(17, .heavy))
                        .foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 10) {
                        GojProgressBar(fraction: quest.fraction, height: 9)
                        Text("\(quest.progress)/\(quest.goal)")
                            .font(Theme.font(15, .heavy))
                            .foregroundStyle(Theme.muted)
                            .monospacedDigit()
                    }
                }
                VStack(spacing: 3) {
                    if quest.claimed {
                        Image(systemName: "checkmark")
                            .font(.system(size: 13, weight: .heavy))
                            .foregroundStyle(.white)
                            .frame(width: 26, height: 26)
                            .background(Circle().fill(Theme.accent))
                    } else {
                        GlossyIcon(name: "glossy-paw", size: 26)
                    }
                    Text("+\(quest.reward)")
                        .font(Theme.font(16, .heavy))
                        .foregroundStyle(Theme.link)
                }
                .frame(width: 48)
            }
            .padding(14)
            .card(radius: 28)
        }
        .buttonStyle(PressScale())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(quest.title). \(quest.progress) of \(quest.goal). \(quest.claimed ? "Done, earned" : "Earns") \(quest.reward) paws")
        .accessibilityAddTraits(.isButton)
    }
}

// MARK: - Closet

struct OutfitCard: View {
    @EnvironmentObject private var store: HabitStore
    var outfit: OutfitID
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                Image(outfit.icon)
                    .resizable()
                    .scaledToFit()
                    .frame(width: 46, height: 46)
                    .frame(width: 64, height: 64)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(LinearGradient(colors: [outfit.tile.opacity(0.55), outfit.tile],
                                                 startPoint: .top, endPoint: .bottom))
                    )
                Text(outfit.name)
                    .font(Theme.font(16, .heavy))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                status
            }
            .padding(.vertical, 14)
            .padding(.horizontal, 6)
            .frame(maxWidth: .infinity, minHeight: 150)
            .card(radius: 26)
        }
        .buttonStyle(PressScale())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityAddTraits(.isButton)
    }

    @ViewBuilder
    private var status: some View {
        if store.wearing == outfit {
            Text("Wearing")
                .font(Theme.font(13, .heavy))
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .frame(minHeight: 26)
                .background(Capsule().fill(Theme.accent))
        } else if store.owns(outfit) {
            Text("Owned")
                .font(Theme.font(13, .heavy))
                .foregroundStyle(Theme.link)
                .padding(.horizontal, 12)
                .frame(minHeight: 26)
                .background(Capsule().fill(Theme.tabTile))
        } else {
            HStack(spacing: 4) {
                GlossyIcon(name: "glossy-star", size: 17)
                Text("\(outfit.price)").font(Theme.font(15, .heavy)).foregroundStyle(Theme.ink)
            }
            .padding(.horizontal, 10)
            .frame(minHeight: 26)
            .background(Capsule().fill(Theme.secondaryFill))
        }
    }

    private var label: String {
        if store.wearing == outfit { return "\(outfit.name), wearing. Tap to take off." }
        if store.owns(outfit) { return "\(outfit.name), owned. Tap to wear." }
        return "\(outfit.name), \(outfit.price) stars."
    }
}

/// Every outfit, bigger.
struct ClosetView: View {
    @EnvironmentObject private var store: HabitStore
    @State private var buying: OutfitID? = nil
    @State private var note: String? = nil

    var body: some View {
        ToolSheet(title: "Goj's closet", pose: "PoseWave",
                  line: note ?? "Stars come from finished trips. Pick a look.", tint: Color(hex: 0xC8DCF5)) {
            HStack {
                Spacer()
                StarsBadge(stars: store.stars)
            }
            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                ForEach(OutfitID.allCases) { outfit in
                    OutfitCard(outfit: outfit) { tap(outfit) }
                }
            }
            Text("Goj's looks are just for fun. Tap one you own to put it on or take it off.")
                .font(Theme.font(13, .semibold))
                .foregroundStyle(Theme.muted)
        }
        .alert(buying.map { "Get the \($0.name.lowercased()) for \($0.price) stars?" } ?? "",
               isPresented: Binding(get: { buying != nil }, set: { if !$0 { buying = nil } })) {
            Button("Buy it") {
                if let b = buying, store.buy(b) {
                    Haptics.success()
                    Chime.shared.play()
                    note = "Ooh. Nice pick."
                }
                buying = nil
            }
            Button("Not now", role: .cancel) { buying = nil }
        }
    }

    private func tap(_ outfit: OutfitID) {
        Haptics.tap()
        if store.owns(outfit) {
            withAnimation { store.wear(outfit) }
            note = store.wearing == outfit ? "Looking cool." : "Back to basics."
        } else if store.stars >= outfit.price {
            buying = outfit
        } else {
            note = "\(outfit.price - store.stars) more stars for that one. No rush."
        }
    }
}

// MARK: - Mood check-in

struct MoodCheckInView: View {
    @EnvironmentObject private var store: HabitStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ToolSheet(title: "How's your brain today?", pose: store.moodToday?.pose ?? "PoseThink",
                  line: store.moodToday == nil ? "No wrong answers." : "Got it. Thanks for checking in.",
                  tint: Color(hex: 0xFFE6EE)) {
            ForEach(Mood.allCases) { mood in
                Button {
                    Haptics.success()
                    store.checkIn(mood)
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.6) { dismiss() }
                } label: {
                    HStack(spacing: 14) {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(mood.color)
                            .frame(width: 44, height: 44)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(mood.rawValue).font(Theme.font(18, .heavy)).foregroundStyle(Theme.ink)
                            Text(mood.blurb).font(Theme.font(14, .semibold)).foregroundStyle(Theme.muted)
                        }
                        Spacer()
                        if store.moodToday == mood {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 24))
                                .foregroundStyle(Theme.sky)
                        }
                    }
                    .padding(12)
                    .card(radius: 20)
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .strokeBorder(store.moodToday == mood ? Theme.sky : .clear, lineWidth: 2.5)
                    )
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(store.moodToday == mood ? .isSelected : [])
            }
        }
    }
}
