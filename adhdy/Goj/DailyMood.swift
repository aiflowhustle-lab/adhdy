import Combine
import SwiftUI

/// The day's first "How do you feel today?" (owner, 2026-12-23: full detail, like the celebrations, but it
/// must never get in the way of the streak or anything else). `DailyMoodMoment.swift` draws it; this file
/// only decides. One rule, asked once each time Home opens:
///
/// - The mood comes first on the day's first open: a streak is earned by a tick, which comes later.
/// - If that opening already has a big screen of its own (a streak from the widget, the week, a hug after
///   a week away, a keepsake, Mei's gift, a running timer), that one plays alone. After it, and a calm
///   pause, the mood is only a small card on Home. Two full screens never follow each other.
/// - It is the small card too when the person came in to do something (a habit reminder, the widget), was
///   already doing something, or is on a break.
/// - Once a day, whatever happens: "Not now" and a closed app count. The face beside "Today" stays.
/// - Never on the first day (the welcome has asked enough), and not between midnight and 5 am: someone
///   still up late is asked in the morning.
@MainActor
final class DailyMood: ObservableObject {
    static let shared = DailyMood()
    static let dayKey = "goj.dailyMood.day"

    enum Door: Equatable {
        case full           // the moment, over everything
        case card           // the small card on Home, once Home is quiet
        case later          // not now, and not used up: ask again at the next opening
        case none           // nothing more today
    }

    /// Everything the rule looks at.
    struct Facts {
        var now = Date()
        var shownOn: String?            // day key of the last day it was shown
        var checkedIn = false
        var firstDay = false
        var bigOneDue = false           // this opening has its own full screen
        var cameToDo = false            // from a habit reminder or the widget
        var busy = false                // something is open or playing, or Home came long after the opening
        var onBreak = false
        var active = true
    }

    nonisolated static func door(_ f: Facts, calendar cal: Calendar = .current) -> Door {
        guard f.shownOn != HabitStore.dayKey(f.now), !f.checkedIn, !f.firstDay else { return .none }
        guard f.active, cal.component(.hour, from: f.now) >= 5 else { return .later }
        return f.bigOneDue || f.cameToDo || f.busy || f.onBreak ? .card : .full
    }

    // MARK: Once a day

    private let defaults: UserDefaults
    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        NotificationCenter.default.addObserver(forName: UIApplication.willEnterForegroundNotification, object: nil, queue: .main) { [weak self] _ in
            MainActor.assumeIsolated { self?.openedAt = Date() }
        }
    }

    var shownOn: String? { defaults.string(forKey: Self.dayKey) }
    func markShown(on now: Date = Date()) { defaults.set(HabitStore.dayKey(now), forKey: Self.dayKey) }

    /// The day the small card is on Home for. Kept while the app lives, so it survives a change of tab.
    @Published private(set) var cardDay: String?
    func showCard(on now: Date = Date()) {
        markShown(on: now)
        cardDay = HabitStore.dayKey(now)
    }
    func dropCard() { cardDay = nil }
    func hasCard(on now: Date = Date()) -> Bool { cardDay == HabitStore.dayKey(now) }

    // MARK: How the person came in

    /// When the app was last opened or came back to the front.
    private(set) var openedAt = Date()
    private var cameToDoAt: Date?
    /// A tap on a habit reminder or on the widget. It arrives just before or just after the opening.
    func cameToDoSomething(at now: Date = Date()) { cameToDoAt = now }
    func cameToDo(asOf now: Date = Date()) -> Bool { cameToDoAt.map { now.timeIntervalSince($0) < 20 } ?? false }
    /// Home shown long after the opening (from another tab): that is not "just opened the app".
    func isFresh(asOf now: Date = Date()) -> Bool { now.timeIntervalSince(openedAt) < 5 }
}

/// How the moment starts, and where on Home it ends. Frames are on the screen.
struct DailyMoodShow: Identifiable {
    enum Start { case splash, home }
    let id = UUID()
    var start: Start
    var button: CGRect?         // the face beside "Today"
    var mei: CGRect?            // Mei on Home
    /// Test animations: nothing is saved.
    var demo = false
}

// MARK: - The small card

/// "How do you feel today?" as one quiet row on Home, when the opening had a big screen of its own.
struct MoodInviteCard: View {
    var open: () -> Void
    var close: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.stageCovered) private var covered

    var body: some View {
        HStack(spacing: 0) {
            Button {
                Haptics.tap()
                open()
            } label: {
                HStack(spacing: 14) {
                    TimelineView(Beat(fps: 30, paused: reduceMotion || covered)) { tl in
                        let t = tl.date.timeIntervalSinceReferenceDate
                        ZStack {
                            ForEach(Array([Mood.sad, .okay, .sparky].enumerated()), id: \.offset) { i, m in
                                // One after another they pop up a little, then rest.
                                let u = (t / 3.6 - Double(i) * 0.09).truncatingRemainder(dividingBy: 1) / 0.16
                                let hop = u > 0 && u < 1 && !reduceMotion ? sin(u * .pi) : 0
                                MoodFace(mood: m, size: 40)
                                    .offset(x: CGFloat(i - 1) * 24, y: -5 * hop)
                                    .zIndex(Double(i))
                            }
                        }
                        .frame(width: 90, height: 48)
                    }
                    Text("How do you feel today?")
                        .font(Theme.font(17, .heavy))
                        .foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer(minLength: 0)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(PressScale())
            .accessibilityHint("Opens the mood check-in")
            Button {
                Haptics.tap()
                close()
            } label: {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .heavy))
                    .foregroundStyle(Theme.muted)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel("Not now")
        }
        .padding(.leading, 12)
        .padding(.trailing, 4)
        .padding(.vertical, 9)
        .background(RoundedRectangle(cornerRadius: 26, style: .continuous).fill(.white)
            .shadow(color: Theme.periShadow, radius: 12, x: 0, y: 6))
    }
}
