import SwiftUI
import UserNotifications

/// Mei's one message a day (owner, 2026-12-16; replaces the daily reminder, which said the same
/// sentence every day even when everything was done, and the evening nudge). It comes at the time
/// the person picked, only on a day with nothing ticked yet, with different words each time.
/// Away from the app it goes quiet: the next two days as usual, one kind line on the third day, one
/// on the seventh, then nothing until the app is opened again. Never guilt, never a habit's name
/// (the Lock Screen is seen by others).
enum MeiHello {
    static let idPrefix = "goj.hello."
    static let recentKey = "goj.hello.recent"           // day stamp -> kind of line, so words don't repeat

    /// The times offered in the welcome, in minutes after midnight.
    enum Time: String, CaseIterable, Identifiable {
        case morning, afternoon, evening
        var id: String { rawValue }
        var minutes: Int { self == .morning ? 9 * 60 : self == .afternoon ? 14 * 60 : 19 * 60 }
        var title: String { self == .morning ? "Morning" : self == .afternoon ? "Afternoon" : "Evening" }
        var icon: String { self == .morning ? "icon-sun" : self == .afternoon ? "icon-cloudsun" : "icon-moon" }
        /// "9:00 AM" or "09:00", as the phone writes it.
        var clock: String {
            let d = Calendar.current.date(bySettingHour: minutes / 60, minute: 0, second: 0, of: Date()) ?? Date()
            return d.formatted(date: .omitted, time: .shortened)
        }
    }

    /// What the lines are made from. All of it stays true while the app is closed.
    struct Facts: Equatable {
        var tickedToday = false
        var giftWaiting = false
        var nextPlace: String?          // nil once all ten places are reached
        var pawsLeft = 0                // to that place
        var findIsClose = false         // one habit reaches the next dot on the road
        var streak = 0
        var weekendsOff = false         // only weekday habits: nothing to ask for on a weekend
    }

    struct Message: Equatable {
        var day: Date
        var kind: String
        var body: String
    }

    private static let plain: [(String, String)] = [
        ("easy", "Pick the easiest one. It still counts."),
        ("rush", "No rush. One small thing today?"),
        ("two", "Two minutes is enough for one small thing."),
        ("ready", "Ready when you are. Let's do one together."),
        ("small", "A small step is still a step."),
        ("back", "One small thing, then back to your day."),
    ]
    private static func timely(_ minutes: Int) -> [(String, String)] {
        if minutes < 11 * 60 { return [("am1", "Good morning. One small thing to start?"), ("am2", "New day. Let's start with something easy.")] }
        if minutes >= 17 * 60 { return [("pm1", "There's still time for one small thing."), ("pm2", "One small thing, then rest.")] }
        return [("mid", "Time for a short break? Try one small thing.")]
    }

    /// The lines that fit that day, as (kind, words). `offset` is days from today.
    private static func special(_ f: Facts, offset: Int) -> [(String, String)] {
        var out: [(String, String)] = []
        if f.giftWaiting { out.append(("gift", "I brought you a gift. Come and open it.")) }
        if let place = f.nextPlace {
            if f.pawsLeft <= 25 {
                out.append(("near", "Only \(f.pawsLeft) \(f.pawsLeft == 1 ? "paw" : "paws") to \(place). We're almost there."))
            } else {
                out.append(("road", "I'm on my way to \(place). One habit takes me closer."))
            }
            if f.findIsClose { out.append(("find", "I see something on the road. One habit and I can reach it.")) }
        }
        // Only where it is sure to be true: tonight if nothing is ticked, tomorrow if today is.
        if f.streak >= 3, offset == 0 || (offset == 1 && f.tickedToday) {
            out.append(("streak", "One small thing makes it \(f.streak + 1) days."))
        }
        return out
    }

    /// The messages to schedule from `now`. Pure, so the tests can ask for any day.
    static func plan(now: Date, minutes: Int, facts: Facts, recent: [Int: String] = [:]) -> [Message] {
        let cal = Calendar.current
        let today = cal.startOfDay(for: now)
        var used = recent.filter { $0.key < stamp(today) && $0.key > stamp(today) - 6 * 86_400 }
        var out: [Message] = []
        for offset in [0, 1, 2, 3, 7] {
            guard let day = cal.date(byAdding: .day, value: offset, to: today),
                  let fire = cal.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: day),
                  fire > now, !(offset == 0 && facts.tickedToday),
                  !(facts.weekendsOff && cal.isDateInWeekend(day)) else { continue }
            let pick: (String, String)
            if offset == 3 {
                pick = ("away3", "No pressure. I'm here when you want me.")
            } else if offset == 7 {
                pick = ("away7", "Whenever you're ready, one small thing is enough.")
            } else {
                let n = cal.ordinality(of: .day, in: .era, for: day) ?? offset
                func turned(_ list: [(String, String)]) -> [(String, String)] {
                    list.isEmpty ? [] : (0..<list.count).map { list[(n / 2 + $0) % list.count] }
                }
                // One day about the journey, one day about the small thing itself.
                let own = turned(special(facts, offset: offset)), other = turned(plain + timely(minutes))
                let lines = n % 2 == 0 ? own + other : other + own
                pick = lines.first { !used.values.contains($0.0) } ?? lines[0]
            }
            used[stamp(day)] = pick.0
            out.append(Message(day: day, kind: pick.0, body: pick.1))
        }
        return out
    }

    static func stamp(_ day: Date) -> Int { Int(day.timeIntervalSinceReferenceDate) }

    static var recent: [Int: String] {
        let raw = UserDefaults.standard.dictionary(forKey: recentKey) as? [String: String] ?? [:]
        return Dictionary(uniqueKeysWithValues: raw.compactMap { k, v in Int(k).map { ($0, v) } })
    }

    /// Remembers which line each day gets: the past week as it was, the coming days as just planned.
    static func remember(_ plan: [Message], now: Date) {
        let today = stamp(Calendar.current.startOfDay(for: now))
        var all = recent.filter { $0.key < today && $0.key > today - 8 * 86_400 }
        // Today's line may have gone out already and then is not in the plan any more: keep it.
        if let sent = recent[today], !plan.contains(where: { stamp($0.day) == today }) { all[today] = sent }
        for m in plan { all[stamp(m.day)] = m.kind }
        UserDefaults.standard.set(Dictionary(uniqueKeysWithValues: all.map { (String($0.key), $0.value) }), forKey: recentKey)
    }

    // MARK: The switch

    static var isOn: Bool { UserDefaults.standard.bool(forKey: GojPrefs.reminderOnKey) }
    static var minutes: Int { UserDefaults.standard.object(forKey: GojPrefs.reminderMinutesKey) as? Int ?? 9 * 60 }

    /// Asks for permission if the system has not asked yet. Calls back with false when it said no.
    static func turnOn(minutes: Int, store: HabitStore, done: @escaping (Bool) -> Void) {
        UserDefaults.standard.set(minutes, forKey: GojPrefs.reminderMinutesKey)
        GojReminders.askPermission { granted in
            UserDefaults.standard.set(granted, forKey: GojPrefs.reminderOnKey)
            store.syncReminders(force: true)
            done(granted)
        }
    }

    static func turnOff(store: HabitStore) {
        UserDefaults.standard.set(false, forKey: GojPrefs.reminderOnKey)
        store.syncReminders(force: true)
    }

    /// Someone who had only the old evening nudge keeps a message in the evening, at the same time.
    static func moveOldNudge(_ d: UserDefaults = .standard) {
        guard let had = d.object(forKey: oldNudgeKey) as? Bool else { return }
        if had, !d.bool(forKey: GojPrefs.reminderOnKey) {
            d.set(true, forKey: GojPrefs.reminderOnKey)
            d.set(20 * 60, forKey: GojPrefs.reminderMinutesKey)
        }
        d.removeObject(forKey: oldNudgeKey)
    }
    static let oldNudgeKey = "goj.nudge.on"
}

extension HabitStore {
    var helloFacts: MeiHello.Facts {
        let onRoad = Trip.costs.indices.contains(tripIndex)
        let step = pawsPerTrip / (Trip.dots + 1)
        return MeiHello.Facts(
            tickedToday: doneTodayCount > 0,
            giftWaiting: giftsReady > 0,
            nextPlace: onRoad ? Souvenir.all[tripIndex].place : nil,
            pawsLeft: pawsPerTrip - paws,
            findIsClose: onRoad && dotsFound < Trip.dots && (dotsFound + 1) * step - paws <= pawsPerHabit,
            streak: streak,
            weekendsOff: weekendsOff.last.map { $0.to == nil } ?? false)
    }
}
