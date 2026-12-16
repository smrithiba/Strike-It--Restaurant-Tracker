#if DEBUG
import Foundation
import Testing
@testable import strikeit

/// The place service (tasks.md 2.1): how Apple's errors are sorted, and what the stand-in can answer.
/// Nothing here calls Apple Maps.
@MainActor
struct PlaceServiceTests {
    private typealias Outcome = PlaceResult<Bool>

    /// Apple Maps' error domain and codes, written out so only the service imports MapKit.
    private func appleError(_ code: Int, causedBy cause: NSError? = nil) -> NSError {
        NSError(domain: "MKErrorDomain", code: code, userInfo: cause.map { [NSUnderlyingErrorKey: $0] })
    }

    private func sorted(_ error: NSError, of request: MapKitPlaceService.Request = .place) -> Outcome {
        MapKitPlaceService.failure(error, of: request)
    }

    @Test func applesErrors_areSortedByKind() {
        #expect(sorted(appleError(4)) == .notFound)
        #expect(sorted(appleError(3)) == .throttled)
        #expect(sorted(appleError(2)) == .serverError)
        #expect(sorted(appleError(1)) == .otherFailure)
        #expect(sorted(appleError(6)) == .otherFailure)
        #expect(sorted(appleError(99)) == .otherFailure)
        #expect(sorted(appleError(-1)) == .otherFailure)
    }

    @Test func notFound_meansTheKindOfThingAskedFor() {
        #expect(sorted(appleError(5), of: .route) == .notFound)
        #expect(sorted(appleError(5), of: .place) == .otherFailure)
        #expect(sorted(appleError(4), of: .route) == .otherFailure)
    }

    @Test(arguments: [
        NSURLErrorNotConnectedToInternet, NSURLErrorNetworkConnectionLost,
        NSURLErrorDataNotAllowed, NSURLErrorInternationalRoamingOff,
    ])
    func offline_isNoConnection_evenInsideApplesError(code: Int) {
        let offline = NSError(domain: NSURLErrorDomain, code: code)

        #expect(sorted(offline) == .noConnection)
        #expect(sorted(appleError(2, causedBy: offline)) == .noConnection)
        #expect(sorted(appleError(4, causedBy: offline)) == .noConnection)
    }

    @Test func unrecognisedErrors_areNeverNotFound() {
        #expect(sorted(NSError(domain: NSURLErrorDomain, code: NSURLErrorTimedOut)) == .otherFailure)
        #expect(sorted(NSError(domain: "SomethingElse", code: 4)) == .otherFailure)
    }

    @Test func standIn_givesEveryOutcomeForAnID() async {
        let places = StandInPlaceService()
        let moved = PlaceDetails(
            placeID: "new", alternateIDs: ["old"], coordinate: Coordinate(latitude: 1, longitude: 2))
        let answers: [PlaceResult<PlaceDetails>] = [
            .success(moved), .notFound, .throttled, .serverError, .noConnection, .otherFailure,
        ]
        places.lookups["old"] = answers

        for answer in answers {
            #expect(await places.lookUp(placeID: "old") == answer)
        }
    }

    @Test func standIn_repeatsTheLastAnswer_andFailsWhatIsNotSetUp() async {
        let places = StandInPlaceService()
        places.lookups["gone"] = [.throttled, .notFound]

        #expect(await places.lookUp(placeID: "gone") == .throttled)
        #expect(await places.lookUp(placeID: "gone") == .notFound)
        #expect(await places.lookUp(placeID: "gone") == .notFound)
        #expect(await places.lookUp(placeID: "unknown") == .otherFailure)
        #expect(places.requests == [.lookUp("gone"), .lookUp("gone"), .lookUp("gone"), .lookUp("unknown")])
    }

    @Test func standIn_answersSearchesSuggestionsAndRoutes() async {
        let places = StandInPlaceService()
        let start = Coordinate(latitude: 0, longitude: 0)
        let end = Coordinate(latitude: 0.01, longitude: 0)
        let noID = PlaceDetails(placeID: nil, coordinate: end)
        let results = PlaceSearchResults(
            places: [noID], area: PlaceRegion(center: end, latitudeSpan: 0.2, longitudeSpan: 0.3))
        places.searches["city"] = [.success(results)]
        places.suggestionAnswers["ci"] = [.success([PlaceSuggestion(title: "City", subtitle: "")])]
        places.routes[.init(start: start, end: end, mode: .walking)] = [.notFound]
        places.routes[.init(start: start, end: end, mode: .driving)] = [.success(1500)]

        #expect(await places.search(for: "city", scope: .anything, near: nil) == .success(results))
        #expect(noID.hasPlaceID == false)
        #expect(await places.suggestions(for: "ci", scope: .foodAndDrink, near: nil)
            == .success([PlaceSuggestion(title: "City", subtitle: "")]))
        #expect(await places.routeDistance(from: start, to: end, by: .walking) == .notFound)
        #expect(await places.routeDistance(from: start, to: end, by: .driving) == .success(1500))
    }
}
#endif
