#if DEBUG
import Foundation
import StrikeItRules
import Testing
@testable import strikeit

/// The tuning screen's model and the "not found" switch (tasks.md 2.6).
@MainActor
struct DebugTuningTests {
    private let details = PlaceDetails(coordinate: Coordinate(latitude: 1, longitude: 2))

    private func temporaryFile() -> DebugTuningFile {
        DebugTuningFile(url: URL.temporaryDirectory.appending(path: "tuning-\(UUID().uuidString).json"))
    }

    private func storage() throws -> DebugNotFoundStorage {
        let defaults = try #require(UserDefaults(suiteName: "test-\(UUID().uuidString)"))
        return DebugNotFoundStorage(defaults: defaults)
    }

    private func model(_ places: StandInPlaceService, file: DebugTuningFile) -> DebugTuningModel {
        DebugTuningModel(places: places, file: file, network: { "Wi-Fi" }, sleep: { _ in })
    }

    /// A file holding the IDs "0" to "49", each answered successfully.
    private func fiftyPlaces() throws -> (StandInPlaceService, DebugTuningFile) {
        let places = StandInPlaceService()
        let ids = (0..<50).map(String.init)
        for id in ids { places.lookups[id] = [.success(details)] }
        let file = temporaryFile()
        try file.write(DebugTuningFile.Contents(placeIDs: ids))
        return (places, file)
    }

    @Test func aRunCountsEveryThrottlingError() async throws {
        let (places, file) = try fiftyPlaces()
        places.lookups["3"] = [.throttled, .throttled, .success(details)]
        places.lookups["7"] = [.throttled, .success(details)]
        places.lookups["9"] = [.notFound]
        let model = model(places, file: file)

        await model.run(size: 50, atOnce: 5)

        let result = try #require(model.results.first)
        #expect(result.throttles == 3)
        #expect(result.failures == ["not found": 1])
        #expect(result.size == 50)
        #expect(result.atOnce == 5)
        #expect(result.network == "Wi-Fi")
        #expect(!result.interrupted)
        #expect(try file.read().results == model.results)
    }

    @Test func everyRunStartsColdAndAsksForTheWholeCollection() async throws {
        let (places, file) = try fiftyPlaces()
        places.lookups["9"] = [.notFound]
        let model = model(places, file: file)

        await model.run(size: 50, atOnce: 1)
        await model.run(size: 50, atOnce: 8)

        #expect(places.requests.count == 100)
    }

    @Test func aCollectionNeedsEnoughIDs() async throws {
        let (places, file) = try fiftyPlaces()
        let model = model(places, file: file)

        await model.run(size: 200, atOnce: 3)

        #expect(!model.canRun(size: 200))
        #expect(model.results.isEmpty)
        #expect(places.requests.isEmpty)
    }

    @Test func openingTheScreenStartsNothing() throws {
        let (places, file) = try fiftyPlaces()
        _ = model(places, file: file)

        #expect(places.requests.isEmpty)
    }

    @Test func collectingKeepsEachIDOnce() async throws {
        let places = StandInPlaceService()
        var found = details
        found.placeID = "a"
        var withoutID = details
        withoutID.placeID = nil
        let area = PlaceRegion(center: details.coordinate, latitudeSpan: 1, longitudeSpan: 1)
        places.searches["restaurants in New York"] = [
            .throttled, .success(PlaceSearchResults(places: [found, found, withoutID], area: area)),
        ]
        places.searches["restaurants in San Francisco"] = [
            .success(PlaceSearchResults(places: [found], area: area)),
        ]
        let file = temporaryFile()
        let model = model(places, file: file)

        await model.collectIDs()

        #expect(model.placeIDs == ["a"])
        #expect(try file.read().placeIDs == ["a"])
        // The unanswered searches that follow are failures, and three in a row stop it.
        #expect(places.requests.count == 6)
        #expect(model.message != nil)
    }

    /// The model is given no store, and its source and file type name none.
    @Test func aTuningRunCannotReachTheStore() throws {
        let app = URL(filePath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().appending(path: "strikeit")
        for path in ["FeatureModels/DebugTuningModel.swift", "Services/Places/DebugTuningFile.swift",
                     "Screens/DebugTuningScreen.swift",
                     "Services/Places/DebugLookupRecorder.swift"] {
            let source = try String(contentsOf: app.appending(path: path), encoding: .utf8)
            #expect(!source.contains(/\bStore\b|SwiftData|\.save\(\w/), "\(path)")
        }
    }

    @Test func switchedOnPlacesAreNotFoundWithoutAskingApple() async throws {
        let places = StandInPlaceService()
        places.lookups["gone"] = [.success(details)]
        places.lookups["here"] = [.success(details)]
        let storage = try storage()
        let service = DebugNotFoundPlaceService(base: places, storage: storage)
        let model = DebugNotFoundModel(storage: storage)

        model.set(true, for: "gone")

        #expect(await service.lookUp(placeID: "gone") == .notFound)
        #expect(await service.lookUp(placeID: "here") == .success(details))
        #expect(places.requests == [.lookUp("here")])

        model.set(false, for: "gone")
        #expect(await service.lookUp(placeID: "gone") == .success(details))
    }

    @Test func aSwitchedOnPlacesDayIsRecordedByTheAppsLookups() async throws {
        let store = try SwiftDataStore.inMemory()
        let added = Date(timeIntervalSince1970: 1_600_000_000)
        try store.save(RestaurantRecord(
            placeID: "gone", status: .wantToGo, bowlID: UUID(), paletteEntry: 0,
            addedAt: added, lastEditedAt: added))
        let storage = try storage()
        DebugNotFoundModel(storage: storage).set(true, for: "gone")
        let places = StandInPlaceService()
        let queue = LookupQueue(places: DebugNotFoundPlaceService(base: places, storage: storage))
        let lookups = PlaceLookups(store: store, queue: queue)

        lookups.lookUpNew()
        for _ in 0..<1000 where lookups.answerCount == 0 { await Task.yield() }

        #expect(try store.restaurants().first?.notFoundDays.count == 1)
        #expect(lookups.outcome(forPlaceID: "gone") == .notFound)
        #expect(places.requests.isEmpty)
    }

    @Test func theSwitchIsKeptAcrossLaunches() throws {
        let storage = try storage()
        DebugNotFoundModel(storage: storage).set(true, for: "gone")

        let relaunched = DebugNotFoundModel(storage: storage)
        #expect(relaunched.placeIDs == ["gone"])
        #expect(relaunched.rows(for: []).map(\.placeID) == ["gone"])

        relaunched.turnAllOff()
        #expect(storage.placeIDs.isEmpty)
    }
}
#endif
