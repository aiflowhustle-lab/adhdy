import SwiftUI

// The top of Home's page, piece by piece: what each one shows comes in, what a tap does goes out.

/// "N day streak" at the top; words instead of a zero.
struct StreakPill: View {
    var words: String

    var body: some View {
        HStack(spacing: 6) {
            SoftPaw().fill(Theme.action).frame(width: 16, height: 16)
            Text(words)
                .font(Theme.font(14, .heavy))
                .foregroundStyle(Theme.ink)
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .heavy))
                .foregroundStyle(Theme.ink)
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 32)
        .background(Capsule().fill(Theme.periWash))         // solid: the lantern's cord showed through it
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(words)
        .accessibilityAddTraits(.isHeader)
    }
}

/// Mei's words on one line whenever it fits, a touch smaller if that is what it takes, so the goals start higher.
struct MeiWords: View {
    var words: String

    var body: some View {
        ViewThatFits(in: .horizontal) {
            Text(words).font(Theme.font(16, .heavy)).lineLimit(1)
            Text(words).font(Theme.font(14, .heavy)).lineLimit(1)
            Text(words).font(Theme.font(16, .heavy))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

/// The paws toward the next place, under Mei's feet, and the gift or shop button at the bar's end.
/// It said "Lv.N" too until 2026-12-23: only paws and stars are counted now.
struct PawsBar: View {
    var trip: Int                   // the ones shown: they hold still until the "+5" lands
    var paws: Int
    var left: Int                   // for VoiceOver, always the real number
    var nextPlace: String?
    var giftWaits: Bool
    var newOutfit: String?          // this month's outfit, until its tab in the closet was looked at once
    var landed: Int                 // counts each "+5" that arrives
    var name: String
    var spots: FrameBox
    var openJourney: () -> Void
    var openGift: () -> Void
    var openCloset: () -> Void

    var body: some View {
        let cost = Trip.cost(trip)
        let value = paws
        let fraction = min(1, CGFloat(value) / CGFloat(cost))
        // What the paws are for, in words (2026-12-26): how many are left, and where they lead.
        let toGo = max(0, cost - value)
        let next = Souvenir.all.indices.contains(trip) ? Souvenir.all[trip].place : "a gift"
        return HStack(spacing: 8) {
          // The bar opens Goj's journey: the same paws, as a walk on the map.
          Button {
            Haptics.typeTick()
            openJourney()
          } label: {
            HStack(spacing: 8) {
                GeometryReader { g in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Theme.peri.opacity(0.28))
                        // Paws are the page's one warm colour: the bar fills in gold.
                        Capsule().fill(LinearGradient(colors: [Color(hex: 0xFFD27A), Theme.paw],
                                                      startPoint: .leading, endPoint: .trailing))
                            .overlay {          // a flash of light as the paws land in it
                                Capsule().fill(Color.white)
                                    .keyframeAnimator(initialValue: 0.0, trigger: landed) { light, glow in
                                        light.opacity(glow)
                                    } keyframes: { _ in
                                        LinearKeyframe(0.75, duration: 0.08)
                                        CubicKeyframe(0, duration: 0.5)
                                    }
                            }
                            .frame(width: max(10, g.size.width * fraction))
                            .opacity(fraction > 0 ? 1 : 0)
                    }
                }
                .frame(height: 14)
                HStack(spacing: 3) {
                    Text("\(toGo)")
                        .font(Theme.font(14, .heavy))
                        .foregroundStyle(Theme.ink)
                        .monospacedDigit()
                        .contentTransition(.numericText(value: Double(toGo)))
                    Image("glossy-paw").renderingMode(.template).resizable().scaledToFit()
                        .foregroundStyle(Theme.paw)
                        .frame(width: 15, height: 15)
                        .keyframeAnimator(initialValue: 1.0, trigger: landed) { paw, size in
                            paw.scaleEffect(size)
                        } keyframes: { _ in
                            SpringKeyframe(1.7, duration: 0.14, spring: .snappy)
                            SpringKeyframe(1.0, duration: 0.4, spring: .bouncy)
                        }
                        .remembers("paw", in: spots)
                    Text("to \(next)")
                        .font(Theme.font(14, .heavy))
                        .foregroundStyle(Theme.ink)
                }
                .fixedSize()
                .dynamicTypeSize(...DynamicTypeSize.xLarge)
            }
            .padding(.horizontal, 14)
            .frame(height: 40)                   // medium: was 32 tall in a 270 pt row (owner, 2026-12-11)
            .background(
                Capsule().fill(Theme.pill)
                    .overlay(Capsule().strokeBorder(Color.white.opacity(0.28), lineWidth: 1))
            )
            .animation(.spring(response: 0.5, dampingFraction: 0.8), value: value)
            .frame(minHeight: 44)                // touch target
            .contentShape(Rectangle())
            .padding(.vertical, -2)
          }
          .buttonStyle(PressScale())
          .remembers("bar", in: spots)
          .accessibilityElement(children: .ignore)
          .accessibilityLabel("\(left) paws to \(nextPlace ?? "the next gift")")
          .accessibilityHint("Opens \(name)'s journey")

            Button {
                Haptics.tap()
                if giftWaits { openGift() } else { openCloset() }
            } label: {
                // The owner's shopping bag (2026-12-11) when the button opens the closet; the gift
                // only while one waits to be opened.
                Image(giftWaits ? "icon-gift" : "icon-shop")
                    .resizable()
                    .scaledToFit()
                    .frame(width: giftWaits ? 21 : 26, height: giftWaits ? 21 : 26)
                    .frame(width: 40, height: 40)
                    .background(Circle().fill(Color.white.opacity(0.92)))
                    .overlay(alignment: .topTrailing) {
                        if giftWaits || newOutfit != nil {
                            Circle().fill(Theme.badge).frame(width: 8, height: 8).offset(x: 1, y: -1)
                        }
                    }
                    .padding(2)                     // 44 pt touch target
                    .contentShape(Rectangle())
                    .padding(-2)
            }
            .buttonStyle(PressScale())
            .accessibilityLabel(giftWaits ? "Open your gift" : "Shop: \(name)'s closet\(newOutfit.map { ". New outfit: \($0)" } ?? "")")
        }
        .padding(.horizontal, 24)            // the same edges as the cards under it
    }
}

/// The mood check-in: Mei's face for today, or a quiet one until you pick.
struct MoodButton: View {
    var mood: Mood?
    var coat: GojCoat
    var landed: Int                 // the picked face came down into its place
    var hidden: Bool                // it is up in the day's first check-in
    var spots: FrameBox
    var action: () -> Void

    var body: some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            Group {
                if let mood {
                    MoodFace(mood: mood, size: 34).offset(y: -1)
                } else {            // like the jar beside it: her head on a white circle, no dot that calls
                    Image("Coat" + (coat.suffix.isEmpty ? "White" : coat.suffix))
                        .resizable().scaledToFit()
                        .frame(width: 27, height: 27)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(Color.white).shadow(color: Theme.periShadow, radius: 8, x: 0, y: 4))
                }
            }
                .keyframeAnimator(initialValue: 1.0, trigger: landed) { face, size in
                    face.scaleEffect(size)
                } keyframes: { _ in
                    SpringKeyframe(1.32, duration: 0.12, spring: .snappy)
                    SpringKeyframe(1.0, duration: 0.45, spring: .bouncy)
                }
                .frame(width: 44, height: 44)
                .remembers("mood", in: spots)
                .opacity(hidden ? 0 : 1)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressScale())
        .accessibilityLabel(mood.map { "Today's mood: \($0.label). Change it" } ?? "Check in with your mood")
    }
}

/// Mei's jar (brain dump, 2026-12-15): the shelf's own star jar, with how many notes wait.
struct JarButton: View {
    var notes: Int
    var name: String
    var action: () -> Void

    var body: some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            Image("icon-jar").resizable().scaledToFit()
                .frame(width: 24, height: 24)
                .frame(width: 36, height: 36)
                .background(Circle().fill(Color.white).shadow(color: Theme.periShadow, radius: 8, x: 0, y: 4))
                .overlay(alignment: .topTrailing) {
                    if notes > 0 {
                        Text("\(min(notes, 99))")
                            .font(Theme.font(10, .black, scales: false))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 4)
                            .frame(minWidth: 16, minHeight: 16)
                            .background(Capsule().fill(Theme.action))
                            .offset(x: 5, y: -4)
                    }
                }
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(PressScale())
        .accessibilityLabel(notes == 0 ? "\(name)'s jar. Drop a thought in"
                            : "\(name)'s jar, \(notes) notes")
    }
}

/// One tap leaves one tiny goal for today; a tap again brings the list back.
struct LowEnergyButton: View {
    var on: Bool
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            // In words (2026-12-26): the battery alone looked like the phone's.
            ViewThatFits(in: .horizontal) {
                lowWords("Just one today", on: on)
                lowWords("Just one", on: on)
                lowWords(nil, on: on)
            }
        }
        .buttonStyle(PressScale())
        .accessibilityLabel(on ? "Low energy day is on. Show all of today" : "Low energy day. Show just one tiny goal")
    }

    private func lowWords(_ words: String?, on: Bool) -> some View {
        HStack(spacing: 5) {
            Image("icon-battery").resizable().scaledToFit().frame(width: 24, height: 24)
            if let words {
                Text(words).font(Theme.font(14, .heavy)).foregroundStyle(Theme.ink).lineLimit(1).fixedSize()
            }
        }
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .padding(.leading, words == nil ? 6 : 8)
        .padding(.trailing, words == nil ? 6 : 12)
        .frame(height: 36)
        .background(Capsule().fill(Color.white).shadow(color: Theme.periShadow, radius: 8, x: 0, y: 4))
        .overlay { if on { Capsule().strokeBorder(Theme.action, lineWidth: 3) } }
        .frame(minWidth: 44, minHeight: 44)
        .contentShape(Rectangle())
    }
}
