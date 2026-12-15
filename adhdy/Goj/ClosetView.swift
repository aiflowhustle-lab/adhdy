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
    var act: GojHomeRig.Act = .stand
    var eyes: GojHomeRig.Eyes = .open
    var happy = false

    var body: some View {
        ZStack {
            ForEach(wearing.filter { $0.slot == .floor }) { Image($0.layer).resizable().scaledToFit().transition(.opacity) }
            // Clothes go into the rig, so they tilt and hop with Mei's reactions.
            GojHomeRig(eyes: eyes, act: act, wear: wearing.filter { $0.slot != .floor }.map(\.layer),
                       happy: happy, autoBlink: eyes == .open)
        }
        // One picture for whoever adds a shadow: without this every part (ears, arms, clothes)
        // casts its own shadow onto his body, which showed as grey marks on his face (owner, 2026-12-11).
        .compositingGroup()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(wearing.isEmpty ? "Mei, no outfit on"
                            : "Mei wearing the " + wearing.map { $0.name.lowercased() }.joined(separator: " and the "))
    }
}

// `ClosetView`, the dressing room, is in `DressingRoom.swift`.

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
        ToolSheet(title: "Mei's travels", pose: "PoseWave",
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
            Text("Mei goes on a trip every \(store.pawsPerTrip) paws. \(MeiPronoun.subject) sends a postcard and brings a souvenir back.")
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
