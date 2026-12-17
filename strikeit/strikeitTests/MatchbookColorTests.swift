import Foundation
import StrikeItRules
import Testing
@testable import strikeit

@MainActor
struct MatchbookColorTests {
    private let day = Date(timeIntervalSince1970: 1_800_000_000)

    private func save(_ entry: Int, in bowl: BowlRecord, to store: SwiftDataStore) throws -> UUID {
        let restaurant = RestaurantRecord(
            placeID: UUID().uuidString, status: .wantToGo, bowlID: bowl.id, paletteEntry: entry,
            addedAt: day, lastEditedAt: day)
        try store.save(restaurant)
        return restaurant.id
    }

    /// matchbook-display, "Least used in the bowl": only this bowl's stored restaurants count,
    /// including one whose link iCloud has left empty (A3).
    @Test func leastUsedInTheBowl_countsTheStoredRestaurantsOfThatBowlOnly() throws {
        let store = try SwiftDataStore.inMemory()
        let cafe = BowlRecord(createdAt: day, name: "café", startingKey: "cafe", order: 0)
        let own = BowlRecord(createdAt: day, name: "tacos", order: 1)
        try store.save([cafe, own])

        _ = try save(1, in: cafe, to: store)
        let unlinked = try save(2, in: cafe, to: store)
        try store.unlinkBowl(fromRestaurant: unlinked)
        _ = try save(3, in: own, to: store)

        #expect(try store.paletteEntry(forNewRestaurantIn: cafe) == 3)
        #expect(try store.paletteEntry(forNewRestaurantIn: own) == 1)
    }
}
