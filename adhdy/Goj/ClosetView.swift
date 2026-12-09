import SwiftUI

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

/// Goj standing still in what he has on (the Home idle frame with the outfit layer), so the closet
/// shows the look before you go back to Home.
struct GojDressed: View {
    var wearing: OutfitID?

    private var layer: String? {
        switch wearing {
        case .scarf: return "WearScarf"
        case .beanie: return "WearBeanie"
        case .bowTie: return "WearBow"
        default: return nil
        }
    }

    var body: some View {
        ZStack {
            if wearing == .rug { Image("WearRug").resizable().scaledToFit() }
            Image("GojHomeIdle").resizable().scaledToFit()
            if let layer { Image(layer).resizable().scaledToFit().transition(.opacity) }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(wearing.map { "Goj wearing the \($0.name.lowercased())" } ?? "Goj, no outfit on")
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
            // The look he has on right now.
            GojDressed(wearing: store.wearing)
                .frame(height: 170)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(LinearGradient(colors: [Theme.periLight, Theme.peri], startPoint: .top, endPoint: .bottom))
                )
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
