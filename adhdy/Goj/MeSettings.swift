import StoreKit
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
        soundsKey, hapticsKey, reminderOnKey, reminderMinutesKey, QuietHours.key,
        "goj.profileName", WelcomeDraft.key, GojCoat.key, MeiPronoun.key, MeiName.key, "adhdy.starterOutfit", "goj.me.cardTab", "goj.calendarSeen", "goj.chores.mode", "adhdy.starterTasks", StarterFix.ownKey,
        "goj.lastOpenDay", "goj.moment.firstHabit", HabitStore.freshStartKey, HomePlace.key, "goj.focus.sound", MeiHello.oldNudgeKey, MeiHello.recentKey, HabitStore.recapSeenKey,
    ]
}

// MARK: - Settings card

/// Me's settings as two grouped lists ("Settings" and "Other") with their grey titles; every row
/// does something. Reminder, sounds, haptics, the data note, and starting over.
struct MeSettingsCard: View {
    /// Testing builds only: opens the welcome again (a row under Other).
    var previewOnboarding: (() -> Void)? = nil
    @State private var showLab = false
    @State private var showPlus = false
    @State private var managePlus = false
    @State private var wantsIsland = false      // asked for the island, sent to the paywall
    @ObservedObject private var plus = MeiPlus.shared
    /// The first list's grey title ("General" on the Settings screen, whose own title is "Settings").
    var title = "Settings"
    @EnvironmentObject private var store: HabitStore
    @AppStorage(GojPrefs.soundsKey) private var sounds = true
    @AppStorage(HomePlace.key) private var place = HomePlace.room.rawValue
    @AppStorage(GojPrefs.hapticsKey) private var haptics = true
    @AppStorage(GojPrefs.reminderOnKey) private var reminderOn = false
    @AppStorage(GojPrefs.reminderMinutesKey) private var reminderMinutes = 9 * 60
    @AppStorage(QuietHours.key) private var quiet = true
    @AppStorage("adhdy.didOnboard") private var didOnboard = true
    @Environment(\.scenePhase) private var phase
    @Environment(\.dynamicTypeSize) private var typeSize
    /// At the accessibility text sizes every control goes under its words, or they break inside a word.
    private var under: Bool { typeSize.isAccessibilitySize }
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
                if reminderOn { store.syncReminders(force: true) }
            }
        )
    }

    /// Take a break (2026-12-18): no messages, and the days are rest days, so the streak waits.
    @ViewBuilder private var breakRow: some View {
        if let back = store.breakUntil {
            MeRow(icon: "glossy-timer", title: "On a break", note: "Back \(Self.backDay(back)). Your streak is safe.", trailing: {
                Button {
                    Haptics.tap()
                    withAnimation(.easeInOut(duration: 0.25)) { store.endBreak() }
                } label: {
                    Text("I'm back")
                        .font(Theme.font(15, .heavy))
                        .foregroundStyle(Theme.action)
                        .padding(.horizontal, 14)
                        .frame(minHeight: 44)
                        .background(Capsule().fill(Theme.periWash))
                }
            }, wide: under)
            .padding(.vertical, 6)
        } else {
            MeRow(icon: "glossy-timer", title: "Take a break", note: "No messages. Your streak waits.", trailing: {
                Menu {
                    ForEach([1, 3, 7], id: \.self) { n in
                        Button(n == 1 ? "Today" : "\(n) days") {
                            Haptics.tap()
                            withAnimation(.easeInOut(duration: 0.25)) { store.takeBreak(days: n) }
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text("Pick")
                            .font(Theme.font(15, .heavy))
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.system(size: 11, weight: .heavy))
                    }
                    .foregroundStyle(Theme.action)
                    .padding(.horizontal, 14)
                    .frame(minHeight: 44)
                    .background(Capsule().fill(Theme.periWash))
                }
                .accessibilityLabel("Take a break")
            }, wide: under)
            .padding(.vertical, 6)
        }
    }

    static func backDay(_ date: Date) -> String {
        let cal = Calendar.current
        if cal.isDateInTomorrow(date) { return "tomorrow" }
        let f = DateFormatter()
        f.setLocalizedDateFormatFromTemplate("EEEE")
        return "on " + f.string(from: date)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            // Always here, also without a connection: the page says so then and can ask again (2026-12-26).
            plusRow
                .padding(.horizontal, 24)
                .padding(.vertical, 12)
                .meSoftCard(radius: 36)
                .padding(.horizontal, 18)
                .padding(.top, 18)
            MeSectionTitle(text: title)
            VStack(spacing: 0) {
                MeRow(icon: "glossy-bell", title: "Message from Mei", note: "Once a day, only if nothing is ticked yet.", trailing: {
                    Toggle("Message from Mei", isOn: Binding(get: { reminderOn }, set: setReminder))
                        .labelsHidden()
                        .tint(Theme.action)
                }, wide: under)
                .padding(.vertical, 6)          // two rows with a note each: keep them apart
                .accessibilityElement(children: .combine)
                if reminderOn {
                    let line = under ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8)) : AnyLayout(HStackLayout())
                    line {
                        Text("Mei says hi at")
                            .font(Theme.font(16, .bold))
                            .foregroundStyle(Theme.muted)
                        if !under { Spacer(minLength: 8) }
                        DatePicker("Time of the message", selection: reminderTime, displayedComponents: .hourAndMinute)
                            .labelsHidden()
                            .tint(Theme.action)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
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
                MeRow(icon: "glossy-moon", title: "Quiet at night", note: "10 pm to 8 am, no sound.", trailing: {
                    Toggle("Quiet at night", isOn: Binding(get: { quiet }, set: { quiet = $0; store.syncReminders(force: true) }))
                        .labelsHidden()
                        .tint(Theme.action)
                }, wide: under)
                .padding(.vertical, 6)
                .accessibilityElement(children: .combine)
                breakRow
                MeRow(icon: "glossy-globe", title: "\(MeiName.shown)'s place", trailing: {
                    Picker("\(MeiName.shown)'s place", selection: Binding(get: { place }, set: pickPlace)) {
                        ForEach(HomePlace.allCases) { Text($0.title).tag($0.rawValue) }
                    }
                    .pickerStyle(.segmented)
                    .labelsHidden()
                    .frame(width: 124)
                }, wide: true)
                .accessibilityElement(children: .combine)
                VStack(alignment: .leading, spacing: 6) {
                    Text("\(MeiName.shown)'s colour")
                        .font(Theme.font(18, .heavy))
                        .foregroundStyle(Theme.ink)
                    CoatPicker(size: 42) { store.publishWidget() }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 6)
                MeiNicknameRow()
                VStack(alignment: .leading, spacing: 10) {
                    Text("\(MeiName.shown) goes by")
                        .font(Theme.font(18, .heavy))
                        .foregroundStyle(Theme.ink)
                    PronounPicker()
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 6)
                MeRow(icon: "glossy-sound", title: "Sounds", trailing: {
                    Toggle("Sounds", isOn: $sounds).labelsHidden().tint(Theme.action)
                }, wide: typeSize >= .accessibility3)
                .accessibilityElement(children: .combine)
                MeRow(icon: "glossy-spark", title: "Haptics", trailing: {
                    Toggle("Haptics", isOn: $haptics).labelsHidden().tint(Theme.action)
                }, wide: typeSize >= .accessibility3)
                .accessibilityElement(children: .combine)
                // Testing builds only (owner, 2026-12-18): play every big moment before release.
                if BuildInfo.isTesting {
                    Button {
                        Haptics.tap()
                        showLab = true
                    } label: {
                        MeRow(icon: "glossy-spark", title: "Test animations", note: "Testing builds only") { MeArrow() }
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .fullScreenCover(isPresented: $showLab) { AnimationLabView().environmentObject(store) }
                }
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
                .accessibilityHint("Erases your goals, paws and streak")
                .confirmationDialog("Start over?", isPresented: $confirmErase, titleVisibility: .visible) {
                    Button("Erase everything", role: .destructive) { startOver() }
                    Button("Keep my progress", role: .cancel) {}
                } message: {
                    Text("This erases your goals, paws, streak, outfits and moods, and the copy in your iCloud. It can't be undone.")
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
        .task(id: phase) {
            // On here but switched off in the phone's Settings: say so instead of staying silent.
            guard phase == .active else { return }
            let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
            blocked = reminderOn && status == .denied
        }
    }

    /// Mei Plus: opens the paywall, or Apple's own page to change or cancel once it is theirs.
    private var plusRow: some View {
        Button {
            Haptics.tap()
            if plus.active { managePlus = true } else { showPlus = true }
        } label: {
            MeRow(icon: "glossy-star", title: "Mei Plus", note: plusNote) {
                if plus.active {
                    Text("Manage").font(Theme.font(15, .heavy)).foregroundStyle(Theme.action)
                } else {
                    MeArrow()
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .manageSubscriptionsSheet(isPresented: $managePlus)
        .fullScreenCover(isPresented: $showPlus, onDismiss: {
            if wantsIsland, plus.active { place = HomePlace.island.rawValue }
            wantsIsland = false
        }) { PaywallView().environmentObject(store) }
    }

    private var plusNote: String {
        if MeiPlus.tasting, let end = MeiPlus.tasteEnd { return "A gift, yours until \(PlusTaste.lastDay(end)) night" }
        guard plus.active else { return "More goals, outfits, rooms and stars." }
        guard let until = plus.until else { return "It's yours. Thank you!" }
        if plus.inTrial {
            let day = until.formatted(date: .abbreviated, time: .omitted)
            return plus.renews ? "Free until \(day), then it renews" : "Free until \(day), then it ends"
        }
        return (plus.renews ? "Renews on " : "Yours until ") + until.formatted(date: .abbreviated, time: .omitted)
    }

    /// The island is part of Mei Plus once that is on sale.
    private func pickPlace(_ new: String) {
        guard new == HomePlace.island.rawValue, place != new, MeiPlus.locksIsland else { place = new; return }
        Haptics.tap()
        wantsIsland = true
        showPlus = true
    }

    private func setReminder(_ on: Bool) {
        blocked = false
        guard on else {
            MeiHello.turnOff(store: store)
            return
        }
        MeiHello.turnOn(minutes: reminderMinutes, store: store) { blocked = !$0 }
    }

    private func startOver() {
        let defaults = UserDefaults.standard
        GojPrefs.allKeys.forEach { defaults.removeObject(forKey: $0) }
        for key in defaults.dictionaryRepresentation().keys where key.hasPrefix("adhdy.answer.") {
            defaults.removeObject(forKey: key)
        }
        SharedPictures.erase()
        store.eraseEverything()
        didOnboard = false          // back to the welcome, like a fresh install
    }
}


/// The week, a postcard or the room, made into a picture to share: iOS keeps the file until it needs the room.
enum SharedPictures {
    static func erase(in folder: URL = FileManager.default.temporaryDirectory) {
        let files = (try? FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil)) ?? []
        for file in files where file.pathExtension == "png" { try? FileManager.default.removeItem(at: file) }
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
