import Foundation
import StrikeItRules
import Testing
@testable import strikeit

/// Applying what a lookup result decided (task 2.4).
@MainActor
struct LookupStoreTests {
    private let day = Date(timeIntervalSince1970: 1_800_000_000)

    /// A store holding one bowl and one restaurant in it.
    private func fixture() throws -> (SwiftDataStore, RestaurantRecord) {
        let store = try SwiftDataStore.inMemory()
        let bowl = BowlRecord(createdAt: day, name: "dinner", order: 0)
        try store.save(bowl)
        let restaurant = RestaurantRecord(
            placeID: "old", status: .wantToGo, bowlID: bowl.id, note: "booth", paletteEntry: 1,
            addedAt: day, lastEditedAt: day, notFoundDays: ["2026-12-10"])
        try store.save(restaurant)
        return (store, restaurant)
    }

    /// One lookup on a device: decides on the device's own record and applies it.
    private func lookUp(_ outcome: LookupOutcome, on store: SwiftDataStore, daysLater: Double) throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/New_York")!
        for restaurant in try store.restaurants() {
            try store.apply(LookupRules.decide(
                outcome, for: restaurant, now: day.addingTimeInterval(daysLater * 86_400), calendar: calendar))
        }
    }

    /// Acts out iCloud: the other device's copy of the restaurant becomes this one's, or goes if
    /// this one was removed.
    private func sync(_ id: UUID, from: SwiftDataStore, to: SwiftDataStore) throws {
        if let restaurant = try from.restaurants().first(where: { $0.id == id }) {
            try to.save(restaurant)
        } else {
            try to.deleteRestaurant(id: id)
        }
    }

    /// storage-sync, "Days on two devices".
    @Test func daysOnTwoDevices() throws {
        let (phone, restaurant) = try fixture()  // One day already counted on the phone.
        let iPad = try SwiftDataStore.inMemory()
        try lookUp(.notFound, on: phone, daysLater: 1)
        try sync(restaurant.id, from: phone, to: iPad)

        try lookUp(.notFound, on: iPad, daysLater: 2)
        #expect(try iPad.restaurants() == [])
        try sync(restaurant.id, from: iPad, to: phone)

        #expect(try phone.restaurants() == [])
    }

    /// storage-sync, "Success on another device".
    @Test func successOnAnotherDevice() throws {
        let (phone, restaurant) = try fixture()
        let iPad = try SwiftDataStore.inMemory()
        try lookUp(.notFound, on: phone, daysLater: 1)
        #expect(try phone.restaurants().first?.notFoundDays.count == 2)
        try sync(restaurant.id, from: phone, to: iPad)

        try lookUp(.success(currentPlaceID: "old"), on: iPad, daysLater: 1.1)
        try sync(restaurant.id, from: iPad, to: phone)

        #expect(try phone.restaurants().first?.notFoundDays == [])
        try lookUp(.notFound, on: phone, daysLater: 2)
        #expect(try phone.restaurants().first?.notFoundDays.count == 1)
    }

    @Test func anUpdateSavesThePlaceIDAndDays() throws {
        let (store, restaurant) = try fixture()
        var changed = restaurant
        changed.placeID = "new"
        changed.notFoundDays = []

        try store.apply(.update(changed))

        #expect(try store.restaurants() == [changed])
        #expect(try store.linkedBowlID(ofRestaurant: restaurant.id) == restaurant.bowlID)
    }

    @Test func anUpdateKeepsChangesMadeSinceTheDecision() throws {
        let (store, restaurant) = try fixture()
        var edited = restaurant
        edited.status = .wouldGoBack
        edited.lastEditedAt = day.addingTimeInterval(100)
        try store.save(edited)
        var decided = restaurant
        decided.placeID = "new"

        try store.apply(.update(decided))

        edited.placeID = "new"
        #expect(try store.restaurants() == [edited])
    }

    @Test func aDeleteRemovesTheRestaurantOnly() throws {
        let (store, restaurant) = try fixture()

        try store.apply(.delete(restaurant.id))

        #expect(try store.restaurants() == [])
        #expect(try store.bowls().count == 1)
        #expect(try store.deletedBowls() == [])
    }

    @Test func aDecisionForADeletedRestaurantDoesNothing() throws {
        let (store, restaurant) = try fixture()
        try store.deleteRestaurant(id: restaurant.id)

        try store.apply(.update(restaurant))
        try store.apply(.delete(restaurant.id))

        #expect(try store.restaurants() == [])
    }

    @Test func aFailedApplyLeavesTheStoreUnchanged() throws {
        let (store, restaurant) = try fixture()
        var changed = restaurant
        changed.placeID = "new"

        for decision in [LookupRules.Decision.update(changed), .delete(restaurant.id)] {
            store.failsSaving = true
            #expect(throws: SwiftDataStore.InjectedFailure.self) { try store.apply(decision) }
            store.failsSaving = false
            // A later save must not carry the failed change with it.
            try store.save([])

            #expect(try store.restaurants() == [restaurant])
        }
    }
}
