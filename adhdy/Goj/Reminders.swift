import Foundation
import UserNotifications

/// Kind reminders (2026-12-09): a time on a habit, and Mei's one message a day (`MeiHello`), which only
/// comes when nothing has been ticked that day. Local notifications only, in Goj's voice, never guilt.
///
/// A repeating notification can't know a habit is already done, so each one is scheduled on its own
/// for the next few days and the list is rebuilt whenever something changes (a tick, an edit, the
/// app coming to the front). A ticked habit loses today's reminder; any tick cancels today's message.
enum GojReminders {
    private static let habitPrefix = "goj.habit."
    static let snoozePrefix = "goj.snooze."
    /// From before 2026-12-16: the repeating daily reminder and the evening nudge, cleared on sight.
    private static let oldPrefixes = ["goj.nudge.", "goj.daily"]
    private static var lastSignature = ""

    private static let habitLines = [
        "%@. The tiny version counts.",
        "%@? Mei's around. No rush.",
        "Time for: %@. You got this.",
    ]

    /// Asks for permission (the first time, the system asks the person). Calls back on the main thread.
    static func askPermission(_ done: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
            DispatchQueue.main.async { done(granted) }
        }
    }

    /// Rebuilds the next days' reminders from the habits, if anything they depend on has changed.
    static func sync(habits: [Habit], facts: MeiHello.Facts, breakUntil: Date? = nil, force: Bool = false,
                     isDue: (Habit, Date) -> Bool) {
        let cal = Calendar.current
        let now = Date()
        let today = cal.startOfDay(for: now)
        let timed = habits.filter { $0.remindAt != nil }
        // The days each one comes on, worked out here because "3 times a week" depends on the ticks.
        let week = (0..<7).compactMap { cal.date(byAdding: .day, value: $0, to: today) }
        let due = Dictionary(uniqueKeysWithValues: timed.map { h in (h.id, week.map { isDue(h, $0) }) })
        MeiHello.moveOldNudge()
        let hello = MeiHello.isOn && !habits.isEmpty
        let helloAt = MeiHello.minutes

        let signature = ([String(today.timeIntervalSinceReferenceDate), hello ? "\(helloAt) \(facts)" : "off",
                          "\(breakUntil?.timeIntervalSinceReferenceDate ?? 0) \(QuietHours.isOn) \(GojCoat.current.rawValue)"]
            + timed.map { "\($0.id)|\($0.remindAt ?? 0)|\($0.title)|\($0.repeatRule.rawValue)|\(due[$0.id] ?? [])|\($0.isDoneToday)|\($0.doneOn == nil)" })
            .joined(separator: ";")
        guard force || signature != lastSignature else { return }
        lastSignature = signature

        // iOS keeps at most 64 waiting notifications: stay well under it (Mei's own are five at most).
        let days = timed.isEmpty ? 0 : max(1, min(7, 56 / timed.count))

        var requests: [UNNotificationRequest] = []
        func request(id: String, on day: Date, minutes: Int, body: String, habit: UUID? = nil) -> UNNotificationRequest? {
            guard let fire = cal.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: day),
                  fire > now else { return nil }
            // On a break nothing comes (the break ends at the start of its last day's morrow).
            if let breakUntil, fire < breakUntil { return nil }
            let content = UNMutableNotificationContent()
            content.title = "Mei"
            content.body = body
            content.sound = .default
            if let habit {
                content.categoryIdentifier = MeiNotifications.habitCategory
                content.userInfo = [MeiNotifications.habitKey: habit.uuidString]
                content.threadIdentifier = "goj.habits"
            } else {
                content.categoryIdentifier = MeiNotifications.helloCategory
                content.threadIdentifier = "goj.hello"
            }
            // Quiet at night: it still arrives, but without a sound or lighting the screen.
            if QuietHours.isOn, QuietHours.holds(minutes: minutes) {
                content.sound = nil
                content.interruptionLevel = .passive
            }
            let parts = cal.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
            return UNNotificationRequest(identifier: id, content: content,
                                         trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false))
        }

        if hello {
            let plan = MeiHello.plan(now: now, minutes: helloAt, facts: facts, recent: MeiHello.recent)
            MeiHello.remember(plan, now: now)
            requests += plan.compactMap {
                request(id: "\(MeiHello.idPrefix)\(MeiHello.stamp($0.day))", on: $0.day, minutes: helloAt, body: $0.body)
            }
        }
        for offset in 0..<days {
            guard let day = cal.date(byAdding: .day, value: offset, to: today) else { continue }
            let stamp = Int(day.timeIntervalSinceReferenceDate)
            let dayNumber = cal.ordinality(of: .day, in: .era, for: day) ?? offset

            for (i, habit) in timed.enumerated() {
                guard let minutes = habit.remindAt else { continue }
                guard due[habit.id]?[offset] == true else { continue }
                if offset == 0, habit.isDoneToday { continue }
                let line = habitLines[(dayNumber + i) % habitLines.count]
                if let r = request(id: "\(habitPrefix)\(habit.id.uuidString).\(stamp)", on: day, minutes: minutes,
                                   body: String(format: line, habit.title), habit: habit.id) {
                    requests.append(r)
                }
            }
        }

        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            center.getPendingNotificationRequests { pending in
                let old = pending.map(\.identifier).filter { id in
                    id.hasPrefix(habitPrefix) || id.hasPrefix(MeiHello.idPrefix) || oldPrefixes.contains { id.hasPrefix($0) }
                }
                // A snooze whose habit is ticked, gone or on a break is taken back too.
                let open = Set(habits.filter { !$0.isDoneToday }.map(\.id.uuidString))
                let snoozes = pending.map(\.identifier).filter { id in
                    guard id.hasPrefix(snoozePrefix) else { return false }
                    let habit = id.dropFirst(snoozePrefix.count).split(separator: ".").first.map(String.init) ?? ""
                    return breakUntil.map { $0 > now } == true || !open.contains(habit)
                }
                center.removePendingNotificationRequests(withIdentifiers: old + snoozes)
                guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else { return }
                // Past iOS's limit it would drop some by itself: send the soonest (Mei's own come first).
                // Each carries Mei's face; at most 60 small copies, removed by the system with them.
                for r in requests.prefix(60) {
                    if let face = MeiFace.attachment(), let content = r.content.mutableCopy() as? UNMutableNotificationContent {
                        content.attachments = [face]
                        center.add(UNNotificationRequest(identifier: r.identifier, content: content, trigger: r.trigger))
                    } else {
                        center.add(r)
                    }
                }
                #if DEBUG
                if UserDefaults.standard.bool(forKey: "debug.logReminders") {
                    NSLog("GOJREMIND %d waiting: %@", requests.count,
                          requests.prefix(6).map { "\($0.identifier.prefix(12)) \(($0.trigger as? UNCalendarNotificationTrigger)?.dateComponents.description ?? "") \($0.content.body)" }.joined(separator: " | "))
                }
                #endif
            }
        }
    }
}

extension GojReminders {
    /// "In 30 minutes": the same reminder again, never inside the quiet hours.
    static func snooze(_ original: UNNotificationContent, habit: UUID) {
        guard let content = original.mutableCopy() as? UNMutableNotificationContent else { return }
        let fire = QuietHours.after(Date().addingTimeInterval(30 * 60))
        content.sound = .default
        content.interruptionLevel = .active
        content.attachments = MeiFace.attachment().map { [$0] } ?? []
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: max(60, fire.timeIntervalSinceNow), repeats: false)
        let id = "\(snoozePrefix)\(habit.uuidString).\(Int(fire.timeIntervalSinceReferenceDate))"
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }
}

extension HabitStore {
    func syncReminders(force: Bool = false) {
        GojReminders.sync(habits: habits, facts: helloFacts, breakUntil: breakUntil, force: force,
                          isDue: { [self] in isDue($0, on: $1) })
    }
}
