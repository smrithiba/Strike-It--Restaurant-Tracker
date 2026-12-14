import Foundation
import StrikeItRules

/// Creates the starting bowls on this device's first launch (design.md "Main flows", Launch).
/// It doesn't wait for iCloud; copies made on other devices are merged by the sync cleanup.
enum StartingBowlSetup {
    static func run(store: any Store, phone: PhoneOnlyValues, now: Date = .now) throws {
        guard !phone.createdStartingBowls else { return }
        // Only missing keys, in case the app stopped after saving the bowls and before recording it.
        try store.save(StartingBowl.records(createdAt: now, missingFrom: try store.bowls()))
        phone.createdStartingBowls = true
    }
}
