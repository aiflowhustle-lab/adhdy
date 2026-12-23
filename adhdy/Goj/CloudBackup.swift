import Foundation

/// Goj's progress copied to the person's own iCloud (2026-12-15), so a new phone or a reinstall
/// brings the streak, paws, trips and outfits back. Apple's key-value store: no account, no
/// server of ours, nothing to set up; it does nothing when iCloud is off. It holds up to 1 MB,
/// and one save is a few KB a month of use, so a copy bigger than `maxBytes` is skipped.
enum CloudBackup {
    private static var store: NSUbiquitousKeyValueStore { .default }
    static let maxBytes = 900_000
    /// Small things that are not in the store's save but make Goj theirs.
    static let prefsKeys = ["goj.profileName", "goj.coat", "goj.pronoun", "goj.meiName", "goj.home.place", Keepsake.shownKey]
    private static var observer: NSObjectProtocol?

    /// Starts listening; `arrived` runs when iCloud's copy changes on another phone or first
    /// comes down after an install.
    static func start(arrived: @escaping () -> Void) {
        guard observer == nil else { return }
        observer = NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: store, queue: .main) { note in
            let reason = note.userInfo?[NSUbiquitousKeyValueStoreChangeReasonKey] as? Int
            if reason == NSUbiquitousKeyValueStoreServerChange || reason == NSUbiquitousKeyValueStoreInitialSyncChange {
                arrived()
            }
        }
        store.synchronize()
    }

    /// The latest save, copied up (called by the store after every save).
    static func push(_ data: Data) {
        guard data.count <= maxBytes else {
            #if DEBUG
            print("GOJCLOUD save is \(data.count) bytes, too big for iCloud's key-value store")
            #endif
            return
        }
        store.set(data, forKey: HabitStore.saveKey)
        for key in prefsKeys {
            if let value = UserDefaults.standard.object(forKey: key) { store.set(value, forKey: key) }
            else { store.removeObject(forKey: key) }
        }
    }

    static var saved: Data? { store.data(forKey: HabitStore.saveKey) }

    static func restorePrefs() {
        for key in prefsKeys {
            if let value = store.object(forKey: key) { UserDefaults.standard.set(value, forKey: key) }
        }
    }
}
