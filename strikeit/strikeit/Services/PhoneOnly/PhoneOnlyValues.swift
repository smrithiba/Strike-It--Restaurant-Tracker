import Foundation

/// Values kept on this phone only, never synced (design.md "What is stored"). They live in
/// UserDefaults, not in the store, because everything in the store syncs through iCloud.
struct PhoneOnlyValues {
    private enum Key {
        static let createdStartingBowls = "createdStartingBowls"
        static let iCloudNoticeDismissed = "iCloudNoticeDismissed"
        static let iCloudAvailableAtLastCheck = "iCloudAvailableAtLastCheck"
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    /// True once this device has created the starting bowls. It never goes back to false, so
    /// deleting all bowls doesn't bring them back.
    var createdStartingBowls: Bool {
        get { defaults.bool(forKey: Key.createdStartingBowls) }
        nonmutating set { defaults.set(newValue, forKey: Key.createdStartingBowls) }
    }

    /// True if the iCloud notice was dismissed since iCloud was last turned off.
    var iCloudNoticeDismissed: Bool {
        get { defaults.bool(forKey: Key.iCloudNoticeDismissed) }
        nonmutating set { defaults.set(newValue, forKey: Key.iCloudNoticeDismissed) }
    }

    /// Whether iCloud was available at the last check; nil if it has never been checked.
    var iCloudAvailableAtLastCheck: Bool? {
        get { defaults.object(forKey: Key.iCloudAvailableAtLastCheck) as? Bool }
        nonmutating set { defaults.set(newValue, forKey: Key.iCloudAvailableAtLastCheck) }
    }
}
