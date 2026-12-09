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
                    .frame(width: 44, height: 44)
                    .frame(width: 60, height: 60)
                    .background(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .fill(LinearGradient(colors: [outfit.tile.opacity(0.55), outfit.tile],
                                                 startPoint: .top, endPoint: .bottom))
                    )
                Text(outfit.name)
                    .font(Theme.font(15, .heavy))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                status
            }
            .padding(.vertical, 14)
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity, minHeight: 146)
            .card(radius: 24)
        }
        .buttonStyle(PressScale())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
        .accessibilityAddTraits(.isButton)
    }

    @ViewBuilder
    private var status: some View {
        if store.isWearing(outfit) {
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
        if store.isWearing(outfit) { return "\(outfit.name), wearing. Tap to take off." }
        if store.owns(outfit) { return "\(outfit.name), owned. Tap to wear." }
        return "\(outfit.name), \(outfit.price) stars."
    }
}

/// Goj in what he has on (his Home parts, swaying and blinking, with the outfit layers), so the
/// closet shows the look before you go back to Home.
struct GojDressed: View {
    var wearing: [OutfitID]

    var body: some View {
        ZStack {
            ForEach(wearing.filter { $0.slot == .floor }) { Image($0.layer).resizable().scaledToFit().transition(.opacity) }
            GojHomeRig(autoBlink: true)
            ForEach(wearing.filter { $0.slot != .floor }) { outfit in
                Image(outfit.layer).resizable().scaledToFit().transition(.opacity)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(wearing.isEmpty ? "Goj, no outfit on"
                            : "Goj wearing the " + wearing.map { $0.name.lowercased() }.joined(separator: " and the "))
    }
}

/// Every outfit, grouped by where it goes: one hat, one neck piece and the rug can be worn together.
struct ClosetView: View {
    @EnvironmentObject private var store: HabitStore
    @State private var buying: OutfitID? = nil
    @State private var note: String? = nil

    private let columns = [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)]

    var body: some View {
        ToolSheet(title: "Goj's closet", pose: "PoseWave",
                  line: note ?? "Stars come from finished trips. Pick a look.", tint: Color(hex: 0xC8DCF5)) {
            HStack {
                Text("\(store.ownedOutfits.count) of \(OutfitID.allCases.count)")
                    .font(Theme.font(15, .heavy))
                    .foregroundStyle(Theme.muted)
                Spacer()
                StarsBadge(stars: store.stars)
            }
            // The look he has on right now.
            GojDressed(wearing: store.worn)
                .frame(height: 170)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(LinearGradient(colors: [Theme.periLight, Theme.peri], startPoint: .top, endPoint: .bottom))
                )
            ForEach(OutfitID.Slot.allCases, id: \.self) { slot in
                Text(slot.title)
                    .font(Theme.font(16, .heavy))
                    .foregroundStyle(Theme.muted)
                    .padding(.top, 4)
                    .accessibilityAddTraits(.isHeader)
                LazyVGrid(columns: columns, spacing: 10) {
                    ForEach(slot.outfits) { outfit in
                        OutfitCard(outfit: outfit) { tap(outfit) }
                    }
                }
            }
            Text("Just for fun. He can wear one from each row at once. Tap one you own to put it on or take it off.")
                .font(Theme.font(13, .semibold))
                .foregroundStyle(Theme.muted)
        }
        .alert(buying.map { "Get the \($0.name.lowercased()) for \($0.price) stars?" } ?? "",
               isPresented: Binding(get: { buying != nil }, set: { if !$0 { buying = nil } })) {
            Button("Buy it") {
                if let b = buying, store.buy(b) {
                    Haptics.success()
                    Chime.shared.play()
                    withAnimation { if !store.isWearing(b) { store.wear(b) } }   // straight on, so the buy shows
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
            if store.isWearing(outfit) { GojSounds.shared.play(.outfitOn) }
            note = store.isWearing(outfit) ? "Looking cool." : "Back to basics."
        } else if store.stars >= outfit.price {
            buying = outfit
        } else {
            note = "\(outfit.price - store.stars) more stars for that one. No rush."
        }
    }
}

// MARK: - Souvenir shelf

/// Every trip's souvenir on shelves of three: the ones Goj has brought back in colour with the
/// place's name, the rest as pale shapes waiting for their trip.
struct SouvenirShelfView: View {
    @EnvironmentObject private var store: HabitStore
    @State private var postcard: Souvenir?

    private var rows: [[Int]] {
        stride(from: 0, to: Souvenir.all.count, by: 3).map { Array($0..<min($0 + 3, Souvenir.all.count)) }
    }

    var body: some View {
        let have = store.souvenirs.count
        ToolSheet(title: "Goj's travels", pose: "PoseWave",
                  line: have == 0 ? "Empty for now. Every trip brings one back."
                      : have == Souvenir.all.count ? "All ten. What a traveller."
                      : "\(have) of \(Souvenir.all.count). One from every trip.",
                  tint: Color(hex: 0xC8DCF5)) {
            sectionTitle("Postcards")
            PostcardRow(have: have) { postcard = $0 }
            sectionTitle("Souvenirs").padding(.top, 6)
            ForEach(rows, id: \.self) { row in
                VStack(spacing: 0) {
                    HStack(alignment: .bottom, spacing: 0) {
                        ForEach(row, id: \.self) { i in
                            item(i, got: i < have).frame(maxWidth: .infinity)
                        }
                        // A short last shelf keeps its things at the left.
                        ForEach(0..<(3 - row.count), id: \.self) { _ in Color.clear.frame(maxWidth: .infinity, maxHeight: 1) }
                    }
                    Capsule()
                        .fill(LinearGradient(colors: [Color(hex: 0xDCE3FF), Color(hex: 0xC9D3FB)], startPoint: .top, endPoint: .bottom))
                        .frame(height: 12)
                        .padding(.top, -2)
                        .accessibilityHidden(true)
                    HStack(alignment: .top, spacing: 0) {
                        ForEach(row, id: \.self) { i in
                            Text(i < have ? Souvenir.all[i].place : "Trip \(i + 1)")
                                .font(Theme.font(13, .heavy))
                                .foregroundStyle(i < have ? Theme.ink : Theme.muted)
                                .multilineTextAlignment(.center)
                                .lineLimit(2)
                                .minimumScaleFactor(0.8)
                                .frame(maxWidth: .infinity)
                                .accessibilityHidden(true)
                        }
                        ForEach(0..<(3 - row.count), id: \.self) { _ in Color.clear.frame(maxWidth: .infinity, maxHeight: 1) }
                    }
                    .padding(.top, 8)
                }
                .padding(.bottom, 6)
            }
            Text("Goj goes on a trip every \(store.pawsPerTrip) paws. He sends a postcard and brings a souvenir back.")
                .font(Theme.font(13, .semibold))
                .foregroundStyle(Theme.muted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .fullScreenCover(item: $postcard) { PostcardView(souvenir: $0) }
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(Theme.font(16, .heavy))
            .foregroundStyle(Theme.muted)
            .accessibilityAddTraits(.isHeader)
    }

    private func item(_ i: Int, got: Bool) -> some View {
        Group {
            if got {
                Image(Souvenir.all[i].asset).resizable().scaledToFit()
            } else {
                Image(Souvenir.all[i].asset).renderingMode(.template).resizable().scaledToFit()
                    .foregroundStyle(Color(hex: 0xE3E8FA))
            }
        }
        .frame(width: 82, height: 82)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(got ? "\(Souvenir.all[i].place) souvenir" : "Trip \(i + 1), not yet")
    }
}

// MARK: - Mood check-in

struct MoodCheckInView: View {
    @EnvironmentObject private var store: HabitStore
    @Environment(\.dismiss) private var dismiss
    @State private var earned = 0      // paws this check-in gave, so Goj can say so

    var body: some View {
        ToolSheet(title: "How's your brain today?", pose: store.moodToday?.pose ?? "PoseThink",
                  line: store.moodToday == nil ? "No wrong answers."
                      : earned > 0 ? "Got it. \(earned) paws for checking in." : "Got it. Thanks for checking in.",
                  tint: Color(hex: 0xFFE6EE)) {
            ForEach(Mood.allCases) { mood in
                Button {
                    Haptics.success()
                    earned = store.checkIn(mood)
                    // A moment longer when there is a line about paws to read.
                    DispatchQueue.main.asyncAfter(deadline: .now() + (earned > 0 ? 1.5 : 0.6)) { dismiss() }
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
