import Foundation
import StrikeItRules
import Testing
@testable import strikeit

@MainActor
struct StartingBowlSetupTests {
    private let keys = ["cafe", "dinner", "fast-casual", "bakery", "dessert", "drinks"]

    /// Phone-only values of their own for one test, removed afterwards.
    private func withPhoneValues(_ body: (PhoneOnlyValues, UserDefaults) throws -> Void) throws {
        let suite = "test-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        try body(PhoneOnlyValues(defaults: defaults), defaults)
    }

    /// bowls, "First launch": the six starting bowls, each empty. The home page comes later.
    @Test func firstLaunch_sixEmptyStartingBowls() throws {
        try withPhoneValues { phone, _ in
            let store = try SwiftDataStore.inMemory()

            try StartingBowlSetup.run(store: store, phone: phone)

            #expect(try store.bowls().map(\.startingKey) == keys)
            #expect(try store.restaurants().isEmpty)
            #expect(phone.createdStartingBowls)
        }
    }

    /// The same, through what the app runs when it opens.
    @Test func firstLaunch_appStartsWithTheStartingBowls() throws {
        #expect(try strikeitApp.launch().bowls().map(\.startingKey) == keys)
    }

    @Test func laterLaunch_addsNoMoreBowls() throws {
        try withPhoneValues { phone, _ in
            let store = try SwiftDataStore.inMemory()
            try StartingBowlSetup.run(store: store, phone: phone)
            let first = try store.bowls()

            try StartingBowlSetup.run(store: store, phone: phone)

            #expect(try store.bowls() == first)
        }
    }

    /// design.md "What is stored": deleting all bowls never brings them back on this device.
    @Test func allBowlsDeleted_neverCreatedAgainOnThisDevice() throws {
        try withPhoneValues { phone, defaults in
            let store = try SwiftDataStore.inMemory()
            try StartingBowlSetup.run(store: store, phone: phone)
            for bowl in try store.bowls() {
                try store.deleteBowl(id: bowl.id)
            }

            try StartingBowlSetup.run(store: store, phone: PhoneOnlyValues(defaults: defaults))

            #expect(try store.bowls().isEmpty)
        }
    }

    /// The app stopped after saving the bowls and before recording that it had.
    @Test func bowlsSavedButNotRecorded_noSecondCopies() throws {
        try withPhoneValues { phone, _ in
            let store = try SwiftDataStore.inMemory()
            try StartingBowlSetup.run(store: store, phone: phone)
            phone.createdStartingBowls = false

            try StartingBowlSetup.run(store: store, phone: phone)

            #expect(try store.bowls().map(\.startingKey) == keys)
        }
    }

    /// storage-sync, "Not signed in to iCloud": a store that doesn't sync keeps what's saved on the
    /// phone. Signing out itself is checked by hand (task 1.12).
    @Test func notSignedInToICloud_restaurantIsSavedOnThePhone() throws {
        try withPhoneValues { phone, _ in
            let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            defer { try? FileManager.default.removeItem(at: folder) }
            let url = folder.appending(path: "local.store")
            let day = Date(timeIntervalSince1970: 1_800_000_000)

            let saved = try autoreleasepool {
                let store = try SwiftDataStore.localFile(url: url)
                try StartingBowlSetup.run(store: store, phone: phone)
                let saved = RestaurantRecord(
                    placeID: "test-place", status: .wantToGo, bowlID: try #require(store.bowls().first).id,
                    paletteEntry: 0, addedAt: day, lastEditedAt: day)
                try store.save(saved)
                return saved
            }

            let readBack = try autoreleasepool { try SwiftDataStore.localFile(url: url).restaurants() }
            #expect(readBack == [saved])
        }
    }

    @Test func phoneOnlyValuesAreKept() throws {
        try withPhoneValues { phone, defaults in
            #expect(!phone.iCloudNoticeDismissed)
            #expect(phone.iCloudAvailableAtLastCheck == nil)

            phone.iCloudNoticeDismissed = true
            phone.iCloudAvailableAtLastCheck = false

            let reopened = PhoneOnlyValues(defaults: defaults)
            #expect(reopened.iCloudNoticeDismissed)
            #expect(reopened.iCloudAvailableAtLastCheck == false)
        }
    }
}
