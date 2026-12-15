#if DEBUG
import Foundation
import StrikeItRules
import SwiftUI
import Testing
@testable import strikeit

/// The debug screen's feature model (tasks.md 1.10).
@MainActor
struct DebugModelTests {
    private let longAgo = Date(timeIntervalSince1970: 1_600_000_000)

    private func model(on store: any Store) throws -> DebugModel {
        let suite = "test-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        return DebugModel(store: store, phone: PhoneOnlyValues(defaults: defaults), log: DebugEventLog())
    }

    @Test func addBowl_isSavedLastWithTheNextColor() throws {
        let store = try SwiftDataStore.inMemory()
        let model = try model(on: store)

        model.addBowl(name: "  brunch ", now: longAgo)
        model.addBowl(name: "tacos", now: longAgo + 1)
        model.addBowl(name: "   ")

        let bowls = try store.bowls()
        #expect(bowls.map(\.name) == ["brunch", "tacos"])
        #expect(bowls.map(\.order) == [0, 1])
        #expect(bowls.map(\.vesselColor) == [0, 1])
        #expect(bowls.map(\.startingKey) == [nil, nil])
        #expect(bowls.first?.createdAt == longAgo)
        #expect(model.bowls == bowls)
    }

    @Test func addBowl_takesTheColorAfterTheNewestUserBowlAndWraps() throws {
        let store = try SwiftDataStore.inMemory()
        try store.save(BowlRecord(createdAt: longAgo, name: "old", vesselColor: 1, order: 0))
        try store.save(BowlRecord(createdAt: longAgo + 1, name: "newer", vesselColor: 5, order: 1))
        let model = try model(on: store)

        model.addBowl(name: "next", now: longAgo + 2)

        #expect(try store.bowls().last?.vesselColor == 0)
    }

    @Test func renameBowl_setsTheNameAndTheRenameTime() throws {
        let store = try SwiftDataStore.inMemory()
        let cafe = BowlRecord(createdAt: longAgo, name: "café", startingKey: "cafe", order: 0)
        try store.save(cafe)
        let model = try model(on: store)

        model.renameBowl(id: cafe.id, to: "  ")
        #expect(try store.bowls() == [cafe])

        model.renameBowl(id: cafe.id, to: "coffee", now: longAgo + 5)

        var renamed = cafe
        renamed.name = "coffee"
        renamed.lastRenamedAt = longAgo + 5
        #expect(try store.bowls() == [renamed])
        #expect(model.log.events.map(\.text) == ["Renamed bowl café to coffee"])
    }

    @Test func deleteBowl_removesItAndItsRestaurantsAndRecordsTheDelete() throws {
        let store = try SwiftDataStore.inMemory()
        let drinks = BowlRecord(createdAt: longAgo, name: "drinks", startingKey: "drinks", order: 0)
        try store.save(drinks)
        let model = try model(on: store)
        model.addRestaurant(placeID: "bar", status: .wantToGo, bowlID: drinks.id)

        model.deleteBowl(id: drinks.id, now: longAgo + 5)

        #expect(model.bowls.isEmpty)
        #expect(model.restaurants.isEmpty)
        #expect(try store.deletedBowls()
            == [DeletedBowlRecord(bowlID: drinks.id, startingKey: "drinks", reason: .deleted, time: longAgo + 5)])
    }

    @Test func addRestaurant_allowsTheSamePlaceTwice() throws {
        let store = try SwiftDataStore.inMemory()
        let model = try model(on: store)
        let bowlID = UUID()

        model.addRestaurant(placeID: "same", status: .wantToGo, bowlID: bowlID, now: longAgo)
        model.addRestaurant(placeID: "same", status: .wouldGoBack, bowlID: bowlID, now: longAgo + 1)
        model.addRestaurant(placeID: " ", status: .wantToGo, bowlID: bowlID)

        #expect(model.restaurants.map(\.placeID) == ["same", "same"])
        #expect(model.restaurants.map(\.status) == [.wouldGoBack, .wantToGo])
        #expect(model.restaurants.map(\.addedAt) == [longAgo + 1, longAgo])
        #expect(model.restaurants.map(\.lastEditedAt) == [longAgo + 1, longAgo])
        // No such bowl is on the device, so the screen marks them hidden.
        #expect(model.bowlName(bowlID) == nil)
    }

    @Test func eventLogListsTheLaunchRunDownloadsAndReturns_newestFirst() async throws {
        let store = try SwiftDataStore.inMemory()
        try store.add(DeletedBowlRecord(bowlID: UUID(), startingKey: "drinks", reason: .deleted, time: longAgo))
        let log = DebugEventLog()
        let suite = "test-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let cleanup = strikeitApp.start(store: store, phone: PhoneOnlyValues(defaults: defaults)) {
            log.watch(store: store, cleanup: $0)
        }

        store.sendDownload(.started)
        store.sendDownload(.finished(succeeded: false))
        cleanup.scenePhaseChanged(to: .background)
        cleanup.scenePhaseChanged(to: .active)
        await cleanup.waitUntilIdle()

        #expect(log.events.map(\.text) == [
            "Cleanup ran: no changes",
            "Returned from background",
            "iCloud download finished: failed",
            "iCloud download started",
            "Cleanup ran: \nRemoved deleted bowl drinks",
        ])
    }

    @Test func cleanupSummaryTellsMergedFromDeletedWithTheirBowl() {
        let kept = BowlRecord(createdAt: longAgo, name: "dinner", order: 0)
        let gone = BowlRecord(createdAt: longAgo, name: "brunch", order: 1)
        func restaurant(_ place: String, in bowl: BowlRecord, added: Date) -> RestaurantRecord {
            RestaurantRecord(
                placeID: place, status: .wantToGo, bowlID: bowl.id, paletteEntry: 0,
                addedAt: added, lastEditedAt: added)
        }
        let restaurants = [
            restaurant("twice", in: kept, added: longAgo),
            restaurant("twice", in: kept, added: longAgo + 1),
            restaurant("lost", in: gone, added: longAgo),
        ]
        let decisions = SyncCleanup.decide(
            bowls: [kept, gone], restaurants: restaurants,
            deletedBowls: [DeletedBowlRecord(bowlID: gone.id, startingKey: nil, reason: .deleted, time: longAgo)],
            time: longAgo)

        let summary = DebugEventLog.summary(bowls: [kept, gone], restaurants: restaurants, decisions: decisions)

        #expect(summary.contains("Removed deleted bowl brunch"))
        #expect(summary.contains("Merged away duplicate \"twice\" in dinner"))
        #expect(summary.contains("Deleted with its bowl: \"lost\" in brunch"))
    }
}
#endif
