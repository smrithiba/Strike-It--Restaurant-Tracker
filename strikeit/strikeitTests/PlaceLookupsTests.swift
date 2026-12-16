#if DEBUG
import Foundation
import StrikeItRules
import SwiftUI
import Testing
@testable import strikeit

/// Lookups at launch and the refresh (tasks.md 2.3). Apple Maps, the clock, the time zone and
/// app-state changes are all stood in; nothing waits in real time.
@MainActor
struct PlaceLookupsTests {
    private let store: SwiftDataStore
    private let standIn = StandInPlaceService()
    private let held: HeldPlaces
    private let sleeper = FakeSleeper()
    private let clock = FakeClock()

    init() throws {
        store = try SwiftDataStore.inMemory()
        held = HeldPlaces(standIn)
        held.isHolding = false
        clock.now = Self.date("2026-12-15T12:00:00Z")
    }

    // MARK: - place-lookup "Look up places by stored place ID"

    @Test func appOpened_detailsComeFromAppleMapsLookups() async throws {
        try save("a")
        succeed("a", name: "The Long Table")
        let lookups = makeLookups()
        #expect(lookups.details(forPlaceID: "a") == nil)

        try launch(lookups)
        await settle()

        #expect(sent == ["a"])
        #expect(lookups.details(forPlaceID: "a")?.name == "The Long Table")
        #expect(lookups.outcome(forPlaceID: "a") == .found)
    }

    @Test func appClosedAndOpenedAgain_detailsAreNotStored_andAreLookedUpAgain() async throws {
        let restaurant = try save("a")
        succeed("a", name: "The Long Table")
        try launch(makeLookups())
        await settle()

        // Nothing Apple returned was written.
        #expect(try store.restaurants() == [restaurant])
        let reopened = makeLookups()
        #expect(reopened.details(forPlaceID: "a") == nil)
        try launch(reopened)
        await settle()
        #expect(sent == ["a", "a"])
        #expect(reopened.details(forPlaceID: "a") != nil)
    }

    // MARK: - place-lookup "Every saved place is looked up", "Lookups start at launch"

    @Test func mapOpenedAfterLaunch_everyRestaurantIsLookedUpWithoutAScreenAsking() async throws {
        let restaurants = try [save("a", bowl: UUID()), save("b", bowl: UUID()), save("c", bowl: nil)]
        for id in ["a", "b", "c"] { succeed(id) }
        let lookups = makeLookups()

        try launch(lookups)
        await settle()

        #expect(Set(sent) == ["a", "b", "c"])
        #expect(Set(lookups.showable(restaurants)) == Set(restaurants))
    }

    @Test func homeAfterLaunch_placesShowAsTheirLookupsSucceed() async throws {
        let restaurants = try ["a", "b", "c", "d", "e"].map { try save($0) }
        for restaurant in restaurants { succeed(restaurant.placeID) }
        held.isHolding = true
        let lookups = makeLookups()
        try launch(lookups)
        await settle()
        #expect(lookups.showable(restaurants).isEmpty)

        held.releaseOldest()
        await settle()
        #expect(lookups.showable(restaurants).count == 1)

        await releaseAll()
        #expect(lookups.showable(restaurants) == restaurants)
    }

    @Test func bowlOpenedDuringLaunchLookups_thatBowlsPlacesAreLookedUpNext() async throws {
        // Saved first, so they would otherwise be last: newest added goes first.
        let dessert = try ["dessert1", "dessert2"].map { try save($0) }
        for number in 1...5 { try save("other\(number)") }
        held.isHolding = true
        let lookups = makeLookups()
        try launch(lookups)
        // At once, before anything else has had a chance to run.
        lookups.moveToFront(dessert.map(\.id))
        await settle()
        #expect(sent.count == 3)

        held.releaseOldest()
        await settle()
        held.releaseOldest()
        await settle()

        #expect(Array(sent[3...]) == ["dessert1", "dessert2"])
        await releaseAll()
    }

    @Test func restaurantArrivingFromICloud_isLookedUpAfterTheDownload() async throws {
        let lookups = makeLookups()
        let cleanup = try launch(lookups)
        succeed("theirs")

        try save("theirs")
        store.sendDownload(.finished(succeeded: true))
        await cleanup.waitUntilIdle()
        await settle()

        #expect(sent == ["theirs"])
        #expect(lookups.details(forPlaceID: "theirs") != nil)
    }

    @Test func restaurantAddedOnTheDebugScreen_isLookedUp() async throws {
        let lookups = makeLookups()
        let defaults = try #require(UserDefaults(suiteName: "test-\(UUID().uuidString)"))
        let model = DebugModel(
            store: store, phone: PhoneOnlyValues(defaults: defaults), log: DebugEventLog(), lookups: lookups)
        standIn.lookups["a"] = [.success(PlaceDetails(
            placeID: "a", name: "The Long Table", category: .cafe,
            coordinate: Coordinate(latitude: 1.5, longitude: 2.5)))]

        model.addRestaurant(placeID: "a", status: .wantToGo, bowlID: UUID())
        let restaurant = try #require(model.restaurants.first)
        #expect(model.lookupLines(for: restaurant) == ["Lookup: waiting"])
        await settle()

        #expect(model.lookupLines(for: restaurant) == [
            "Lookup: found", "Name: The Long Table", "Category: MKPOICategoryCafe", "Position: 1.5, 2.5",
        ])
    }

    @Test(arguments: [
        (PlaceResult<PlaceDetails>.notFound, PlaceLookups.Outcome.notFound),
        (.serverError, .serverError),
        (.noConnection, .noConnection),
        (.otherFailure, .otherFailure),
    ])
    func eachFailure_isKeptAsTheLatestOutcome(
        answer: PlaceResult<PlaceDetails>, outcome: PlaceLookups.Outcome
    ) async throws {
        try save("a")
        standIn.lookups["a"] = [answer]
        let lookups = makeLookups()

        try launch(lookups)
        await settle()

        #expect(lookups.outcome(forPlaceID: "a") == outcome)
    }

    @Test func throttledLookup_showsAsThrottledUntilTheQueueAsksAgain() async throws {
        try save("a")
        standIn.lookups["a"] = [.throttled, .success(details("a"))]
        sleeper.wakesAtOnce = false
        let lookups = makeLookups()
        try launch(lookups)
        await settle()
        #expect(lookups.outcome(forPlaceID: "a") == .throttled)

        sleeper.wake()
        await settle()

        #expect(lookups.outcome(forPlaceID: "a") == .found)
    }

    // MARK: - place-lookup "Details refresh after a long break"

    @Test func backAfterALongBreak_everyPlaceIsLookedUpAgain_screenInViewFirst() async throws {
        let inView = try save("inView")
        for number in 1...4 { try save("other\(number)") }
        for id in ["inView", "other1", "other2", "other3", "other4"] { succeed(id) }
        let lookups = makeLookups()
        try launch(lookups)
        await settle()
        lookups.moveToFront([inView.id])

        leave(lookups, for: 2 * 24 * 60 * 60)
        await settle()

        #expect(sent.count == 10)
        #expect(sent.dropFirst(5).first == "inView")
    }

    @Test func newDay_everyPlaceIsLookedUpAgain_soANewNotFoundDayIsCounted() async throws {
        try save("a")
        standIn.lookups["a"] = [.notFound]
        clock.now = Self.date("2026-12-15T23:30:00Z")
        let lookups = makeLookups()
        try launch(lookups)
        await settle()

        leave(lookups, for: 60 * 60)
        await settle()

        #expect(sent == ["a", "a"])
        #expect(try store.restaurants().first?.notFoundDays == ["2026-12-15", "2026-12-16"])
    }

    @Test func newDay_isTheDayInThePhonesTimeZone() async throws {
        try save("a")
        succeed("a")
        // 11:55 pm in a zone 5 hours behind UTC.
        clock.now = Self.date("2026-12-16T04:55:00Z")
        let lookups = makeLookups(secondsFromGMT: -5 * 60 * 60)
        try launch(lookups)
        await settle()

        leave(lookups, for: 10 * 60)
        await settle()

        #expect(sent == ["a", "a"])
    }

    @Test func leftOpenPastMidnight_refreshesOnTheNextReturn() async throws {
        try save("a")
        succeed("a")
        let lookups = makeLookups()
        try launch(lookups)
        await settle()

        clock.now = Self.date("2026-12-16T09:00:00Z")
        await settle()
        #expect(sent == ["a"])
        leave(lookups, for: 60)
        await settle()

        #expect(sent == ["a", "a"])
    }

    @Test func shortBreak_keepsTheDetailsItHas() async throws {
        try save("a")
        succeed("a")
        let lookups = makeLookups()
        try launch(lookups)
        await settle()

        leave(lookups, for: 10 * 60)
        await settle()

        #expect(sent == ["a"])
        #expect(lookups.details(forPlaceID: "a") != nil)
    }

    @Test func becomingInactiveAlone_isNotABreak() async throws {
        try save("a")
        succeed("a")
        let lookups = makeLookups()
        try launch(lookups)
        await settle()

        clock.now = Self.date("2026-12-17T12:00:00Z")
        lookups.scenePhaseChanged(to: .inactive)
        lookups.scenePhaseChanged(to: .active)
        await settle()

        #expect(sent == ["a"])
    }

    // MARK: - place-lookup "Places keep showing during a refresh"

    @Test func newDayRefresh_placesKeepShowingUntilTheirNewLookupsAnswer() async throws {
        try save("a")
        standIn.lookups["a"] = [
            .success(details("a", name: "Old name")), .success(details("a", name: "New name")),
        ]
        let lookups = makeLookups()
        try launch(lookups)
        await settle()

        held.isHolding = true
        leave(lookups, for: 24 * 60 * 60)
        await settle()
        #expect(lookups.details(forPlaceID: "a")?.name == "Old name")
        #expect(lookups.outcome(forPlaceID: "a") == .waiting)

        await releaseAll()
        #expect(lookups.details(forPlaceID: "a")?.name == "New name")
    }

    @Test func goneDuringARefresh_itIsHidden_andItsStoredFieldsAreKept() async throws {
        let restaurant = try save("a")
        standIn.lookups["a"] = [.success(details("a")), .notFound]
        let lookups = makeLookups()
        try launch(lookups)
        await settle()

        leave(lookups, for: 24 * 60 * 60)
        await settle()

        #expect(lookups.showable([restaurant]).isEmpty)
        var expected = restaurant
        expected.notFoundDays = ["2026-12-16"]
        #expect(try store.restaurants() == [expected])
    }

    @Test(arguments: [
        PlaceResult<PlaceDetails>.noConnection, .serverError, .otherFailure,
    ])
    func offlineRefresh_placesAlreadyShowingKeepShowing(failure: PlaceResult<PlaceDetails>) async throws {
        let restaurant = try save("a")
        standIn.lookups["a"] = [.success(details("a")), failure]
        let lookups = makeLookups()
        try launch(lookups)
        await settle()

        leave(lookups, for: 24 * 60 * 60)
        await settle()

        #expect(lookups.showable([restaurant]) == [restaurant])
        #expect(try store.restaurants() == [restaurant])
    }

    // MARK: - matchbook-display "Matchbook appears only after its place is looked up"

    @Test func lookupPending_theRestaurantCantShowUntilItsLookupSucceeds() async throws {
        let newer = try save("newer", added: 2)
        let older = try save("older", added: 1)
        succeed("newer")
        succeed("older")
        held.isHolding = true
        let lookups = makeLookups()
        try launch(lookups)
        await settle()
        #expect(lookups.showable([newer, older]).isEmpty)

        await releaseAll()

        // In the order given, which is newest first.
        #expect(lookups.showable([newer, older]) == [newer, older])
    }

    @Test func collectingNotFoundDays_itStaysHidden_andStoredFieldsAreKept() async throws {
        let restaurant = try save("a", note: "window table")
        standIn.lookups["a"] = [.notFound]
        let lookups = makeLookups()

        try launch(lookups)
        await settle()

        #expect(lookups.showable([restaurant]).isEmpty)
        var expected = restaurant
        expected.notFoundDays = ["2026-12-15"]
        #expect(try store.restaurants() == [expected])
    }

    @Test func foundAgain_itCanShowWithItsFieldsUnchanged() async throws {
        let restaurant = try save("a", note: "window table")
        standIn.lookups["a"] = [.notFound, .success(details("a"))]
        let lookups = makeLookups()
        try launch(lookups)
        await settle()

        leave(lookups, for: 24 * 60 * 60)
        await settle()

        #expect(lookups.showable([restaurant]) == [restaurant])
        #expect(try store.restaurants() == [restaurant])
    }

    // MARK: - Removed and changed restaurants

    @Test func deletedOnItsThirdDay_isNotLookedUpAgain() async throws {
        try save("a", notFoundDays: ["2026-12-13", "2026-12-14"])
        standIn.lookups["a"] = [.notFound]
        let lookups = makeLookups()
        try launch(lookups)
        await settle()
        #expect(try store.restaurants().isEmpty)

        leave(lookups, for: 24 * 60 * 60)
        await settle()

        #expect(sent == ["a"])
        #expect(lookups.outcome(forPlaceID: "a") == nil)
    }

    @Test func lateAnswer_neverBringsBackADeletedRestaurant() async throws {
        let restaurant = try save("a")
        succeed("a")
        held.isHolding = true
        let lookups = makeLookups()
        try launch(lookups)
        await settle()

        try store.deleteRestaurant(id: restaurant.id)
        await releaseAll()

        #expect(try store.restaurants().isEmpty)
        #expect(lookups.details(forPlaceID: "a") == nil)
    }

    @Test func newPlaceID_theDetailsAreKeptUnderIt_andItIsNotAskedAgain() async throws {
        try save("old")
        standIn.lookups["old"] = [.success(details("new", name: "The Long Table"))]
        let lookups = makeLookups()
        try launch(lookups)
        await settle()

        lookups.lookUpNew()
        await settle()

        #expect(try store.restaurants().map(\.placeID) == ["new"])
        #expect(lookups.details(forPlaceID: "new")?.name == "The Long Table")
        #expect(lookups.details(forPlaceID: "old") == nil)
        #expect(sent == ["old"])
    }

    @Test func twoEntriesForOnePlace_shareALookup_andBothAreUpdated() async throws {
        try save("a")
        try save("a")
        standIn.lookups["a"] = [.notFound]
        let lookups = makeLookups()

        lookups.lookUpNew()
        await settle()

        #expect(sent == ["a"])
        #expect(try store.restaurants().map(\.notFoundDays) == [["2026-12-15"], ["2026-12-15"]])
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

    private func makeLookups(secondsFromGMT: Int = 0) -> PlaceLookups {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: secondsFromGMT)!
        let queue = LookupQueue(
            places: held, calendar: calendar,
            now: { [clock] in clock.now }, sleep: { [sleeper] in await sleeper.sleep($0) })
        return PlaceLookups(store: store, queue: queue, calendar: calendar, now: { [clock] in clock.now })
    }

    /// Starts the app as `strikeitApp` does.
    @discardableResult
    private func launch(_ lookups: PlaceLookups) throws -> SyncCleanupRunner {
        let suite = "test-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let phone = PhoneOnlyValues(defaults: defaults)
        // No starting bowls: these tests are about restaurants.
        phone.createdStartingBowls = true
        return strikeitApp.start(store: store, phone: phone, lookups: lookups)
    }

    /// Puts the app in the background for this long, then returns to it.
    private func leave(_ lookups: PlaceLookups, for seconds: TimeInterval) {
        lookups.scenePhaseChanged(to: .inactive)
        lookups.scenePhaseChanged(to: .background)
        clock.now += seconds
        lookups.scenePhaseChanged(to: .inactive)
        lookups.scenePhaseChanged(to: .active)
    }

    /// Without `added`, each one saved is newer than those before it.
    @discardableResult
    private func save(
        _ placeID: String, bowl: UUID? = UUID(), note: String? = nil,
        added: TimeInterval? = nil, notFoundDays: [String] = []
    ) throws -> RestaurantRecord {
        let count = try store.restaurants().count
        let time = Date(timeIntervalSince1970: added ?? Double(count))
        let restaurant = RestaurantRecord(
            placeID: placeID, status: .wantToGo, bowlID: bowl, note: note, paletteEntry: 0,
            addedAt: time, lastEditedAt: time, notFoundDays: notFoundDays)
        try store.save(restaurant)
        return restaurant
    }

    private func details(_ id: String, name: String? = nil) -> PlaceDetails {
        PlaceDetails(placeID: id, name: name, coordinate: Coordinate(latitude: 1, longitude: 2))
    }

    private func succeed(_ id: String, name: String? = nil) {
        standIn.lookups[id] = [.success(details(id, name: name))]
    }

    private func releaseAll() async {
        held.isHolding = false
        held.releaseAll()
        await settle()
    }

    private func settle() async {
        for _ in 0..<1_000 { await Task.yield() }
    }
}
#endif
