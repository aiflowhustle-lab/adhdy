import SwiftUI

/// Testing builds only (owner, 2026-12-18: "test all animation before we push the app"): a list in
/// Settings, under Haptics, that plays every big moment on demand with the real haptics. Nothing
/// here changes the save: the gift is not opened, no streak is marked as shown.
struct AnimationLabView: View {
    @EnvironmentObject var store: HabitStore
    @Environment(\.dismiss) private var dismiss
    @State private var playing: Item?
    @ObservedObject private var plus = MeiPlus.shared
    @AppStorage(MeiPlus.demoKey) private var plusDemo = false

    enum Item: String, Identifiable, CaseIterable {
        case moodOfDay, firstTick, goodThing, garden, journey, journeySea, dayDone, firstHabit, freshStart, streak3, streak7, streak30, streak100, streak365
        case trip, tripLast, hug, week
        case sliceCatch, questDone, questDoneGold, questsAllDone
        case keepsake, plusGift, paywall
        var id: String { rawValue }

        var title: String {
            switch self {
            case .moodOfDay: return "Mood of the day"
            case .firstTick: return "First tick (welcome)"
            case .goodThing: return "Good thing"
            case .garden: return "Mei's garden, 60 flowers"
            case .journey: return "The journey, reaching a new place"
            case .journeySea: return "The journey across the sea"
            case .dayDone: return "Day done"
            case .firstHabit: return "First goal"
            case .freshStart: return "Fresh start"
            case .streak3: return "Streak, 3 days"
            case .streak7: return "Streak, 7 days"
            case .streak30: return "Streak, 30 days"
            case .streak100: return "Streak, 100 days"
            case .streak365: return "Streak, one year"
            case .trip: return "Trip done, gift"
            case .tripLast: return "Trip done, after the last place"
            case .hug: return "Hug"
            case .week: return "Your week"
            case .sliceCatch: return "The wheel stops"
            case .questDone: return "Quest done"
            case .questDoneGold: return "Quest done, all paws gold"
            case .questsAllDone: return "Third quest of the day"
            case .keepsake: return "Monthly keepsake"
            case .plusGift: return "Mei's gift, 2 days of Plus"
            case .paywall: return "Mei Plus paywall"
            }
        }
        var note: String {
            switch self {
            case .moodOfDay: return "The first open of the day"
            case .firstTick: return "After \"That's my Mei\""
            case .goodThing: return "Write one, then \"Keep it\""
            case .journey: return "Then the gift, and a run to a place"
            case .journeySea: return "Tap a place and Mei runs there"
            case .garden: return "Swipe, tap, and \"Show me a good one\""
            case .dayDone: return "The day's three ticked"
            case .firstHabit: return "The very first tick"
            case .freshStart: return "First tick after a lost streak"
            case .streak3, .streak7, .streak30, .streak100, .streak365: return "Mei pushes the number"
            case .trip, .tripLast: return "Tap the gift to open it"
            case .hug: return "After two days away"
            case .week: return "Sunday evening"
            case .sliceCatch: return "Mei takes the slice"
            case .questDone: return "Tap \"I did it!\""
            case .questDoneGold: return "Tap \"I did it!\", just for fun"
            case .questsAllDone: return "Tap \"I did it!\" for All quests done"
            case .keepsake: return "The tenth day with a tick in a month"
            case .plusGift: return "From the third day, once"
            case .paywall: return "Needs the switch above, or the real plans"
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
                    // Mei Plus as it will be once the App Store has it: Plus tags, the paywall, a purchase
                    // that charges nothing. Off puts everything back.
                    MeRow(icon: "glossy-star", title: "Try Mei Plus",
                          note: "Sample prices. Nothing is charged.") {
                        Toggle("Try Mei Plus", isOn: Binding(get: { plusDemo }, set: { plus.setDemo($0) }))
                            .labelsHidden()
                            .tint(Theme.action)
                    }
                    .accessibilityElement(children: .combine)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 10)
                    .meSoftCard(radius: 36)
                    .padding(.horizontal, 18)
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
        #if DEBUG
        // `-debug.open lab -debug.lab moodOfDay` plays one row by itself.
        .task {
            guard let name = UserDefaults.standard.string(forKey: "debug.lab") else { return }
            try? await Task.sleep(for: .seconds(1.5))
            playing = Item.allCases.first { "\($0)" == name }
        }
        #endif
    }

    @ViewBuilder private func play(_ item: Item) -> some View {
        let close = { playing = nil }
        switch item {
        case .goodThing: GoodThingView(demo: true)
        case .garden: GardenDemo(count: 60)
        case .journey: JourneyView(demo: .init(trips: 5, cards: 4, paws: 0, found: 0))
        case .journeySea: JourneyView(demo: .init(trips: 16, cards: 16, paws: 130, found: 2))
        case .moodOfDay:
            DailyMoodView(show: DailyMoodShow(start: .splash, demo: true), worn: store.worn,
                          nextIcon: store.currentBatch.first?.icon, save: { _ in }, onDone: { _ in close() })
                .presentationBackground(.clear)
        case .firstTick:
            MeiChosenView(onDone: close)
        case .dayDone:
            DayDoneView(habits: Array(store.currentBatch.prefix(3)), onDone: close)
                .presentationBackground(.clear)
        case .firstHabit: moment(.firstHabit)
        case .freshStart: moment(.freshStart)
        case .streak3: moment(.streak(3))
        case .streak7: moment(.streak(7))
        case .streak30: moment(.streak(30))
        case .streak100: moment(.streak(100))
        case .streak365: moment(.streak(365))
        case .trip:
            moment(.trip(trips: 2, stars: 40, souvenir: Souvenir.all[1]))
        case .tripLast:
            moment(.trip(trips: 21, stars: 160, souvenir: nil))
        case .hug: moment(.hug)
        case .week: WeekRecapView(recap: store.weekSoFar, soFar: true)
        case .sliceCatch: SliceCatchDemo(onClose: close)
        case .questDone: ChoreActionView(quest: WaitingQuest(chore: 8, prize: 5), demo: 1, onClose: close)
        case .questDoneGold: ChoreActionView(quest: WaitingQuest(chore: 8, prize: 5), demo: 3, onClose: close)
        case .questsAllDone: ChoreActionView(quest: WaitingQuest(chore: 8, prize: 5), demo: 2, onClose: close)
        case .keepsake: KeepsakeMomentView(month: Calendar(identifier: .gregorian).component(.month, from: Date()), open: {}, toShelf: close, done: close)
        case .plusGift: PlusTasteView(open: { PlusTaste.end(from: Date()) }, toCloset: close, done: close)
        case .paywall: PaywallView()
        }
    }

    private func moment(_ m: GojMoment) -> some View {
        GojMomentView(moment: m, openGift: {}, done: { playing = nil })
    }
}
