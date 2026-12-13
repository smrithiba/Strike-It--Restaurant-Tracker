import Foundation
import StrikeItRules
import Testing
@testable import strikeit

@MainActor
struct StoreTests {
    private let day = Date(timeIntervalSince1970: 1_800_000_000)

    private func bowl(_ name: String, order: Int = 0) -> BowlRecord {
        BowlRecord(createdAt: day, name: name, startingKey: name, order: order)
    }

    private func restaurant(in bowlID: UUID, note: String? = nil) -> RestaurantRecord {
        RestaurantRecord(
            placeID: "test-place", status: .wantToGo, bowlID: bowlID, note: note,
            paletteEntry: 2, addedAt: day, lastEditedAt: day.addingTimeInterval(60))
    }

    /// storage-sync, "Two devices on one Apple ID". The two-device part is checked by hand (task 1.12).
    @Test func twoDevicesOnOneAppleID_savedRestaurantIsWrittenToCloudKitStore() throws {
        let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appending(path: "cloud.store")

        let store = try SwiftDataStore.cloudKit(url: url)
        #expect(store.cloudKitContainerIdentifierInUse == "iCloud.smrithiba.strikeit")
        let dinner = bowl("dinner")
        try store.save(dinner)
        let saved = restaurant(in: dinner.id)
        try store.save(saved)

        #expect(try SwiftDataStore.localFile(url: url).restaurants() == [saved])

        // So a simulator signed in to iCloud isn't left with test data.
        try store.deleteRestaurant(id: saved.id)
        try store.deleteBowl(id: dinner.id)
    }

    /// storage-sync, "Move to another bowl".
    @Test func moveToAnotherBowl_storedBowlIsTheNewOneOnly() throws {
        let store = try SwiftDataStore.inMemory()
        let dinner = bowl("dinner")
        let dessert = bowl("dessert", order: 1)
        try store.save(dinner)
        try store.save(dessert)
        let saved = restaurant(in: dinner.id)
        try store.save(saved)

        try store.setBowl(dessert.id, forRestaurant: saved.id)

        var moved = saved
        moved.bowlID = dessert.id
        #expect(try store.restaurants() == [moved])
        #expect(try store.linkedBowlID(ofRestaurant: saved.id) == dessert.id)
        #expect(try store.linkedRestaurantIDs(ofBowl: dessert.id) == [saved.id])
        #expect(try store.linkedRestaurantIDs(ofBowl: dinner.id).isEmpty)
    }

    /// storage-sync, "Restaurant arrives before its bowl".
    @Test func restaurantArrivesBeforeItsBowl_bowlIDStillNamesTheBowl() throws {
        let store = try SwiftDataStore.inMemory()
        let brunch = bowl("brunch")
        let saved = restaurant(in: brunch.id)

        try store.save(saved)

        #expect(try store.linkedBowlID(ofRestaurant: saved.id) == nil)
        #expect(try store.restaurants().map(\.bowlID) == [brunch.id])

        try store.save(brunch)
        #expect(try store.linkedBowlID(ofRestaurant: saved.id) == brunch.id)
    }

    /// restaurant-entries, "Saved entry contents".
    @Test func savedEntryContents_holdsTheListedFieldsAndNoPlaceDetails() throws {
        let store = try SwiftDataStore.inMemory()
        let dinner = bowl("dinner")
        try store.save(dinner)
        var saved = restaurant(in: dinner.id, note: "Try the noodles")
        saved.notFoundDays = ["2026-12-13"]

        try store.save(saved)

        #expect(try store.restaurants() == [saved])
        // A new stored field, such as a name or address, fails here.
        #expect(SwiftDataStore.storedRestaurantFields == [
            "id", "placeID", "status", "bowl", "bowlID", "note", "paletteEntry",
            "addedAt", "lastEditedAt", "notFoundDays",
        ])
    }

    @Test func bowlsKeepTheirFieldsAndComeBackInOrder() throws {
        let store = try SwiftDataStore.inMemory()
        let second = BowlRecord(createdAt: day, name: "brunch", vesselColor: 3, order: 1, lastRenamedAt: day)
        let first = bowl("dinner")
        try store.save(second)
        try store.save(first)
        #expect(try store.bowls() == [first, second])

        var renamed = first
        renamed.name = "supper"
        renamed.lastRenamedAt = day
        try store.save(renamed)
        #expect(try store.bowls() == [renamed, second])
    }

    @Test func deletingABowlLeavesItsRestaurantsNamingIt() throws {
        let store = try SwiftDataStore.inMemory()
        let dinner = bowl("dinner")
        try store.save(dinner)
        let saved = restaurant(in: dinner.id)
        try store.save(saved)

        try store.deleteBowl(id: dinner.id)

        #expect(try store.bowls().isEmpty)
        #expect(try store.restaurants() == [saved])
        #expect(try store.linkedBowlID(ofRestaurant: saved.id) == nil)
    }

    @Test func deletedBowlRecordsAreKeptOnePerBowl() throws {
        let store = try SwiftDataStore.inMemory()
        let deleted = DeletedBowlRecord(bowlID: UUID(), startingKey: "drinks", reason: .deleted, time: day)
        let merged = DeletedBowlRecord(
            bowlID: UUID(), startingKey: nil, reason: .merged, time: day.addingTimeInterval(1))

        try store.add(deleted)
        try store.add(merged)

        #expect(try store.deletedBowls() == [deleted, merged])
    }
}
