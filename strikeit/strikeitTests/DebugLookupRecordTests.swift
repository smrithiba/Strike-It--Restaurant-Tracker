#if DEBUG
import Foundation
import MapKit
import Testing
@testable import strikeit

/// What the tuning screen keeps of Apple's answers, and the slow recheck (tasks.md 2.6c).
@MainActor
struct DebugLookupRecordTests {
    /// Answers from a script, as the MapKit service would note them, on a clock it moves itself.
    private final class ScriptedPlaces: PlaceService {
        struct Answer {
            var result: PlaceResult<PlaceDetails>
            var milliseconds = 0
            var error: (any Error)?
            var unreadableID = false
        }

        var answers: [String: [Answer]] = [:]
        var time = ContinuousClock.now
        /// Every lookup and every wait, in order.
        var events: [String] = []

        func lookUp(placeID: String) async -> PlaceResult<PlaceDetails> {
            events.append(placeID)
            guard let answer = answers[placeID]?.first else { return .success(details) }
            if answers[placeID]!.count > 1 { answers[placeID]!.removeFirst() }
            time += .milliseconds(answer.milliseconds)
            if let error = answer.error { DebugLookupNote.current?.error = DebugAppleError(error) }
            if answer.unreadableID { DebugLookupNote.current?.unreadableID = true }
            return answer.result
        }

        func suggestions(
            for text: String, scope: PlaceSearchScope, near: PlaceRegion?
        ) async -> PlaceResult<[PlaceSuggestion]> { .otherFailure }

        func search(
            for text: String, scope: PlaceSearchScope, near: PlaceRegion?
        ) async -> PlaceResult<PlaceSearchResults> { .otherFailure }

        func routeDistance(
            from start: Coordinate, to end: Coordinate, by mode: TravelMode
        ) async -> PlaceResult<Double> { .otherFailure }
    }

    private static let details = PlaceDetails(coordinate: Coordinate(latitude: 1, longitude: 2))

    private static let notFound = NSError(
        domain: MKErrorDomain, code: Int(MKError.Code.placemarkNotFound.rawValue),
        userInfo: [
            "MKErrorGEOError": -3, "description": "text that isn't kept",
            NSUnderlyingErrorKey: NSError(domain: "GEOErrorDomain", code: -3),
        ])

    private func fiftyIDs() throws -> DebugTuningFile {
        let file = DebugTuningFile(
            url: URL.temporaryDirectory.appending(path: "tuning-\(UUID().uuidString).json"))
        try file.write(DebugTuningFile.Contents(placeIDs: (0..<50).map(String.init)))
        return file
    }

    private func model(_ places: ScriptedPlaces, file: DebugTuningFile) -> DebugTuningModel {
        DebugTuningModel(
            places: places, file: file, network: { "Wi-Fi" }, instant: { places.time },
            sleep: { places.events.append("wait \($0.components.seconds) s") })
    }

    @Test func anErrorKeepsItsUnderlyingError() {
        let error = DebugAppleError(Self.notFound)

        #expect(error.domain == MKErrorDomain)
        #expect(error.underlying.map(\.domain) == ["GEOErrorDomain"])
        #expect(error.numbers == ["MKErrorGEOError": -3])
        #expect(error.text == "MKErrorDomain 4, placemarkNotFound [MKErrorGEOError -3] "
            + "(underlying: GEOErrorDomain -3)")
    }

    @Test func timesAreGroupedByOutcome() {
        func request(_ outcome: String, _ seconds: Double) -> DebugLookupRequest {
            DebugLookupRequest(
                placeID: "a", outcome: outcome, date: .now, seconds: seconds, error: nil,
                unreadableID: false)
        }

        let times = DebugOutcomeTimes.of([
            request("success", 3), request("success", 1), request("success", 9),
            request("not found", 4), request("not found", 2),
        ])

        #expect(times == [
            DebugOutcomeTimes(outcome: "not found", count: 2, median: 3, longest: 4),
            DebugOutcomeTimes(outcome: "success", count: 3, median: 3, longest: 9),
        ])
    }

    @Test func aRunKeepsEveryRequestAndHowEachLookupEnded() async throws {
        let places = ScriptedPlaces()
        places.answers["3"] = [
            .init(result: .throttled, milliseconds: 40), .init(result: .success(Self.details), milliseconds: 100),
        ]
        places.answers["7"] = [.init(result: .notFound, milliseconds: 2, error: Self.notFound)]
        places.answers["9"] = [.init(result: .otherFailure, unreadableID: true)]
        let file = try fiftyIDs()
        let model = model(places, file: file)

        await model.run(size: 50, atOnce: 1)

        let result = try #require(model.results.first)
        #expect(result.failedIDs == ["not found": ["7"], "other failure": ["9"]])
        #expect(result.requestTimes?.map(\.count).reduce(0, +) == 51)
        #expect(result.requests?.map(\.outcome).sorted() == ["not found", "other failure", "throttled"])
        let throttled = try #require(result.requestTimes?.first { $0.outcome == "throttled" })
        #expect(abs(throttled.longest - 0.04) < 0.000_001)
        let text = model.text(at: 0)
        #expect(text.contains("1 × not found: MKErrorDomain 4, placemarkNotFound"))
        #expect(text.contains("1 × other failure: place ID unreadable, Apple not asked"))
        #expect(text.contains("1 × throttled: no error from Apple"))
        #expect(text.contains("throttled 1 (median 40.0 ms, longest 40.0 ms)"))
        #expect(model.failedIDsText.contains("not found (1): 7"))
        #expect(!model.resultsText.contains("not found (1): 7"))
        #expect(try file.read().results == model.results)
    }

    @Test func countsIDsAlsoNotFoundInTheLastRunOfTheSameSize() async throws {
        let places = ScriptedPlaces()
        let gone = ScriptedPlaces.Answer(result: .notFound)
        let found = ScriptedPlaces.Answer(result: .success(Self.details))
        places.answers["1"] = [gone]
        places.answers["2"] = [gone, found]
        places.answers["3"] = [found, gone]
        places.answers["4"] = [found, gone]
        let model = model(places, file: try fiftyIDs())

        await model.run(size: 50, atOnce: 1)
        await model.run(size: 50, atOnce: 8)

        #expect(!model.text(at: 0).contains("previous"))
        #expect(model.text(at: 1).contains("also not found in the previous 50 run: 1 of 3"))
    }

    @Test func aRecheckAsksOneAtATimeWithAGap() async throws {
        let places = ScriptedPlaces()
        places.answers["1"] = [.init(result: .notFound), .init(result: .success(Self.details))]
        places.answers["2"] = [.init(result: .notFound, error: Self.notFound)]
        places.answers["5"] = [.init(result: .otherFailure)]
        let file = try fiftyIDs()
        let model = model(places, file: file)
        #expect(!model.canRecheck)
        await model.run(size: 50, atOnce: 1)
        places.events = []

        await model.recheck()

        #expect(places.events == ["1", "wait 1 s", "2"])
        let recheck = try #require(model.results.last)
        #expect(recheck.recheckOf == model.results.first?.date)
        #expect(recheck.requests?.map(\.outcome) == ["success", "not found"])
        #expect(recheck.requests?.last?.error == DebugAppleError(Self.notFound))
        #expect(model.text(at: 1).contains("recheck of the "))
        #expect(model.failedIDsText.contains("success (1): 1"))
        // Still the last run's IDs, not the recheck's.
        #expect(model.recheckIDs == ["1", "2"])
        #expect(try file.read().results == model.results)
    }

    @Test func aFileFromBeforeTheErrorDetailsStillLoads() throws {
        let file = try fiftyIDs()
        let old = """
            {"placeIDs":["a","b"],"results":[{"date":0,"size":200,"atOnce":3,"seconds":0.3,\
            "throttles":0,"failures":{"not found":104},"network":"Wi-Fi","interrupted":false}]}
            """
        try Data(old.utf8).write(to: file.url)

        let model = model(ScriptedPlaces(), file: file)

        #expect(model.message == nil)
        #expect(model.placeIDs == ["a", "b"])
        #expect(model.results.first?.failures == ["not found": 104])
        #expect(model.results.first?.requests == nil)
        #expect(!model.canRecheck)
        #expect(model.resultsText.contains("104 not found"))
        #expect(model.failedIDsText.isEmpty)
    }
}
#endif
