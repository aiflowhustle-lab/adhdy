import SwiftUI
import UserNotifications

// MARK: - Preferences

/// The switches on Me's settings card. Sounds and haptics read these every time they fire.
enum GojPrefs {
    static let soundsKey = "goj.sounds"
    static let hapticsKey = "goj.haptics"
    static let reminderOnKey = "goj.reminder.on"
    static let reminderMinutesKey = "goj.reminder.minutes"

    /// Both are on until the person turns them off.
    static var soundsOn: Bool { UserDefaults.standard.object(forKey: soundsKey) as? Bool ?? true }
    static var hapticsOn: Bool { UserDefaults.standard.object(forKey: hapticsKey) as? Bool ?? true }

    /// Everything the app keeps outside `HabitStore`, cleared by "Start over".
    static let allKeys = [
        soundsKey, hapticsKey, reminderOnKey, reminderMinutesKey,
        "goj.profileName", "goj.me.cardTab", "goj.calendarSeen", "goj.chores.mode", "adhdy.starterTasks",
    ]
}

// MARK: - Daily reminder

/// One gentle local notification a day, only if the person turns it on.
enum DailyReminder {
    private static let id = "goj.daily"

    static let lines = [
        "No rush. One tiny thing today?",
        "Goj saved you a spot. One small thing.",
        "Tiny step time. You got this.",
    ]

    /// Asks for permission if needed, then schedules. Calls back with false when notifications are not allowed.
    static func turnOn(minutes: Int, done: @escaping (Bool) -> Void) {
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
            if granted { schedule(minutes: minutes) }
            DispatchQueue.main.async { done(granted) }
        }
    }

    static func schedule(minutes: Int) {
        let center = UNUserNotificationCenter.current()
        center.removePendingNotificationRequests(withIdentifiers: [id])
        let content = UNMutableNotificationContent()
        content.title = "Goj"
        content.body = lines.randomElement() ?? lines[0]
        content.sound = .default
        var when = DateComponents()
        when.hour = minutes / 60
        when.minute = minutes % 60
        let trigger = UNCalendarNotificationTrigger(dateMatching: when, repeats: true)
        center.add(UNNotificationRequest(identifier: id, content: content, trigger: trigger))
    }

    static func turnOff() {
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [id])
    }
}

// MARK: - Settings card

/// Me's settings: every row does something. Reminder, sounds, haptics, and starting over.
struct MeSettingsCard: View {
    @EnvironmentObject private var store: HabitStore
    @AppStorage(GojPrefs.soundsKey) private var sounds = true
    @AppStorage(GojPrefs.hapticsKey) private var haptics = true
    @AppStorage(GojPrefs.reminderOnKey) private var reminderOn = false
    @AppStorage(GojPrefs.reminderMinutesKey) private var reminderMinutes = 9 * 60
    @AppStorage("adhdy.didOnboard") private var didOnboard = true
    @State private var blocked = false
    @State private var confirmErase = false

    private var reminderTime: Binding<Date> {
        Binding(
            get: {
                Calendar.current.date(bySettingHour: reminderMinutes / 60, minute: reminderMinutes % 60, second: 0, of: Date()) ?? Date()
            },
            set: { date in
                let parts = Calendar.current.dateComponents([.hour, .minute], from: date)
                reminderMinutes = (parts.hour ?? 9) * 60 + (parts.minute ?? 0)
                if reminderOn { DailyReminder.schedule(minutes: reminderMinutes) }
            }
        )
    }

    var body: some View {
        VStack(spacing: 0) {
            row(icon: "glossy-bell", title: "Daily reminder", note: "One gentle nudge. Never guilt.") {
                Toggle("Daily reminder", isOn: Binding(get: { reminderOn }, set: setReminder))
                    .labelsHidden()
                    .tint(Theme.action)
            }
            if reminderOn {
                HStack {
                    Text("Remind me at")
                        .font(Theme.font(15, .bold))
                        .foregroundStyle(Theme.muted)
                    Spacer(minLength: 8)
                    DatePicker("Reminder time", selection: reminderTime, displayedComponents: .hourAndMinute)
                        .labelsHidden()
                        .tint(Theme.action)
                }
                .padding(.leading, 42)
                .padding(.bottom, 12)
                .transition(.opacity)
            }
            if blocked {
                Button {
                    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                } label: {
                    Text("Notifications are off for Goj. Open Settings")
                        .font(Theme.font(14, .heavy))
                        .foregroundStyle(Theme.action)
                        .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                }
                .padding(.leading, 42)
            }
            line
            row(icon: "glossy-sound", title: "Sounds", note: nil) {
                Toggle("Sounds", isOn: $sounds).labelsHidden().tint(Theme.action)
            }
            line
            row(icon: "glossy-spark", title: "Haptics", note: nil) {
                Toggle("Haptics", isOn: $haptics).labelsHidden().tint(Theme.action)
            }
            line
            row(icon: "glossy-shield", title: "Your data stays here", note: "Goj keeps everything on this phone. No account, nothing sent anywhere.") {
                EmptyView()
            }
            line
            Button {
                Haptics.tap()
                confirmErase = true
            } label: {
                Text("Start over")
                    .font(Theme.font(15, .heavy))
                    .foregroundStyle(Color(hex: 0xC2362B))
                    .frame(maxWidth: .infinity, minHeight: 48)
            }
            .buttonStyle(PressScale())
            .accessibilityHint("Erases your habits, paws and streak")
            .confirmationDialog("Start over?", isPresented: $confirmErase, titleVisibility: .visible) {
                Button("Erase everything", role: .destructive) { startOver() }
                Button("Keep my progress", role: .cancel) {}
            } message: {
                Text("This erases your habits, paws, streak, outfits and moods from this phone. It can't be undone.")
            }
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 8)
        .meCard()
        .animation(.easeInOut(duration: 0.2), value: reminderOn)
        .animation(.easeInOut(duration: 0.2), value: blocked)
    }

    private var line: some View {
        Rectangle().fill(Theme.periWash).frame(height: 1).padding(.leading, 42)
    }

    private func row<Trailing: View>(icon: String, title: String, note: String?,
                                     @ViewBuilder trailing: () -> Trailing) -> some View {
        HStack(spacing: 12) {
            GlossyIcon(name: icon, size: 30)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(Theme.font(16, .heavy))
                    .foregroundStyle(Theme.ink)
                if let note {
                    Text(note)
                        .font(Theme.font(13, .bold))
                        .foregroundStyle(Theme.muted)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 8)
            trailing()
        }
        .frame(minHeight: 56)
        .padding(.vertical, 4)
        .accessibilityElement(children: .combine)
    }

    private func setReminder(_ on: Bool) {
        blocked = false
        guard on else {
            reminderOn = false
            DailyReminder.turnOff()
            return
        }
        DailyReminder.turnOn(minutes: reminderMinutes) { granted in
            reminderOn = granted
            blocked = !granted
        }
    }

    private func startOver() {
        DailyReminder.turnOff()
        let defaults = UserDefaults.standard
        GojPrefs.allKeys.forEach { defaults.removeObject(forKey: $0) }
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix("adhdy.answer.") {
            defaults.removeObject(forKey: key)
        }
        store.eraseEverything()
        didOnboard = false          // back to the welcome, like a fresh install
    }
}
