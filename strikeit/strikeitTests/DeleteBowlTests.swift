import Foundation
import StrikeItRules
import Testing
@testable import strikeit

/// The user's delete of a bowl (task 1.9).
@MainActor
struct DeleteBowlTests {
    private let day = Date(timeIntervalSince1970: 1_800_000_000)

    private func bowl(_ name: String, key: String? = nil, order: Int = 0) -> BowlRecord {
        BowlRecord(createdAt: day, name: name, startingKey: key, order: order)
    }

    private func restaurant(_ place: String, in bowl: BowlRecord) -> RestaurantRecord {
        RestaurantRecord(
            placeID: place, status: .wantToGo, bowlID: bowl.id, paletteEntry: 1, addedAt: day, lastEditedAt: day)
    }

    /// Another device: it has made its own starting bowls, then receives the first device's
    /// deleted records and runs the cleanup.
    private func newDevice(receiving records: [DeletedBowlRecord]) throws -> SwiftDataStore {
        let store = try SwiftDataStore.inMemory()
        try store.save(StartingBowl.records(createdAt: day.addingTimeInterval(100), missingFrom: []))
        #expect(try store.bowls().contains { $0.startingKey == "drinks" })
        for record in records {
            try store.add(record)
        }
        SyncCleanupRunner(store: store).run()
        return store
    }

    /// bowls, "Confirm delete" (the deletion part).
    @Test func confirmDelete_bowlAndAllItsRestaurantsAreRemoved() throws {
        let store = try SwiftDataStore.inMemory()
        let dinner = bowl("dinner", key: "dinner")
        let dessert = bowl("dessert", key: "dessert", order: 1)
        try store.save([dinner, dessert])
        let linked = restaurant("linked", in: dinner)
        let unlinked = restaurant("unlinked", in: dinner)
        let other = restaurant("other", in: dessert)
        for saved in [linked, unlinked, other] {
            try store.save(saved)
        }
        try store.unlinkBowl(fromRestaurant: unlinked.id)
        #expect(try store.linkedBowlID(ofRestaurant: unlinked.id) == nil)

        let time = day.addingTimeInterval(500)
        try store.deleteBowl(id: dinner.id, time: time)

        #expect(try store.bowls() == [dessert])
        #expect(try store.restaurants() == [other])
        #expect(try store.linkedBowlID(ofRestaurant: other.id) == dessert.id)
        #expect(try store.deletedBowls()
            == [DeletedBowlRecord(bowlID: dinner.id, startingKey: "dinner", reason: .deleted, time: time)])
    }

    @Test func deletingAUserCreatedBowl_recordHasNoStartingKey() throws {
        let store = try SwiftDataStore.inMemory()
        let brunch = bowl("brunch")
        try store.save(brunch)

        try store.deleteBowl(id: brunch.id, time: day)

        #expect(try store.deletedBowls()
            == [DeletedBowlRecord(bowlID: brunch.id, startingKey: nil, reason: .deleted, time: day)])
    }

    @Test func deletingABowlThatIsNotThere_changesNothing() throws {
        let store = try SwiftDataStore.inMemory()
        let brunch = bowl("brunch")
        let waiting = restaurant("waiting", in: brunch)
        try store.save(waiting)

        try store.deleteBowl(id: brunch.id, time: day)

        #expect(try store.restaurants() == [waiting])
        #expect(try store.deletedBowls().isEmpty)
    }

    /// storage-sync, "Bowl deleted on another device", from the deleting device's side: a late
    /// restaurant arrives on the phone, and the phone's record reaches the iPad that added it.
    @Test func bowlDeletedOnAnotherDevice_lateRestaurantIsDeletedOnBothDevices() throws {
        let phone = try SwiftDataStore.inMemory()
        let iPad = try SwiftDataStore.inMemory()
        let brunch = bowl("brunch")
        try phone.save(brunch)
        try iPad.save(brunch)
        let late = restaurant("late", in: brunch)
        try iPad.save(late)

        try phone.deleteBowl(id: brunch.id, time: day)
        for record in try phone.deletedBowls() {
            try iPad.add(record)
        }
        SyncCleanupRunner(store: iPad).run()
        try phone.save(late)
        SyncCleanupRunner(store: phone).run()

        for device in [phone, iPad] {
            #expect(try device.bowls().isEmpty)
            #expect(try device.restaurants().isEmpty)
        }
    }

    /// storage-sync, "New device after a delete".
    @Test func newDeviceAfterADelete_drinksIsRemovedOnceTheRecordArrives() throws {
        let old = try SwiftDataStore.inMemory()
        let drinks = bowl("drinks", key: "drinks")
        try old.save(drinks)
        try old.deleteBowl(id: drinks.id, time: day)

        let store = try newDevice(receiving: try old.deletedBowls())

        #expect(try store.bowls().count == StartingBowl.allCases.count - 1)
        #expect(try !store.bowls().contains { $0.startingKey == "drinks" })
    }

    /// storage-sync, "Renamed, then deleted".
    @Test func renamedThenDeleted_newDevicesFreshDrinksBowlIsRemoved() throws {
        let old = try SwiftDataStore.inMemory()
        var drinks = bowl("drinks", key: "drinks")
        try old.save(drinks)
        drinks.name = "bars"
        drinks.lastRenamedAt = day
        try old.save(drinks)
        try old.deleteBowl(id: drinks.id, time: day)

        let store = try newDevice(receiving: try old.deletedBowls())

        #expect(try !store.bowls().contains { $0.startingKey == "drinks" })
    }

    @Test func restaurantArrivingAfterTheDelete_isDeletedByTheNextCleanup() throws {
        let store = try SwiftDataStore.inMemory()
        let brunch = bowl("brunch")
        let dinner = bowl("dinner", key: "dinner", order: 1)
        try store.save([brunch, dinner])
        let kept = restaurant("kept", in: dinner)
        try store.save(kept)
        try store.deleteBowl(id: brunch.id, time: day)

        try store.save(restaurant("late", in: brunch))
        SyncCleanupRunner(store: store).run()

        #expect(try store.restaurants() == [kept])
    }

    @Test func aFailedSave_leavesTheBowlItsRestaurantsAndTheDeletedListUnchanged() throws {
        let brunch = bowl("brunch")
        let first = restaurant("first", in: brunch)
        let second = restaurant("second", in: brunch)
        // Fail partway through the changes, then at the save itself, after all of them.
        let failures: [(SwiftDataStore) -> Void] = [
            { $0.failingRecordID = first.id },
            { $0.failingRecordID = second.id },
            { $0.failingRecordID = brunch.id },
            { $0.failsSaving = true },
        ]
        for fail in failures {
            let store = try SwiftDataStore.inMemory()
            try store.save(brunch)
            try store.save(first)
            try store.save(second)

            fail(store)
            #expect(throws: SwiftDataStore.InjectedFailure.self) {
                try store.deleteBowl(id: brunch.id, time: day)
            }
            store.failingRecordID = nil
            store.failsSaving = false
            // A later save must not carry any of the failed changes with it.
            try store.save([])

            #expect(try store.bowls() == [brunch])
            #expect(Set(try store.restaurants()) == [first, second])
            #expect(try store.deletedBowls().isEmpty)
            #expect(try store.linkedRestaurantIDs(ofBowl: brunch.id) == [first.id, second.id])
        }
    }
}
