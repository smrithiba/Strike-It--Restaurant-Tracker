import Foundation
import StrikeItRules
import SwiftUI
import Testing
@testable import strikeit

/// When the sync cleanup runs.
@MainActor
struct SyncCleanupRunnerTests {
    private let longAgo = Date(timeIntervalSince1970: 1_600_000_000)

    /// Starts the app on a stand-in store, as a new phone does.
    private func launched(_ store: any Store) throws -> SyncCleanupRunner {
        let suite = "test-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        return strikeitApp.start(store: store, phone: PhoneOnlyValues(defaults: defaults))
    }

    /// Saves what a second device would sync: its own, older café bowl with a restaurant in it.
    @discardableResult
    private func secondDeviceCafe(arrivingIn store: SwiftDataStore) throws -> BowlRecord {
        let cafe = BowlRecord(createdAt: longAgo, name: "café", startingKey: "cafe", order: 0)
        try store.save(cafe)
        try store.save(RestaurantRecord(
            placeID: "their-place", status: .wantToGo, bowlID: cafe.id, paletteEntry: 0,
            addedAt: longAgo, lastEditedAt: longAgo))
        return cafe
    }

    private func cafes(_ store: any Store) throws -> [BowlRecord] {
        try store.bowls().filter { $0.startingKey == "cafe" }
    }

    /// storage-sync, "New phone's first download".
    @Test func newPhonesFirstDownload_duplicateAndDeletedStartingBowlsDisappear() async throws {
        let store = try SwiftDataStore.inMemory()
        let cleanup = try launched(store)
        #expect(try store.bowls().count == 6)

        store.sendDownload(.started)
        let theirCafe = try secondDeviceCafe(arrivingIn: store)
        try store.add(DeletedBowlRecord(bowlID: UUID(), startingKey: "drinks", reason: .deleted, time: longAgo))
        await cleanup.waitUntilIdle()
        // Nothing runs until the download finishes.
        #expect(try store.bowls().count == 7)

        store.sendDownload(.finished(succeeded: true))
        await cleanup.waitUntilIdle()

        #expect(try cafes(store).map(\.id) == [theirCafe.id])
        #expect(try store.bowls().compactMap(\.startingKey).sorted()
            == ["bakery", "cafe", "dessert", "dinner", "fast-casual"])
        #expect(try store.restaurants().map(\.bowlID) == [theirCafe.id])
    }

    @Test func launch_runsTheCleanupOnceAfterTheStartingBowls() throws {
        let store = try SwiftDataStore.inMemory()
        // Launch creates a drinks bowl, so only a run after that creation can remove it.
        try store.add(DeletedBowlRecord(bowlID: UUID(), startingKey: "drinks", reason: .deleted, time: longAgo))
        let spy = SpyStore(store)

        _ = try launched(spy)

        #expect(spy.runs == 1)
        #expect(try store.bowls().count == 5)
        #expect(try !store.bowls().contains { $0.startingKey == "drinks" })
    }

    @Test func returnFromBackground_runsTheCleanup() async throws {
        let store = try SwiftDataStore.inMemory()
        let cleanup = try launched(store)
        let theirCafe = try secondDeviceCafe(arrivingIn: store)

        cleanup.scenePhaseChanged(to: .inactive)
        cleanup.scenePhaseChanged(to: .background)
        cleanup.scenePhaseChanged(to: .inactive)
        cleanup.scenePhaseChanged(to: .active)
        await cleanup.waitUntilIdle()

        #expect(try cafes(store).map(\.id) == [theirCafe.id])
    }

    @Test func onlyAReturnFromTheBackgroundOrASuccessfulDownloadRunsIt() async throws {
        let store = try SwiftDataStore.inMemory()
        let spy = SpyStore(store)
        let cleanup = try launched(spy)

        cleanup.scenePhaseChanged(to: .active)
        cleanup.scenePhaseChanged(to: .inactive)
        cleanup.scenePhaseChanged(to: .active)
        store.sendDownload(.started)
        store.sendDownload(.finished(succeeded: false))
        try secondDeviceCafe(arrivingIn: store)
        await cleanup.waitUntilIdle()

        #expect(spy.runs == 1)
        #expect(try cafes(store).count == 2)
    }

    @Test func twoTriggersDuringOneRun_causeOneMoreRun() async throws {
        let store = try SwiftDataStore.inMemory()
        let spy = SpyStore(store)
        let cleanup = try launched(spy)
        spy.runs = 0
        var theirCafe: BowlRecord?
        // Partway through the next run, after it has read the store, a copy arrives with two triggers.
        spy.duringNextRun = {
            theirCafe = try? secondDeviceCafe(arrivingIn: store)
            store.sendDownload(.finished(succeeded: true))
            store.sendDownload(.finished(succeeded: true))
        }

        cleanup.request()
        await cleanup.waitUntilIdle()

        #expect(spy.runs == 2)
        #expect(spy.mostRunsAtOnce == 1)
        #expect(try cafes(store).map(\.id) == [theirCafe?.id])
    }

    /// The same when the triggers are waiting on the main queue, as real download events are.
    @Test func triggersQueuedDuringARun_causeOneMoreRun() async throws {
        let store = try SwiftDataStore.inMemory()
        let spy = SpyStore(store)
        let cleanup = try launched(spy)
        spy.runs = 0
        spy.duringNextRun = {
            for _ in 0..<2 {
                DispatchQueue.main.async {
                    MainActor.assumeIsolated { store.sendDownload(.finished(succeeded: true)) }
                }
            }
        }

        cleanup.request()
        await cleanup.waitUntilIdle()
        // Let the queued events arrive, then finish whatever they asked for.
        await withCheckedContinuation { continuation in
            DispatchQueue.main.async { continuation.resume() }
        }
        await cleanup.waitUntilIdle()

        #expect(spy.runs == 2)
    }

    @Test func aFailedRunChangesNothingAndTheNextTriggerTriesAgain() async throws {
        let store = try SwiftDataStore.inMemory()
        let cleanup = try launched(store)
        let ours = try #require(try cafes(store).first)
        let theirCafe = try secondDeviceCafe(arrivingIn: store)
        let before = try store.bowls()

        store.failingRecordID = ours.id
        store.sendDownload(.finished(succeeded: true))
        await cleanup.waitUntilIdle()
        #expect(try store.bowls() == before)

        store.failingRecordID = nil
        store.sendDownload(.finished(succeeded: true))
        await cleanup.waitUntilIdle()
        #expect(try cafes(store).map(\.id) == [theirCafe.id])
    }

    @Test func onlyImportsAreDownloads() {
        let now = Date.now
        #expect(SwiftDataStore.downloadEvent(isImport: true, endDate: nil, succeeded: false) == .started)
        #expect(SwiftDataStore.downloadEvent(isImport: true, endDate: now, succeeded: true)
            == .finished(succeeded: true))
        #expect(SwiftDataStore.downloadEvent(isImport: true, endDate: now, succeeded: false)
            == .finished(succeeded: false))
        #expect(SwiftDataStore.downloadEvent(isImport: false, endDate: now, succeeded: true) == nil)
    }
}

/// Passes everything to a stand-in store, counting cleanup runs: each reads the bowls first and
/// applies its decisions last.
@MainActor
private final class SpyStore: Store {
    private let store: SwiftDataStore
    var runs = 0
    var mostRunsAtOnce = 0
    private var runsGoing = 0
    /// Called once, in the next run, after it has read everything and before it applies.
    var duringNextRun: (() -> Void)?

    init(_ store: SwiftDataStore) {
        self.store = store
    }

    func apply(_ cleanup: SyncCleanup.Decisions) throws {
        runs += 1
        runsGoing += 1
        defer { runsGoing -= 1 }
        mostRunsAtOnce = max(mostRunsAtOnce, runsGoing)
        let during = duringNextRun
        duringNextRun = nil
        during?()
        try store.apply(cleanup)
    }

    func apply(_ lookup: LookupRules.Decision) throws { try store.apply(lookup) }
    func bowls() throws -> [BowlRecord] { try store.bowls() }
    func restaurants() throws -> [RestaurantRecord] { try store.restaurants() }
    func deletedBowls() throws -> [DeletedBowlRecord] { try store.deletedBowls() }
    func save(_ bowl: BowlRecord) throws { try store.save(bowl) }
    func save(_ bowls: [BowlRecord]) throws { try store.save(bowls) }
    func save(_ restaurant: RestaurantRecord) throws { try store.save(restaurant) }
    func add(_ deletedBowl: DeletedBowlRecord) throws { try store.add(deletedBowl) }
    func setBowl(_ bowlID: UUID, forRestaurant restaurantID: UUID) throws {
        try store.setBowl(bowlID, forRestaurant: restaurantID)
    }
    func deleteBowl(id: UUID, time: Date) throws { try store.deleteBowl(id: id, time: time) }
    func deleteRestaurant(id: UUID) throws { try store.deleteRestaurant(id: id) }
    func observeDownloads(_ handler: @escaping @MainActor (DownloadEvent) -> Void) {
        store.observeDownloads(handler)
    }
}
