import SwiftUI

/// Quests: the seasonal event, today's three quests, and Goj's closet.
struct QuestsView: View {
    @EnvironmentObject private var store: HabitStore
    @EnvironmentObject private var nav: GojNav

    @State private var showMood = false
    @State private var showCloset = false
    @State private var buying: OutfitID? = nil
    @State private var notEnough: OutfitID? = nil

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                ScreenHeader(title: "Quests", subtitle: "Little goals, real rewards", pose: "PoseHappy",
                             trailingWidth: 96) {
                    StarsBadge(stars: store.stars)
                }
                .padding(.top, 8)

                if let event = SeasonalEvent.current() {
                    EventCard(event: event)
                        .padding(.horizontal, 16)
                } else {
                    Color.clear.frame(height: 1)
                }

                SectionHeading(title: "Today's quests") {
                    TimelineView(.periodic(from: .now, by: 60)) { context in
                        Text("New in \(Self.untilMidnight(from: context.date))")
                            .font(Theme.font(15, .bold))
                            .foregroundStyle(Theme.muted)
                    }
                }

                VStack(spacing: 14) {
                    ForEach(store.todaysQuests) { quest in
                        QuestRow(quest: quest) { open(quest) }
                    }
                }
                .padding(.horizontal, 16)

                SectionHeading(title: "Goj's closet") {
                    Button("See all") {
                        Haptics.tap()
                        showCloset = true
                    }
                    .font(Theme.font(16, .heavy))
                    .foregroundStyle(Theme.link)
                    .frame(minHeight: 44)
                }
                .padding(.bottom, -6)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 14) {
                        ForEach(OutfitID.allCases) { outfit in
                            OutfitCard(outfit: outfit) { tap(outfit) }
                                .frame(width: 124)
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                }
            }
            .padding(.bottom, 30)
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
        HStack(spacing: 6) {
            Image("icon-star").resizable().frame(width: 26, height: 26)
            Text("\(stars)")
                .font(Theme.font(17, .heavy))
                .foregroundStyle(Theme.ink)
                .contentTransition(.numericText())
        }
        .padding(.leading, 10)
        .padding(.trailing, 16)
        .frame(minHeight: 44)
        .outlinedPill()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(stars) stars")
    }
}

// MARK: - Event

struct EventCard: View {
    @EnvironmentObject private var store: HabitStore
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
        if joined { return "Do all 3 quests on \(event.daysNeeded) days. \(store.eventProgress(event)) of \(event.daysNeeded) so far." }
        return event.prize
    }

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Eyebrow(text: eyebrow, color: Theme.link)
                Text(event.name)
                    .font(Theme.font(22, .heavy))
                    .foregroundStyle(Theme.ink)
                Text(subtitle)
                    .font(Theme.font(14, .bold))
                    .foregroundStyle(Theme.muted)
                    .fixedSize(horizontal: false, vertical: true)
                if joined && !won {
                    GojProgressBar(fraction: CGFloat(store.eventProgress(event)) / CGFloat(event.daysNeeded), height: 10)
                        .padding(.top, 6)
                }
            }
            Spacer(minLength: 4)
            if running && !joined {
                Button("Join") {
                    Haptics.success()
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.75)) { store.join(event) }
                }
                .font(Theme.font(18, .heavy))
                .foregroundStyle(.white)
                .padding(.horizontal, 22)
                .frame(minHeight: 52)
                .background(Capsule().fill(Theme.sky))
                .buttonStyle(.plain)
            } else if won || joined {
                Image(systemName: won ? "checkmark" : "sparkles")
                    .font(.system(size: 18, weight: .heavy))
                    .foregroundStyle(won ? .white : Theme.sky)
                    .frame(width: 48, height: 48)
                    .background(Circle().fill(won ? Theme.sky : Theme.skyWash))
                    .accessibilityHidden(true)
            }
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 22)
        .card(radius: 30)
    }
}

// MARK: - Quest row

struct QuestRow: View {
    var quest: Quest
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 14) {
                Image(quest.icon).resizable().scaledToFit().frame(width: 34, height: 34)
                    .frame(width: 56, height: 56)
                    .background(Circle().fill(Theme.skyWash))
                VStack(alignment: .leading, spacing: 10) {
                    Text(quest.title)
                        .font(Theme.font(17, .heavy))
                        .foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    HStack(spacing: 10) {
                        GojProgressBar(fraction: quest.fraction, height: 10)
                        Text("\(quest.progress)/\(quest.goal)")
                            .font(Theme.font(14, .heavy))
                            .foregroundStyle(Theme.muted)
                            .monospacedDigit()
                    }
                }
                VStack(spacing: 2) {
                    if quest.claimed {
                        Image(systemName: "checkmark")
                            .font(.system(size: 16, weight: .heavy))
                            .foregroundStyle(.white)
                    } else {
                        Image("icon-paw").resizable().frame(width: 22, height: 22)
                    }
                    Text("+\(quest.reward)")
                        .font(Theme.font(14, .heavy))
                        .foregroundStyle(quest.claimed ? .white : Theme.ink)
                }
                .frame(width: 56, height: 60)
                .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(quest.claimed ? Theme.sky : Theme.skyWash))
            }
            .padding(16)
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
                    .frame(width: 50, height: 50)
                    .frame(width: 72, height: 72)
                    .background(Circle().fill(outfit.tile))
                    .padding(.top, 4)
                Text(outfit.name)
                    .font(Theme.font(16, .heavy))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
                status
            }
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity, minHeight: 160)
            .card(radius: 28)
            .overlay(alignment: .topTrailing) {
                if !store.owns(outfit) {
                    Image("icon-lock").resizable().frame(width: 20, height: 20).padding(12)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityAddTraits(.isButton)
    }

    @ViewBuilder
    private var status: some View {
        if store.wearing == outfit {
            Text("Wearing")
                .font(Theme.font(14, .heavy))
                .foregroundStyle(.white)
                .padding(.horizontal, 12)
                .frame(minHeight: 28)
                .background(Capsule().fill(Theme.sky))
        } else if store.owns(outfit) {
            Text("Owned")
                .font(Theme.font(14, .heavy))
                .foregroundStyle(Theme.link)
                .frame(minHeight: 28)
        } else {
            HStack(spacing: 4) {
                Image("icon-star").resizable().frame(width: 18, height: 18)
                Text("\(outfit.price)").font(Theme.font(15, .heavy)).foregroundStyle(Theme.ink)
            }
            .frame(minHeight: 28)
        }
    }

    private var label: String {
        if store.wearing == outfit { return "\(outfit.name), wearing. Tap to take off." }
        if store.owns(outfit) { return "\(outfit.name), owned. Tap to wear." }
        return "\(outfit.name), \(outfit.price) stars. Locked."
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
