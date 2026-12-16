#if DEBUG
import Foundation

/// The place service's stand-in for tests (design.md D2). It answers only what it is told to.
///
/// Each key holds the answers to give in turn; the last one repeats. So
/// `lookups["a"] = [.throttled, .success(details)]` is throttled once, then succeeds.
/// Anything not set up answers `otherFailure`, which never counts against a restaurant.
final class StandInPlaceService: PlaceService {
    nonisolated struct Route: Hashable {
        var start: Coordinate
        var end: Coordinate
        var mode: TravelMode
    }

    nonisolated enum Request: Equatable {
        case lookUp(String)
        case suggestions(String, PlaceSearchScope, near: PlaceRegion?)
        case search(String, PlaceSearchScope, near: PlaceRegion?)
        case route(Route)
    }

    var lookups: [String: [PlaceResult<PlaceDetails>]] = [:]
    var suggestionAnswers: [String: [PlaceResult<[PlaceSuggestion]>]] = [:]
    var searches: [String: [PlaceResult<PlaceSearchResults>]] = [:]
    var routes: [Route: [PlaceResult<Double>]] = [:]
    /// The answer for a place ID with none set up.
    var unsetLookup = PlaceResult<PlaceDetails>.otherFailure
    /// Every request made, in order.
    private(set) var requests: [Request] = []

    func lookUp(placeID: String) async -> PlaceResult<PlaceDetails> {
        requests.append(.lookUp(placeID))
        return lookups[placeID] == nil ? unsetLookup : Self.next(&lookups, placeID)
    }

    func suggestions(
        for text: String, scope: PlaceSearchScope, near: PlaceRegion?
    ) async -> PlaceResult<[PlaceSuggestion]> {
        requests.append(.suggestions(text, scope, near: near))
        return Self.next(&suggestionAnswers, text)
    }

    func search(
        for text: String, scope: PlaceSearchScope, near: PlaceRegion?
    ) async -> PlaceResult<PlaceSearchResults> {
        requests.append(.search(text, scope, near: near))
        return Self.next(&searches, text)
    }

    func routeDistance(
        from start: Coordinate, to end: Coordinate, by mode: TravelMode
    ) async -> PlaceResult<Double> {
        let route = Route(start: start, end: end, mode: mode)
        requests.append(.route(route))
        return Self.next(&routes, route)
    }

    private static func next<Key, Value>(
        _ answers: inout [Key: [PlaceResult<Value>]], _ key: Key
    ) -> PlaceResult<Value> {
        guard let queued = answers[key], let first = queued.first else { return .otherFailure }
        if queued.count > 1 { answers[key]?.removeFirst() }
        return first
    }
}
#endif
