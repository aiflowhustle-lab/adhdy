import Foundation
import UserNotifications

/// Kind reminders (2026-12-09): a time on a habit, and one evening nudge that only comes when nothing
/// has been ticked that day. Local notifications only, in Goj's voice, never guilt.
///
/// A repeating notification can't know a habit is already done, so each one is scheduled on its own
/// for the next few days and the list is rebuilt whenever something changes (a tick, an edit, the
/// app coming to the front). A ticked habit loses today's reminder; any tick cancels tonight's nudge.
/// The plain daily reminder (`DailyReminder`) still repeats for people who don't open the app.
enum GojReminders {
    static let nudgeOnKey = "goj.nudge.on"
    static let nudgeMinutes = 20 * 60        // 8 pm
    private static let habitPrefix = "goj.habit."
    private static let nudgePrefix = "goj.nudge."
    private static var lastSignature = ""

    static var nudgeOn: Bool { UserDefaults.standard.bool(forKey: nudgeOnKey) }

    private static let habitLines = [
        "%@. The tiny version counts.",
        "%@? Mei's around. No rush.",
        "Time for: %@. You got this.",
    ]
    private static let nudgeLines = [
        "Still time for one tiny thing. No rush.",
        "One small thing before bed? Mei's around.",
        "Tiny counts. Pick the easiest one.",
    ]

    /// Asks for permission (the first time, the system asks the person). Calls back on the main thread.
    static func askPermission(_ done: @escaping (Bool) -> Void) {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { granted, _ in
            DispatchQueue.main.async { done(granted) }
        }
    }

    /// Rebuilds the next days' reminders from the habits, if anything they depend on has changed.
    static func sync(habits: [Habit], tickedToday: Bool, force: Bool = false) {
        let cal = Calendar.current
        let now = Date()
        let today = cal.startOfDay(for: now)
        let timed = habits.filter { $0.remindAt != nil }
        let nudge = nudgeOn && !habits.isEmpty

        let signature = ([String(today.timeIntervalSinceReferenceDate), nudge ? "n1" : "n0", tickedToday ? "t1" : "t0"]
            + timed.map { "\($0.id)|\($0.remindAt ?? 0)|\($0.title)|\($0.repeatRule.rawValue)|\($0.isDoneToday)|\($0.doneOn == nil)" })
            .joined(separator: ";")
        guard force || signature != lastSignature else { return }
        lastSignature = signature

        // iOS keeps at most 64 waiting notifications: stay well under it.
        let perDay = timed.count + (nudge ? 1 : 0)
        let days = perDay == 0 ? 0 : max(1, min(7, 56 / perDay))

        var requests: [UNNotificationRequest] = []
        for offset in 0..<days {
            guard let day = cal.date(byAdding: .day, value: offset, to: today) else { continue }
            let stamp = Int(day.timeIntervalSinceReferenceDate)
            let dayNumber = cal.ordinality(of: .day, in: .era, for: day) ?? offset

            func request(id: String, minutes: Int, body: String) -> UNNotificationRequest? {
                guard let fire = cal.date(bySettingHour: minutes / 60, minute: minutes % 60, second: 0, of: day),
                      fire > now else { return nil }
                let content = UNMutableNotificationContent()
                content.title = "Mei"
                content.body = body
                content.sound = .default
                let parts = cal.dateComponents([.year, .month, .day, .hour, .minute], from: fire)
                return UNNotificationRequest(identifier: id, content: content,
                                             trigger: UNCalendarNotificationTrigger(dateMatching: parts, repeats: false))
            }

            for (i, habit) in timed.enumerated() {
                guard let minutes = habit.remindAt else { continue }
                switch habit.repeatRule {
                case .daily: break
                case .weekdays: if cal.isDateInWeekend(day) { continue }
                case .once: if habit.doneOn != nil { continue }
                }
                if offset == 0, habit.isDoneToday { continue }
                let line = habitLines[(dayNumber + i) % habitLines.count]
                if let r = request(id: "\(habitPrefix)\(habit.id.uuidString).\(stamp)", minutes: minutes,
                                   body: String(format: line, habit.title)) {
                    requests.append(r)
                }
            }
            if nudge, !(offset == 0 && tickedToday),
               let r = request(id: "\(nudgePrefix)\(stamp)", minutes: nudgeMinutes,
                               body: nudgeLines[dayNumber % nudgeLines.count]) {
                requests.append(r)
            }
        }

        let center = UNUserNotificationCenter.current()
        center.getNotificationSettings { settings in
            center.getPendingNotificationRequests { pending in
                let old = pending.map(\.identifier).filter { $0.hasPrefix(habitPrefix) || $0.hasPrefix(nudgePrefix) }
                center.removePendingNotificationRequests(withIdentifiers: old)
                guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else { return }
                requests.forEach { center.add($0) }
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

extension HabitStore {
    func syncReminders(force: Bool = false) {
        GojReminders.sync(habits: habits, tickedToday: doneTodayCount > 0, force: force)
    }
}
