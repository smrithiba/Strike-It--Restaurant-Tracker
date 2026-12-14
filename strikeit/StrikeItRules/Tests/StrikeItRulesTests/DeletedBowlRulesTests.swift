import Foundation
import Testing
@testable import StrikeItRules

/// storage-sync scenarios for deleted and missing bowls, each test named after its scenario.
struct DeletedBowlRulesTests {
    private let day = Date(timeIntervalSince1970: 1_800_000_000)

    private func bowl(_ name: String, key: String? = nil) -> BowlRecord {
        BowlRecord(createdAt: day, name: name, startingKey: key, order: 0)
    }

    private func restaurant(in bowlID: UUID?) -> RestaurantRecord {
        RestaurantRecord(
            placeID: "place", status: .wouldGoBack, bowlID: bowlID, note: "window table",
            paletteEntry: 2, addedAt: day, lastEditedAt: day.addingTimeInterval(60))
    }

    private func record(of bowl: BowlRecord, _ reason: DeletedBowlRecord.Reason) -> DeletedBowlRecord {
        DeletedBowlRecord(bowlID: bowl.id, startingKey: bowl.startingKey, reason: reason, time: day)
    }

    private func decide(
        _ restaurants: [RestaurantRecord], _ bowls: [BowlRecord], _ deleted: [DeletedBowlRecord],
        removedByStep1: Set<UUID> = []
    ) -> DeletedBowlRules.MissingBowlDecisions {
        DeletedBowlRules.settleMissingBowls(
            restaurants: restaurants, bowls: bowls, deletedBowls: deleted, removedByStep1: removedByStep1)
    }

    // MARK: Deleted starting bowls stay deleted

    @Test func newDeviceAfterADelete() {
        let old = bowl("drinks", key: "drinks")
        let fresh = bowl("drinks", key: "drinks")
        let cafe = bowl("café", key: "cafe")
        // Before sync arrives there is no record, so the fresh bowl shows.
        #expect(DeletedBowlRules.bowlsToRemove([fresh, cafe], deletedBowls: []) == [])
        #expect(DeletedBowlRules.bowlsToRemove([fresh, cafe], deletedBowls: [record(of: old, .deleted)]) == [fresh.id])
    }

    @Test func renamedThenDeleted() {
        let renamed = bowl("bars", key: "drinks")
        let fresh = bowl("drinks", key: "drinks")
        #expect(DeletedBowlRules.bowlsToRemove([fresh], deletedBowls: [record(of: renamed, .deleted)]) == [fresh.id])
    }

    @Test func ownBowlWithTheSameName() {
        let starting = bowl("drinks", key: "drinks")
        let own = bowl("drinks")
        let inOwn = restaurant(in: own.id)
        let deleted = [record(of: starting, .deleted)]
        #expect(DeletedBowlRules.bowlsToRemove([own], deletedBowls: deleted) == [])
        #expect(decide([inOwn], [own], deleted) == .init())
    }

    @Test func deletedOwnBowlIsRemovedByIDOnly() {
        let brunch = bowl("brunch")
        let other = bowl("brunch")
        #expect(DeletedBowlRules.bowlsToRemove([brunch, other], deletedBowls: [record(of: brunch, .deleted)]) == [brunch.id])
    }

    // MARK: Restaurants whose bowl is missing

    @Test func restaurantArrivesBeforeItsBowl() {
        let brunch = bowl("brunch")
        let early = restaurant(in: brunch.id)
        #expect(decide([early], [], []) == .init(hidden: [early.id]))
        #expect(decide([early], [brunch], []) == .init())
    }

    @Test func bowlDeletedOnAnotherDevice() {
        let brunch = bowl("brunch")
        let late = restaurant(in: brunch.id)
        let deleted = [record(of: brunch, .deleted)]
        // Whether the bowl is still here (step 1 removes it) or already gone.
        #expect(decide([late], [brunch], deleted) == .init(deleted: [late.id]))
        #expect(decide([late], [], deleted) == .init(deleted: [late.id]))
    }

    @Test func addedToADeletedStartingBowlsFreshCopy() {
        let old = bowl("drinks", key: "drinks")
        let fresh = bowl("drinks", key: "drinks")
        let added = restaurant(in: fresh.id)
        let deleted = [record(of: old, .deleted)]
        let removed = DeletedBowlRules.bowlsToRemove([fresh], deletedBowls: deleted)
        #expect(removed == [fresh.id])
        // After step 1 has removed the copy, and while it is still listed.
        #expect(decide([added], [], deleted, removedByStep1: removed) == .init(deleted: [added.id]))
        #expect(decide([added], [fresh], deleted) == .init(deleted: [added.id]))
    }

    // MARK: Merged copies are recorded as merged

    @Test func restaurantAddedToACopyJustBeforeAMerge() {
        let survivor = bowl("café", key: "cafe")
        let copy = bowl("café", key: "cafe")
        let dinner = bowl("dinner", key: "dinner")
        let late = restaurant(in: copy.id)
        var expected = late
        expected.bowlID = survivor.id
        // Only the bowl changes: status, note and times stay as they were.
        #expect(decide([late], [dinner, survivor], [record(of: copy, .merged)]) == .init(moved: [expected]))
    }

    @Test func survivingBowlStays() {
        let survivor = bowl("café", key: "cafe")
        let copy = bowl("café", key: "cafe")
        #expect(DeletedBowlRules.bowlsToRemove([survivor, copy], deletedBowls: [record(of: copy, .merged)]) == [])
    }

    @Test func mergedCopysKeyHasNoBowlYet() {
        let copy = bowl("café", key: "cafe")
        let late = restaurant(in: copy.id)
        #expect(decide([late], [bowl("dinner", key: "dinner")], [record(of: copy, .merged)]) == .init(hidden: [late.id]))
    }

    // MARK: Merged into a bowl that was later deleted

    @Test func cafeMergedThenDeleted() {
        let survivor = bowl("café", key: "cafe")
        let copy = bowl("café", key: "cafe")
        let late = restaurant(in: copy.id)
        let deleted = [record(of: copy, .merged), record(of: survivor, .deleted)]
        #expect(decide([late], [], deleted) == .init(deleted: [late.id]))
    }

    @Test func aCopyBothMergedAndDeletedIsDeleted() {
        let survivor = bowl("brunch")
        let copy = bowl("café", key: "cafe")
        let late = restaurant(in: copy.id)
        let deleted = [record(of: copy, .merged), record(of: copy, .deleted)]
        #expect(decide([late], [survivor], deleted) == .init(deleted: [late.id]))
    }

    @Test func restaurantWithNoBowlIDStaysHidden() {
        let loose = restaurant(in: nil)
        #expect(decide([loose], [], []) == .init(hidden: [loose.id]))
    }
}
