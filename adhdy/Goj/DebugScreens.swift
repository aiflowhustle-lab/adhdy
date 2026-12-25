#if DEBUG
import SwiftUI

/// Debug builds only: runs a filmed scene when `xcrun simctl spawn <device> notifyutil -p goj.play`
/// is called, so a recording can start first and hold nothing but the motion.
enum FilmCue {
    private static var scene: (() -> Void)?
    static var name: String? { UserDefaults.standard.string(forKey: "debug.play") }

    static func wait(_ run: @escaping () -> Void) {
        guard scene == nil else { return }
        scene = run
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), nil, { _, _, _, _, _ in
            DispatchQueue.main.async { FilmCue.scene?() }
        }, "goj.play" as CFString, nil, .deliverImmediately)
    }
    /// The next cues go here instead.
    static func then(_ run: @escaping () -> Void) {
        wait(run)
        scene = run
    }
}

/// Debug builds only: `-debug.open closet` opens one screen by itself, to check it on a small phone
/// or with large text without tapping there. Names are the cases below.
struct DebugScreen: View {
    static var asked: String? { UserDefaults.standard.string(forKey: "debug.open") }

    let name: String
    @EnvironmentObject private var store: HabitStore
    @StateObject private var nav = GojNav()
    @State private var text = "Sam"

    /// `-debug.end YES` opens it scrolled to its end.
    private var atEnd: Bool { UserDefaults.standard.bool(forKey: "debug.end") }

    var body: some View {
        Group {
            if atEnd { screen.defaultScrollAnchor(.bottom) } else { screen }
        }
            .environmentObject(nav)
            .environmentObject(store)
    }

    @ViewBuilder private var screen: some View {
        switch name {
        case "me": MeView()
        case "quests": ChoresView()
        case "quest": ChoreActionView(quest: WaitingQuest(chore: 8, prize: 5)) {}
        case "slice":
            // `-debug.width 375 -debug.height 667`: as on a small iPhone.
            let w = UserDefaults.standard.double(forKey: "debug.width"), h = UserDefaults.standard.double(forKey: "debug.height")
            SliceCatchDemo {}
                .frame(width: w > 0 ? w : nil, height: h > 0 ? h : nil)
                .clipped()
        case "good": GoodThingView()
        case "garden": GardenDemo()
        case "questdemo":   // -debug.questGold N: paws gold before the tap (2 plays All quests done)
            ChoreActionView(quest: WaitingQuest(chore: 8, prize: 5),
                            demo: UserDefaults.standard.object(forKey: "debug.questGold") == nil ? 1 : UserDefaults.standard.integer(forKey: "debug.questGold")) {}
        case "questmine":
            ChoreActionView(quest: WaitingQuest(chore: -1, prize: 5,
                                                mine: MineTask(kind: .habit, ref: UUID(), text: "Drink a glass of water"))) {}
        case "streak": StreakView()
        case "chosen": MeiChosenView(delay: 2.2)
        case "daydone": DayDoneView(habits: Array(store.currentBatch.prefix(3))) {}
        case "journey": JourneyView()
        case "closet": ClosetView()
        case "room": DecorateView()
        case "settings": SettingsView()
        case "jar": MeiJarView()
        case "sit": SitWithMeiView()
        case "mood": MoodCheckInView(go: { _ in })
        case "goals": AllGoalsView()
        case "add": AddHabitView()
        case "edit": if let h = store.today.first { AddHabitView(editing: h) }
        case "lab": AnimationLabView()
        case "paywall": PaywallView()
        case "plusgift": PlusTasteView(open: { PlusTaste.end(from: Date()) }, toCloset: {}, done: {})
        case "insights": InsightsView()
        case "week": WeekRecapView(recap: store.weekSoFar, soFar: true)
        case "travels": SouvenirShelfView()
        case "hello": FriendHelloView()
        case "keepsakes": SouvenirShelfView(keepsakesFirst: true)
        case "postcard": PostcardView(souvenir: Souvenir.all[0])
        case "name": Color.gray.sheet(isPresented: .constant(true)) { NameSheet(name: $text) }
        default: GojRootView()
        }
    }
}
#endif
