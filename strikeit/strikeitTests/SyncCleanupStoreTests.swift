import Foundation
import StrikeItRules
import Testing
@testable import strikeit

/// Applying the sync cleanup to the store, and saving several records together.
@MainActor
struct SyncCleanupStoreTests {
    private let day = Date(timeIntervalSince1970: 1_800_000_000)

    private func bowl(_ name: String, key: String? = nil, created: TimeInterval = 0, order: Int = 0) -> BowlRecord {
        BowlRecord(createdAt: day.addingTimeInterval(created), name: name, startingKey: key, order: order)
    }

    private func restaurant(_ place: String, in bowl: BowlRecord, added: TimeInterval = 0) -> RestaurantRecord {
        RestaurantRecord(
            placeID: place, status: .wantToGo, bowlID: bowl.id, note: "\(place) \(added)", paletteEntry: 1,
            addedAt: day.addingTimeInterval(added), lastEditedAt: day.addingTimeInterval(added))
    }

    /// A store needing every kind of change: a deleted bowl, a renamed copy to merge and a
    /// duplicated place.
    private struct Fixture {
        var store: SwiftDataStore
        var cafe, copy, brunch: BowlRecord
        var kept, newer, inBrunch: RestaurantRecord
        var cleanup: SyncCleanup.Decisions
    }

    private func fixture() throws -> Fixture {
        let store = try SwiftDataStore.inMemory()
        let cafe = bowl("café", key: "cafe")
        var copy = bowl("coffee", key: "cafe", created: 100)
        copy.lastRenamedAt = day.addingTimeInterval(200)
        let brunch = bowl("brunch", order: 1)
        try store.save([cafe, copy, brunch])
        let kept = restaurant("same", in: cafe)
        let newer = restaurant("same", in: copy, added: 100)
        let inBrunch = restaurant("brunch-place", in: brunch)
        for restaurant in [kept, newer, inBrunch] {
            try store.save(restaurant)
        }
        try store.add(DeletedBowlRecord(bowlID: brunch.id, startingKey: nil, reason: .deleted, time: day))
        let cleanup = SyncCleanup.decide(
            bowls: try store.bowls(), restaurants: try store.restaurants(),
            deletedBowls: try store.deletedBowls(), time: day.addingTimeInterval(1000))
        return Fixture(
            store: store, cafe: cafe, copy: copy, brunch: brunch,
            kept: kept, newer: newer, inBrunch: inBrunch, cleanup: cleanup)
    }

    @Test func applyingTheCleanupChangesTheStore() throws {
        let f = try fixture()

        try f.store.apply(f.cleanup)

        var bowl = f.copy
        bowl.id = f.cafe.id
        bowl.createdAt = f.cafe.createdAt
        var entry = f.newer
        entry.id = f.kept.id
        entry.addedAt = f.kept.addedAt
        entry.bowlID = f.cafe.id
        #expect(try f.store.bowls() == [bowl])
        #expect(try f.store.restaurants() == [entry])
        #expect(try f.store.linkedBowlID(ofRestaurant: f.kept.id) == f.cafe.id)
        #expect(try f.store.linkedRestaurantIDs(ofBowl: f.cafe.id) == [f.kept.id])
        #expect(try f.store.deletedBowls().map(\.bowlID) == [f.brunch.id, f.copy.id])
        #expect(try f.store.deletedBowls().map(\.reason) == [.deleted, .merged])

        let again = SyncCleanup.decide(
            bowls: try f.store.bowls(), restaurants: try f.store.restaurants(),
            deletedBowls: try f.store.deletedBowls(), time: day.addingTimeInterval(2000))
        #expect(again.removedBowls.isEmpty)
        #expect(again.updatedBowls.isEmpty)
        #expect(again.updatedRestaurants.isEmpty)
        #expect(again.deletedRestaurants.isEmpty)
        #expect(again.mergedRecords.isEmpty)
    }

    @Test func aFailedApplyLeavesTheStoreUnchanged() throws {
        // Fail at each kind of change in turn, the last one after all the others are made.
        let failures: [(Fixture) -> UUID] = [
            { $0.cafe.id }, { $0.kept.id }, { $0.inBrunch.id }, { $0.brunch.id },
            { $0.cleanup.mergedRecords[0].bowlID },
        ]
        for failure in failures {
            let f = try fixture()
            let bowls = try f.store.bowls()
            let restaurants = Set(try f.store.restaurants())
            let deleted = try f.store.deletedBowls()

            f.store.failingRecordID = failure(f)
            #expect(throws: SwiftDataStore.InjectedFailure.self) { try f.store.apply(f.cleanup) }
            f.store.failingRecordID = nil
            // A later save must not carry any of the failed changes with it.
            try f.store.save([])

            #expect(try f.store.bowls() == bowls)
            #expect(Set(try f.store.restaurants()) == restaurants)
            #expect(try f.store.deletedBowls() == deleted)
            for restaurant in restaurants {
                #expect(try f.store.linkedBowlID(ofRestaurant: restaurant.id) == restaurant.bowlID)
            }
        }
    }

    @Test func savingSeveralBowlsSavesNoneWhenOneFails() throws {
        let store = try SwiftDataStore.inMemory()
        let dinner = bowl("dinner")
        try store.save(dinner)
        var renamed = dinner
        renamed.name = "supper"
        let first = bowl("brunch", order: 1)
        let failing = bowl("lunch", order: 2)

        store.failingRecordID = failing.id
        #expect(throws: SwiftDataStore.InjectedFailure.self) { try store.save([renamed, first, failing]) }
        store.failingRecordID = nil
        try store.save([])

        #expect(try store.bowls() == [dinner])
    }
}
