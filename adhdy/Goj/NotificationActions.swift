import UIKit
import UserNotifications

/// Top tier notifications (owner: "yes", 2026-12-18, after a look at Finch's help center; our own take):
/// - a habit reminder carries **Done** (ticks it without opening the app) and **In 30 minutes**;
/// - every message from Mei shows Mei's face in the person's coat (`MeiFace`);
/// - **quiet at night** (`QuietHours`): between 10 pm and 8 am a reminder still arrives, but
///   without a sound or lighting the screen, and a snooze never lands there;
/// - **take a break** (`HabitStore.takeBreak`) silences everything and holds the streak.
final class MeiNotifications: NSObject, UNUserNotificationCenterDelegate {
    static let shared = MeiNotifications()

    static let habitCategory = "goj.habit.reminder"
    static let helloCategory = "goj.hello"
    static let doneAction = "goj.done"
    static let laterAction = "goj.later"
    static let habitKey = "habit"

    /// Called once at launch, before the app finishes launching, so a tap on a button is never missed.
    func register() {
        let center = UNUserNotificationCenter.current()
        center.delegate = self
        let done = UNNotificationAction(identifier: Self.doneAction, title: "Done", options: [],
                                        icon: UNNotificationActionIcon(systemImageName: "checkmark.circle"))
        let later = UNNotificationAction(identifier: Self.laterAction, title: "In 30 minutes", options: [],
                                         icon: UNNotificationActionIcon(systemImageName: "clock"))
        center.setNotificationCategories([
            UNNotificationCategory(identifier: Self.habitCategory, actions: [done, later], intentIdentifiers: [], options: []),
            UNNotificationCategory(identifier: Self.helloCategory, actions: [], intentIdentifiers: [], options: []),
        ])
    }

    // A reminder that comes while the app is open still shows; Mei's own hello does not (you're here).
    func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        let habit = notification.request.content.categoryIdentifier == Self.habitCategory
        completionHandler(habit ? [.banner, .list, .sound] : [])
    }

    func userNotificationCenter(_ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse,
                                withCompletionHandler completionHandler: @escaping () -> Void) {
        let content = response.notification.request.content
        let habitID = (content.userInfo[Self.habitKey] as? String).flatMap(UUID.init(uuidString:))
        switch response.actionIdentifier {
        case Self.doneAction:
            if let habitID { Self.tick(habitID) }
        case Self.laterAction:
            if let habitID { GojReminders.snooze(content, habit: habitID) }
        default:
            // Opened from a goal's reminder: that goal comes first, not the mood check-in.
            if habitID != nil { Task { @MainActor in DailyMood.shared.cameToDoSomething() } }
        }
        completionHandler()
    }

    /// The same path as a tick on the widget: written to the app group first, so it is kept even if
    /// the app is not running, then taken in at once when the store is alive.
    private static func tick(_ id: UUID) {
        if let shared = UserDefaults(suiteName: GojWidgetSnapshot.group) {
            var list = shared.array(forKey: GojWidgetSnapshot.ticksKey) as? [[String: Any]] ?? []
            list.append(["id": id.uuidString, "at": Date().timeIntervalSinceReferenceDate])
            shared.set(list, forKey: GojWidgetSnapshot.ticksKey)
        }
        DispatchQueue.main.async {
            guard let store = HabitStore.live else { return }
            store.takeWidgetTicks()
            store.syncReminders(force: true)
        }
    }
}

// MARK: - Quiet at night

enum QuietHours {
    static let key = "goj.quiet.on"
    static let start = 22 * 60, end = 8 * 60

    /// On until the person turns it off.
    static var isOn: Bool { UserDefaults.standard.object(forKey: key) as? Bool ?? true }

    static func holds(minutes: Int) -> Bool { minutes >= start || minutes < end }

    static func holds(_ date: Date) -> Bool {
        let p = Calendar.current.dateComponents([.hour, .minute], from: date)
        return holds(minutes: (p.hour ?? 0) * 60 + (p.minute ?? 0))
    }

    /// The first moment after the quiet ends, for a snooze that would land in it.
    static func after(_ date: Date) -> Date {
        let cal = Calendar.current
        guard isOn, holds(date) else { return date }
        var day = cal.startOfDay(for: date)
        if cal.component(.hour, from: date) >= start / 60 { day = cal.date(byAdding: .day, value: 1, to: day) ?? day }
        return cal.date(bySettingHour: end / 60, minute: end % 60, second: 0, of: day) ?? date
    }
}

// MARK: - Mei's face

enum MeiFace {
    /// A fresh copy of Mei's head in the current coat on a pale periwinkle square, for one
    /// notification (the system moves the file it is given, so each needs its own).
    static func attachment() -> UNNotificationAttachment? {
        guard let source = picture() else { return nil }
        let copy = FileManager.default.temporaryDirectory.appendingPathComponent("mei-\(UUID().uuidString).png")
        guard (try? FileManager.default.copyItem(at: source, to: copy)) != nil else { return nil }
        return try? UNNotificationAttachment(identifier: "mei", url: copy, options: nil)
    }

    private static func picture() -> URL? {
        let coat = GojCoat.current
        let dir = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        let url = dir.appendingPathComponent("mei-face-\(coat.rawValue)-v3.png")
        if FileManager.default.fileExists(atPath: url.path) { return url }
        guard let head = UIImage(named: coat.button) else { return nil }
        let side: CGFloat = 240
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: CGSize(width: side, height: side), format: format).image { _ in
            UIColor(red: 0xE8 / 255, green: 0xED / 255, blue: 0xFE / 255, alpha: 1).setFill()
            UIBezierPath(rect: CGRect(x: 0, y: 0, width: side, height: side)).fill()
            head.draw(in: CGRect(x: side * 0.04, y: side * 0.19, width: side * 0.92, height: side * 0.92))   // the flat cut of the neck below the edge
        }
        guard let data = image.pngData(), (try? data.write(to: url, options: .atomic)) != nil else { return nil }
        return url
    }
}
