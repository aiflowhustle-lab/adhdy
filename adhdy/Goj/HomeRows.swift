import SwiftUI

// The rows and pills of Home's list, piece by piece: what each one shows comes in, what a tap does goes out.

/// A quiet frosted pill, like "N more later".
struct QuietPillButton: View {
    var title: String
    var icon: String
    var turned = false              // the chevron points up while the list is open
    var action: () -> Void

    var body: some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            HStack(spacing: 6) {
                Text(title).font(Theme.font(14, .heavy))
                Image(systemName: icon)
                    .font(.system(size: 11, weight: .heavy))
                    .rotationEffect(.degrees(turned ? 180 : 0))
                    .accessibilityHidden(true)
            }
            .foregroundStyle(Theme.ink)
            .padding(.horizontal, 18)
            .frame(minHeight: 36)
            .background(Capsule().fill(Theme.pill))
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressScale())
    }
}

/// Six seconds after a tick, beside the day's title: over the page it covered a goal.
struct UndoPill: View {
    var goal: String
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                Image(systemName: "arrow.uturn.backward").font(.system(size: 13, weight: .heavy)).accessibilityHidden(true)
                Text("Undo").font(Theme.font(15, .heavy))
            }
            .foregroundStyle(Theme.action)
            .fixedSize()
            .padding(.horizontal, 14)
            .frame(height: 36)
            .background(Capsule().fill(Color.white).shadow(color: Theme.periShadow, radius: 8, x: 0, y: 4))
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(PressScale())
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityLabel("Undo: \(goal)")
    }
}

/// Under "Add a goal": focus together (Sit with Mei, 2026-12-15).
struct SitRow: View {
    var name: String
    var animate: Bool
    var action: () -> Void

    var body: some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "timer")
                    .font(.system(size: 19, weight: .heavy))
                    .foregroundStyle(Theme.action)
                    .frame(width: 44, height: 44)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 1) {
                    Text("Sit with \(name)")
                        .font(Theme.font(17, .heavy))
                        .foregroundStyle(.white)
                    Text("Hard to start? \(name) works beside you.")
                        .font(Theme.font(13, .bold))
                        .foregroundStyle(.white)
                }
                Spacer(minLength: 0)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .frame(minHeight: 58)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Theme.periInset))
            .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(CardPress(animate: animate))
        .accessibilityLabel("Sit with \(name). Focus together")
    }
}

/// The last row of the list: a pressed-in row on the page that opens Quick add.
struct AddGoalRow: View {
    var full: Bool                  // every free place is taken: the row opens Mei Plus
    var animate: Bool
    var action: () -> Void

    var body: some View {
        Button {
            Haptics.tap()
            action()
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "plus")
                    .font(.system(size: 20, weight: .heavy))
                    .foregroundStyle(Theme.action)
                    .frame(width: 44, height: 44)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Color.white))
                    .accessibilityHidden(true)
                Text("Add a goal")
                    .font(Theme.font(17, .heavy))
                    .foregroundStyle(.white)
                Spacer(minLength: 0)
                if full {
                    // Why the tag is there, once every free place is taken.
                    Text("\(MeiPlus.freeGoals) free goals in use").font(Theme.font(13, .bold)).foregroundStyle(.white)
                        .multilineTextAlignment(.trailing)
                    PlusTag(onBlue: true).padding(.trailing, 4)
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .frame(minHeight: 58)
            .background(RoundedRectangle(cornerRadius: 22, style: .continuous).fill(Theme.periInset))
            .contentShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
        }
        .buttonStyle(CardPress(animate: animate))
        .accessibilityLabel(full ? "Add a goal. More than \(MeiPlus.freeGoals) goals come with Mei Plus" : "Add a goal")
    }
}

/// A day with nothing on it.
struct EmptyDay: View {
    var past: Bool
    var noGoals: Bool
    var add: () -> Void

    var body: some View {
        Group {
            if past {
                Text("Nothing was planned. That's fine.")
                    .font(Theme.font(16, .heavy))
                    .onPill()
                    .frame(maxWidth: .infinity, minHeight: 60)
            } else {
                VStack(spacing: 12) {
                    Text(noGoals ? "What's one tiny thing?" : "Nothing to do today. Enjoy it.")
                        .font(Theme.font(16, .heavy))
                        .onPill()
                    Button("Add a goal") { add() }
                        .buttonStyle(PrimaryPill())
                }
                .padding(.vertical, 12)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(Color.white))
        .shadow(color: Theme.periShadow, radius: 12, x: 0, y: 6)
    }
}

/// The pills of paws on their way from a tick to the bar.
struct PawFlyers: View {
    var flyers: [PawFlyer]

    var body: some View {
        ZStack {
            ForEach(flyers) { f in
                HStack(spacing: 3) {
                    Image("glossy-paw").renderingMode(.template).resizable().scaledToFit()
                        .foregroundStyle(Theme.paw)
                        .frame(width: 16, height: 16)
                    Text("+\(f.amount)").font(Theme.font(17, .heavy, scales: false))
                }
                .foregroundStyle(Theme.action)
                .padding(.horizontal, 10)
                .frame(height: 30)
                .background(Capsule().fill(Color.white).shadow(color: Theme.periShadow, radius: 8, x: 0, y: 4))
                .modifier(PawFlight(t: f.landed ? 1 : 0, from: f.from, to: f.to))
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// The "+5" hops out of the tick, then sweeps up and over into the level bar's paw.
private struct PawFlight: ViewModifier, Animatable {
    var t: CGFloat
    var from: CGPoint
    var to: CGPoint
    var animatableData: CGFloat { get { t } set { t = newValue } }

    func body(content: Content) -> some View {
        let hop = min(1, t / 0.3), out = 1 - (1 - hop) * (1 - hop)
        let start = CGPoint(x: from.x - 6, y: from.y - 34)
        let go = max(0, (t - 0.3) / 0.7), u = go * go * (1.6 - 0.6 * go), v = 1 - u      // gathers speed
        let bend = CGPoint(x: start.x + 4, y: to.y - 26)
        let p = t < 0.3 ? CGPoint(x: from.x + (start.x - from.x) * out, y: from.y + (start.y - from.y) * out)
            : CGPoint(x: v * v * start.x + 2 * v * u * bend.x + u * u * to.x,
                      y: v * v * start.y + 2 * v * u * bend.y + u * u * to.y)
        content
            .scaleEffect(t < 0.3 ? 0.3 + 0.85 * out : 1.15 - 0.65 * u)
            .rotationEffect(.degrees(-10 * Double(sin(.pi * u))))
            .opacity(t <= 0 ? 0 : 1)
            .position(p)
    }
}

struct PawFlyer: Identifiable {
    let id = UUID()
    var from: CGPoint
    var to: CGPoint
    var amount: Int
    var landed = false
}
