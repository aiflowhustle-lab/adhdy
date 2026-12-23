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
    var frown = false
    var blush = false

    var body: some View {
        ZStack {
            ForEach(wearing.filter { $0.slot == .floor }) { Image($0.layer).resizable().scaledToFit().transition(.opacity) }
            // Clothes go into the rig, so they tilt and hop with Mei's reactions.
            GojHomeRig(eyes: eyes, act: act, wear: wearing.clothes,
                       happy: happy, autoBlink: eyes == .open, frown: frown, blush: blush)
        }
        // One picture for whoever adds a shadow: without this every part (ears, arms, clothes)
        // casts its own shadow onto his body, which showed as grey marks on his face (owner, 2026-12-11).
        .compositingGroup()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(wearing.isEmpty ? "\(MeiName.shown), no outfit on"
                            : "\(MeiName.shown) wearing the " + wearing.map { $0.name.lowercased() }.joined(separator: " and the "))
    }
}

extension [OutfitID] {
    /// The layers that go into Mei's rig: everything but the floor.
    var clothes: [String] { filter { $0.slot != .floor }.map(\.layer) }
}

// `ClosetView`, the dressing room, is in `DressingRoom.swift`.

// MARK: - Souvenir shelf

/// Every trip's souvenir on shelves of three: the ones Goj has brought back in colour with the
/// place's name, the rest as pale shapes waiting for their trip.
struct SouvenirShelfView: View {
    @EnvironmentObject private var store: HabitStore
    /// From a keepsake: they come first, and Mei talks about them.
    var keepsakesFirst = false
    @State private var postcard: Souvenir?

    private func rows(_ count: Int) -> [[Int]] {
        stride(from: 0, to: count, by: 3).map { Array($0..<min($0 + 3, count)) }
    }

    var body: some View {
        let have = store.souvenirs.count, kept = store.keepsakes()
        ToolSheet(title: "\(MeiName.shown)'s \(keepsakesFirst ? "shelf" : "travels")", pose: "PoseWave",
                  line: keepsakesFirst ? (kept.isEmpty ? "One small thing for every month." : "Look what we have so far.")
                      : have == 0 ? "Empty for now. Every trip brings one back."
                      : have == Souvenir.all.count ? "All twenty. What a traveller."
                      : "One from every trip.",
                  tint: Color(hex: 0xC8DCF5)) {
            if keepsakesFirst { keepsakes(kept) }
            sectionTitle("Postcards")
            PostcardRow(have: have) { postcard = $0 }
            sectionTitle("Souvenirs").padding(.top, 6)
            shelves(Souvenir.shown(have), got: { $0 < have }, label: { $0 < have ? Souvenir.all[$0].place : $0 == have ? "Next" : " " }) { i in
                item(i, got: i < have)
            }
            hint("Your paws take \(MeiName.shown) to the next place. The first trips are short. Longer trips bring more stars.")
            if !keepsakesFirst { keepsakes(kept).padding(.top, 6) }
        }
        .fullScreenCover(item: $postcard) { PostcardView(souvenir: $0) }
    }

    @ViewBuilder
    private func keepsakes(_ kept: Set<Int>) -> some View {
        VStack(alignment: .leading, spacing: 16) {
            sectionTitle("Monthly keepsakes")
            let months = Keepsake.order(kept)
            shelves(12, got: { kept.contains(months[$0]) },
                    label: { kept.contains(months[$0]) ? Keepsake.name(months[$0]) : Keepsake.monthName(months[$0]) }) { i in
                let month = months[i], got = kept.contains(month)
                KeepsakePicture(month: month, got: got)
                    .frame(width: 82, height: 82)
                    .accessibilityHidden(false)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("\(Keepsake.monthName(month)): \(got ? Keepsake.name(month) : "not yet")")
            }
            hint("Tick something on \(Keepsake.daysNeeded) days of a month and \(MeiName.shown) brings you its keepsake. Any \(Keepsake.daysNeeded) days.")
        }
    }

    /// Shelves of three with a name under every thing. A short last shelf keeps its things at the left.
    private func shelves<Thing: View>(_ count: Int, got: @escaping (Int) -> Bool, label: @escaping (Int) -> String,
                                      @ViewBuilder thing: @escaping (Int) -> Thing) -> some View {
        ForEach(rows(count), id: \.self) { row in
            VStack(spacing: 0) {
                HStack(alignment: .bottom, spacing: 0) {
                    ForEach(row, id: \.self) { i in thing(i).frame(maxWidth: .infinity) }
                    ForEach(0..<(3 - row.count), id: \.self) { _ in Color.clear.frame(maxWidth: .infinity, maxHeight: 1) }
                }
                Capsule()
                    .fill(LinearGradient(colors: [Color(hex: 0xDCE3FF), Color(hex: 0xC9D3FB)], startPoint: .top, endPoint: .bottom))
                    .frame(height: 12)
                    .padding(.top, -2)
                    .accessibilityHidden(true)
                HStack(alignment: .top, spacing: 0) {
                    ForEach(row, id: \.self) { i in
                        Text(label(i))
                            .font(Theme.font(13, .heavy))
                            .foregroundStyle(got(i) ? Theme.ink : Theme.muted)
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
    }

    private func hint(_ text: String) -> some View {
        Text(text)
            .font(Theme.font(13, .semibold))
            .foregroundStyle(Theme.muted)
            .fixedSize(horizontal: false, vertical: true)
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
        .accessibilityLabel(got ? "\(Souvenir.all[i].place) souvenir" : "A souvenir for later")
    }
}
