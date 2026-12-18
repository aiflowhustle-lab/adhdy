import SwiftUI

/// Testing builds only (owner, 2026-12-18: "test all animation before we push the app"): a list in
/// Settings, under Haptics, that plays every big moment on demand with the real haptics. Nothing
/// here changes the save: the gift is not opened, no streak is marked as shown.
struct AnimationLabView: View {
    @EnvironmentObject var store: HabitStore
    @Environment(\.dismiss) private var dismiss
    @State private var playing: Item?

    enum Item: String, Identifiable, CaseIterable {
        case firstTick, dayDone, firstHabit, streak3, streak7, streak30, streak100, streak365
        case trip, tripLast, hug, week
        var id: String { rawValue }

        var title: String {
            switch self {
            case .firstTick: return "First tick (welcome)"
            case .dayDone: return "Day done"
            case .firstHabit: return "First habit"
            case .streak3: return "Streak, 3 days"
            case .streak7: return "Streak, 7 days"
            case .streak30: return "Streak, 30 days"
            case .streak100: return "Streak, 100 days"
            case .streak365: return "Streak, one year"
            case .trip: return "Trip done, gift"
            case .tripLast: return "Trip done, after the tenth"
            case .hug: return "Hug"
            case .week: return "Your week"
            }
        }
        var note: String {
            switch self {
            case .firstTick: return "After \"That's my Mei\""
            case .dayDone: return "The day's three ticked"
            case .firstHabit: return "The very first tick"
            case .streak3, .streak7, .streak30, .streak100, .streak365: return "Mei pushes the number"
            case .trip, .tripLast: return "Tap the gift to open it"
            case .hug: return "After two days away"
            case .week: return "Sunday evening"
            }
        }
    }

    var body: some View {
        ZStack(alignment: .top) {
            MeSky().ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Test animations")
                        .font(Theme.font(34, .black))
                        .foregroundStyle(Theme.ink)
                        .padding(.top, 64)
                        .padding(.horizontal, 22)
                    Text("Testing builds only. Plays each moment with its haptics. Nothing is saved.")
                        .font(Theme.font(14, .semibold))
                        .foregroundStyle(Theme.muted)
                        .padding(.horizontal, 22)
                    VStack(spacing: 0) {
                        ForEach(Item.allCases) { item in
                            Button {
                                Haptics.tap()
                                playing = item
                            } label: {
                                MeRow(icon: "glossy-spark", title: item.title, note: item.note) {
                                    Image(systemName: "play.fill")
                                        .font(.system(size: 14, weight: .black))
                                        .foregroundStyle(Theme.action)
                                }
                                .padding(.vertical, 4)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 10)
                    .meSoftCard(radius: 36)
                    .padding(.horizontal, 18)
                    .padding(.bottom, 40)
                }
            }
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 17, weight: .heavy))
                        .foregroundStyle(Theme.ink)
                        .frame(width: 44, height: 44)
                        .background(Circle().fill(.white.opacity(0.7)))
                }
                .accessibilityLabel("Close")
                Spacer()
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
        }
        .fullScreenCover(item: $playing) { item in
            play(item)
        }
    }

    @ViewBuilder private func play(_ item: Item) -> some View {
        let close = { playing = nil }
        switch item {
        case .firstTick:
            MeiChosenView(onDone: close)
        case .dayDone:
            DayDoneView(habits: Array(store.currentBatch.prefix(3)), onDone: close)
                .presentationBackground(.clear)
        case .firstHabit: moment(.firstHabit)
        case .streak3: moment(.streak(3))
        case .streak7: moment(.streak(7))
        case .streak30: moment(.streak(30))
        case .streak100: moment(.streak(100))
        case .streak365: moment(.streak(365))
        case .trip:
            moment(.trip(level: 3, stars: 40, levelName: "Curious cat", souvenir: Souvenir.all[1]))
        case .tripLast:
            moment(.trip(level: 12, stars: 160, levelName: "Legend", souvenir: nil))
        case .hug: moment(.hug)
        case .week: WeekRecapView(recap: store.weekSoFar, soFar: true)
        }
    }

    private func moment(_ m: GojMoment) -> some View {
        GojMomentView(moment: m, openGift: {}, done: { playing = nil })
    }
}
