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
        "goj.profileName", GojCoat.key, MeiPronoun.key, "adhdy.starterOutfit", "goj.me.cardTab", "goj.calendarSeen", "goj.chores.mode", "adhdy.starterTasks",
        "goj.lastOpenDay", "goj.moment.firstHabit", GojReminders.nudgeOnKey, HabitStore.recapSeenKey,
    ]
}

// MARK: - Daily reminder

/// One gentle local notification a day, only if the person turns it on.
enum DailyReminder {
    private static let id = "goj.daily"

    static let lines = [
        "No rush. One tiny thing today?",
        "Mei saved you a spot. One small thing.",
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
        content.title = "Mei"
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

/// Me's settings as two grouped lists ("Settings" and "Other") with their grey titles; every row
/// does something. Reminder, sounds, haptics, the data note, and starting over.
struct MeSettingsCard: View {
    /// Testing builds only: opens the welcome again (a row under Other).
    var previewOnboarding: (() -> Void)? = nil
    /// The first list's grey title ("General" on the Settings screen, whose own title is "Settings").
    var title = "Settings"
    @EnvironmentObject private var store: HabitStore
    @AppStorage(GojPrefs.soundsKey) private var sounds = true
    @AppStorage(HomePlace.key) private var place = HomePlace.room.rawValue
    @AppStorage(GojPrefs.hapticsKey) private var haptics = true
    @AppStorage(GojPrefs.reminderOnKey) private var reminderOn = false
    @AppStorage(GojPrefs.reminderMinutesKey) private var reminderMinutes = 9 * 60
    @AppStorage("adhdy.didOnboard") private var didOnboard = true
    @AppStorage(GojReminders.nudgeOnKey) private var nudgeOn = false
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
        VStack(alignment: .leading, spacing: 0) {
            MeSectionTitle(text: title)
            VStack(spacing: 0) {
                MeRow(icon: "glossy-bell", title: "Daily reminder", note: "One gentle nudge. Never guilt.") {
                    Toggle("Daily reminder", isOn: Binding(get: { reminderOn }, set: setReminder))
                        .labelsHidden()
                        .tint(Theme.action)
                }
                .padding(.vertical, 6)          // two rows with a note each: keep them apart
                .accessibilityElement(children: .combine)
                if reminderOn {
                    HStack {
                        Text("Remind me at")
                            .font(Theme.font(16, .bold))
                            .foregroundStyle(Theme.muted)
                        Spacer(minLength: 8)
                        DatePicker("Reminder time", selection: reminderTime, displayedComponents: .hourAndMinute)
                            .labelsHidden()
                            .tint(Theme.action)
                    }
                    .padding(.leading, 46)
                    .padding(.bottom, 8)
                    .transition(.opacity)
                }
                if blocked {
                    Button {
                        if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                    } label: {
                        Text("Notifications are off for Mei. Open Settings")
                            .font(Theme.font(14, .heavy))
                            .foregroundStyle(Theme.action)
                            .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    }
                    .padding(.leading, 46)
                }
                MeRow(icon: "glossy-moon", title: "Evening nudge", note: "At 8 pm, only if nothing is ticked yet.") {
                    Toggle("Evening nudge", isOn: Binding(get: { nudgeOn }, set: setNudge))
                        .labelsHidden()
                        .tint(Theme.action)
                }
                .padding(.vertical, 6)
                .accessibilityElement(children: .combine)
                MeRow(icon: "glossy-globe", title: "Mei's place") {
                    Picker("Mei's place", selection: $place) {
                        ForEach(HomePlace.allCases) { Text($0.title).tag($0.rawValue) }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(width: 150)
                }
                .accessibilityElement(children: .combine)
                VStack(alignment: .leading, spacing: 6) {
                    Text("Mei's colour")
                        .font(Theme.font(18, .heavy))
                        .foregroundStyle(Theme.ink)
                    CoatPicker(size: 42) { store.publishWidget() }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 6)
                VStack(alignment: .leading, spacing: 10) {
                    Text("Mei goes by")
                        .font(Theme.font(18, .heavy))
                        .foregroundStyle(Theme.ink)
                    PronounPicker()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 6)
                MeRow(icon: "glossy-sound", title: "Sounds") {
                    Toggle("Sounds", isOn: $sounds).labelsHidden().tint(Theme.action)
                }
                .accessibilityElement(children: .combine)
                MeRow(icon: "glossy-spark", title: "Haptics") {
                    Toggle("Haptics", isOn: $haptics).labelsHidden().tint(Theme.action)
                }
                .accessibilityElement(children: .combine)
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 10)
            .meSoftCard(radius: 36)
            .padding(.horizontal, 18)

            MeSectionTitle(text: "Other")
            VStack(spacing: 0) {
                MeRow(icon: "glossy-shield", title: "Your data stays here",
                      note: "On this phone, with a copy in your own iCloud. No account, nothing sent to us.") { EmptyView() }
                    .padding(.vertical, 6)
                    .accessibilityElement(children: .combine)
                // App Store wording for an app that names ADHD (2026-12-15).
                MeRow(icon: "glossy-heart", title: "Self-care, not medicine",
                      note: "Mei is a self-care app, not a medical treatment. For ADHD care, talk to a doctor.") { EmptyView() }
                    .padding(.vertical, 6)
                    .accessibilityElement(children: .combine)
                // The owner's public Notion pages (2026-12-15); also in the App Store listing.
                ForEach(MeiLinks.all, id: \.title) { link in
                    Link(destination: link.url) {
                        MeRow(icon: link.icon, title: link.title) { MeArrow() }
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Opens in Safari")
                }
                Button {
                    Haptics.tap()
                    confirmErase = true
                } label: {
                    MeRow(icon: "glossy-wind", title: "Start over") { MeArrow() }
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint("Erases your habits, paws and streak")
                .confirmationDialog("Start over?", isPresented: $confirmErase, titleVisibility: .visible) {
                    Button("Erase everything", role: .destructive) { startOver() }
                    Button("Keep my progress", role: .cancel) {}
                } message: {
                    Text("This erases your habits, paws, streak, outfits and moods from this phone. It can't be undone.")
                }
                if let previewOnboarding {
                    Button {
                        Haptics.tap()
                        previewOnboarding()
                    } label: {
                        MeRow(icon: "glossy-spark", title: "Preview onboarding",
                              note: "Testing builds only") { MeArrow() }
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 24)
            .padding(.vertical, 10)
            .meSoftCard(radius: 36)
            .padding(.horizontal, 18)
        }
        .animation(.easeInOut(duration: 0.2), value: reminderOn)
        .animation(.easeInOut(duration: 0.2), value: blocked)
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

    private func setNudge(_ on: Bool) {
        blocked = false
        guard on else {
            nudgeOn = false
            store.syncReminders(force: true)
            return
        }
        GojReminders.askPermission { granted in
            nudgeOn = granted
            blocked = !granted
            store.syncReminders(force: true)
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


/// The public pages for Mei (owner's Notion pages, 2026-12-15). The privacy and support links are
/// also the ones in App Store Connect; change them in both places.
enum MeiLinks {
    struct Page { let title: String; let icon: String; let url: URL }
    static let privacy = URL(string: "https://app.notion.com/p/Mei-Privacy-Policy-4322796a24538078bd8edaf81abcb649")!
    static let terms = URL(string: "https://app.notion.com/p/Mei-Terms-of-Service-4322796a245380f29540fd3732683bb2")!
    static let support = URL(string: "https://app.notion.com/p/Mei-Help-Support-4322796a245380a3b4c3c911df79c484")!
    static let all: [Page] = [
        Page(title: "Help and support", icon: "glossy-help", url: support),
        Page(title: "Privacy policy", icon: "glossy-shield", url: privacy),
        Page(title: "Terms of use", icon: "glossy-note", url: terms),
    ]
}
