import SwiftUI

/// Quests once today's three turns are used (2026-12-23): no countdown and nothing to tap again and again.
/// Mei rests, the quests that still wait are right there, and new ones come tomorrow.
struct QuestsTomorrow: View {
    @EnvironmentObject private var store: HabitStore
    var open: (WaitingQuest) -> Void
    var home: () -> Void

    var body: some View {
        let waiting = Array(store.waitingShown.reversed())
        GeometryReader { geo in
            ScrollView(showsIndicators: false) {
                VStack(spacing: 0) {
                    BigTitle(lines: ["New quests", "tomorrow"])
                        .shadow(color: Color(hex: 0x2F45A8).opacity(0.3), radius: 6, x: 0, y: 2)
                        .padding(.top, 12)
                        .accessibilityAddTraits(.isHeader)
                    if waiting.isEmpty { Spacer(minLength: 0) }
                    ZStack(alignment: .bottom) {
                        Ellipse().fill(.white.opacity(0.3)).frame(width: 176, height: 28).offset(y: 5)
                        GojPet(cheering: false, resting: true, wearing: store.worn)
                            .frame(width: size(waiting.count), height: size(waiting.count) * 17 / 16)
                    }
                    .padding(.top, 22)
                    Text(waiting.isEmpty ? "That's all for today." : waiting.count == 1 ? "This one can still be done." : "These can still be done.")
                        .font(Theme.font(19, .heavy))
                        .foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.center)
                        .padding(.top, 20)
                    if waiting.isEmpty { Spacer(minLength: 0) } else { list(waiting) }
                    Button {
                        Haptics.tap()
                        home()
                    } label: {
                        Text("Back to Home")
                            .font(Theme.font(20, .black, scales: false))
                            .foregroundStyle(.white)
                            .frame(maxWidth: 342)
                            .frame(height: 60)
                            .background(Capsule().fill(WheelColors.button))
                            .shadow(color: Theme.action.opacity(0.28), radius: 12, x: 0, y: 6)
                    }
                    .buttonStyle(PressScale())
                    .padding(.top, 24)
                    .padding(.bottom, 28)
                    if waiting.count > 0 { Spacer(minLength: 0) }
                }
                .padding(.horizontal, 24)
                .frame(maxWidth: .infinity)
                .frame(minHeight: geo.size.height, alignment: .top)
            }
        }
    }

    private func size(_ count: Int) -> CGFloat { count == 0 ? 200 : Phone.small ? 116 : 150 }

    private func list(_ waiting: [WaitingQuest]) -> some View {
        VStack(spacing: 10) {
            ForEach(waiting) { row($0) }
            if waiting.count > 1 {
                Button("Clear the list") { store.letQuestsGo() }
                    .font(Theme.font(15, .heavy))
                    .foregroundStyle(Theme.muted)
                    .frame(minHeight: 44)
            }
        }
        .padding(.top, 14)
        .animation(.spring(response: 0.35, dampingFraction: 0.8), value: waiting)
    }

    private func row(_ quest: WaitingQuest) -> some View {
        let chore = quest.mine.map { Chore(mine: $0, number: 0) } ?? Chore.at(quest.chore)
        let prize = quest.mine?.kind == .habit || store.questPays() ? "+\(quest.prize) paws" : "Just for fun"
        return Button {
            Haptics.tap()
            open(quest)
        } label: {
            HStack(spacing: 12) {
                SVGShape(d: chore.icon, viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
                    .stroke(chore.ink, style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
                    .frame(width: 22, height: 22)
                    .frame(width: 42, height: 42)
                    .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(chore.fill))
                VStack(alignment: .leading, spacing: 2) {
                    Text(chore.sentence)
                        .font(Theme.font(17, .heavy))
                        .foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(prize)
                        .font(Theme.font(14, .bold))
                        .foregroundStyle(Theme.muted)
                }
                Spacer(minLength: 4)
                Image(systemName: "chevron.right")
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundStyle(Theme.quietIcon)
            }
            .padding(14)
            .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(.white)
                .shadow(color: Color(hex: 0x2F8FE0).opacity(0.10), radius: 12, y: 5))
            .contentShape(Rectangle())
        }
        .buttonStyle(PressScale())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(chore.sentence). \(prize)")
        .accessibilityAddTraits(.isButton)
    }
}

/// The white line icon in a see-through circle at the top of the Quests screens.
struct QuestRoundIcon: View {
    let path: String        // SVG path, 24x24
    var body: some View {
        SVGShape(d: path, viewBox: CGRect(x: 0, y: 0, width: 24, height: 24))
            .stroke(.white, style: StrokeStyle(lineWidth: 2.8, lineCap: .round, lineJoin: .round))
            .frame(width: 18, height: 18)
            .frame(width: 36, height: 36)
            .background(
                Circle().fill(.white.opacity(0.18))
                    .overlay(Circle().stroke(.white.opacity(0.28), lineWidth: 1))
            )
            .frame(width: 44, height: 44)
            .contentShape(Rectangle())
    }
}
