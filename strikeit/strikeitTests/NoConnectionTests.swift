#if DEBUG
import Foundation
import StrikeItRules
import SwiftUI
import Testing
@testable import strikeit

/// The no-connection message and its retry (tasks.md 2.5). Apple Maps, the clock and app-state
/// changes are all stood in.
@MainActor
struct NoConnectionTests {
    private let store: SwiftDataStore
    private let standIn = StandInPlaceService()
    private let held: HeldPlaces
    private let clock = FakeClock()
    private let lookups: PlaceLookups
    private let model: NoConnectionModel

    init() throws {
        store = try SwiftDataStore.inMemory()
        held = HeldPlaces(standIn)
        held.isHolding = false
        standIn.unsetLookup = .noConnection
        clock.now = Self.date("2026-12-15T12:00:00Z")
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let queue = LookupQueue(places: held, calendar: calendar, now: { [clock] in clock.now })
        lookups = PlaceLookups(store: store, queue: queue, calendar: calendar, now: { [clock] in clock.now })
        model = NoConnectionModel(lookups: lookups)
    }

    // MARK: - place-lookup "No connection"

    @Test func retryAfterReconnecting_looksUpTheRestaurantsNotYetLookedUp() async throws {
        let restaurants = try [save("a"), save("b")]
        lookups.lookUpNew()
        await settle()
        #expect(model.showing != nil)

        succeed("a")
        succeed("b")
        model.retry()
        #expect(model.showing == nil)
        await settle()

        #expect(sent.count == 4)
        #expect(lookups.showable(restaurants) == restaurants)
        #expect(model.showing == nil)
    }

    @Test func retry_skipsPlacesAlreadyShowing() async throws {
        try save("showing")
        try save("missing")
        succeed("showing")
        lookups.lookUpNew()
        await settle()

        model.retry()
        await settle()

        #expect(sent.filter { $0 == "showing" }.count == 1)
        #expect(sent.filter { $0 == "missing" }.count == 2)
    }

    @Test func retryStillOffline_theMessageShowsAgain() async throws {
        try save("a")
        lookups.lookUpNew()
        await settle()
        let first = try #require(model.showing)

        model.retry()
        await settle()

        #expect(try #require(model.showing) != first)
    }

    @Test func manyFailures_giveOneMessage_andOneLogLine() async throws {
        var shown = 0
        lookups.onNoConnectionShown = { shown += 1 }
        for number in 1...8 { try save("\(number)") }

        lookups.lookUpNew()
        await settle()

        #expect(sent.count == 8)
        #expect(shown == 1)
        model.retry()
        await settle()
        #expect(shown == 2)
    }

    @Test(arguments: [
        PlaceResult<PlaceDetails>.serverError, .otherFailure, .notFound,
    ])
    func otherFailures_showNoMessage(failure: PlaceResult<PlaceDetails>) async throws {
        try save("a")
        standIn.unsetLookup = failure
        let queue = LookupQueue(places: standIn, sleep: { _ in })
        let lookups = PlaceLookups(store: store, queue: queue)

        lookups.lookUpNew()
        await settle()

        #expect(!lookups.showsNoConnection)
    }

    // MARK: - place-lookup "Not now" and "Back with places still missing"

    @Test func notNow_lookupsAlreadyOnTheirWayDontBringItBack() async throws {
        for number in 1...5 { try save("\(number)") }
        held.isHolding = true
        lookups.lookUpNew()
        await settle()
        held.releaseOldest()
        await settle()
        #expect(model.showing != nil)

        model.notNow()
        held.isHolding = false
        held.releaseAll()
        await settle()

        #expect(sent.count == 5)
        #expect(model.showing == nil)
    }

    @Test func notNow_aLaterBatchThatFailsBringsItBack() async throws {
        try save("a")
        lookups.lookUpNew()
        await settle()
        model.notNow()

        try save("arrived")
        lookups.lookUpNew()
        await settle()

        #expect(model.showing != nil)
    }

    @Test func backWithPlacesStillMissing_theMessageShowsAgain() async throws {
        try save("a")
        lookups.lookUpNew()
        await settle()
        model.notNow()

        leave(for: 60)

        #expect(model.showing != nil)
        #expect(sent == ["a"])
    }

    @Test func backWithEveryPlaceShowing_noMessage() async throws {
        try save("a")
        standIn.lookups["a"] = [
            .success(PlaceDetails(placeID: "a", coordinate: Coordinate(latitude: 1, longitude: 2))),
            .noConnection,
        ]
        lookups.lookUpNew()
        await settle()
        leave(for: 24 * 60 * 60)
        await settle()
        model.notNow()

        leave(for: 60)

        #expect(model.showing == nil)
    }

    // MARK: - matchbook-display "Matchbook appears only after its place is looked up"

    @Test func noConnection_restaurantsStayHidden_andTheMessageShows() async throws {
        let restaurants = try [save("a"), save("b")]

        lookups.lookUpNew()
        await settle()

        #expect(lookups.showable(restaurants).isEmpty)
        #expect(model.showing != nil)
    }

    // MARK: - restaurant-entries "Remove restaurants whose place no longer exists"

    @Test func lookupFailsWithoutAConnection_doesNotCountTowardRemoval() async throws {
        // One "not found" day short of removal.
        let restaurant = try save("a", notFoundDays: ["2026-12-13", "2026-12-14"])

        lookups.lookUpNew()
        await settle()
        model.retry()
        await settle()
        leave(for: 24 * 60 * 60)
        await settle()

        #expect(sent.count == 3)
        #expect(try store.restaurants() == [restaurant])
    }

    // MARK: - place-lookup "Places keep showing during a refresh"

    @Test func offlineRefresh_theMessageShows_andPlacesAlreadyShowingStay() async throws {
        let restaurant = try save("a")
        standIn.lookups["a"] = [
            .success(PlaceDetails(placeID: "a", coordinate: Coordinate(latitude: 1, longitude: 2))),
            .noConnection,
        ]
        lookups.lookUpNew()
        await settle()
        #expect(model.showing == nil)

        leave(for: 24 * 60 * 60)
        await settle()

        #expect(model.showing != nil)
        #expect(lookups.showable([restaurant]) == [restaurant])
    }

    // MARK: - Helpers

    private var sent: [String] {
        standIn.requests.compactMap {
            if case .lookUp(let id) = $0 { id } else { nil }
        }
    }

    private static func date(_ text: String) -> Date {
        ISO8601DateFormatter().date(from: text)!
    }

    private func leave(for seconds: TimeInterval) {
        lookups.scenePhaseChanged(to: .background)
        clock.now += seconds
        lookups.scenePhaseChanged(to: .active)
    }

    @discardableResult
    private func save(_ placeID: String, notFoundDays: [String] = []) throws -> RestaurantRecord {
        let time = Date(timeIntervalSince1970: Double(try store.restaurants().count))
        let restaurant = RestaurantRecord(
            placeID: placeID, status: .wantToGo, bowlID: UUID(), note: nil, paletteEntry: 0,
            addedAt: time, lastEditedAt: time, notFoundDays: notFoundDays)
        try store.save(restaurant)
        return restaurant
    }

    private func succeed(_ id: String) {
        standIn.lookups[id] = [.success(PlaceDetails(placeID: id, coordinate: Coordinate(latitude: 1, longitude: 2)))]
    }

    private func settle() async {
        for _ in 0..<1_000 { await Task.yield() }
    }
}
#endif
