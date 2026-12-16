#if DEBUG
/// Counts Apple's throttling errors as they come back, before the lookup queue handles them,
/// so the queue needn't change (tasks.md 2.6).
final class DebugThrottleCounter: PlaceService {
    private let base: any PlaceService
    private(set) var throttles = 0

    init(base: any PlaceService) {
        self.base = base
    }

    func lookUp(placeID: String) async -> PlaceResult<PlaceDetails> {
        counted(await base.lookUp(placeID: placeID))
    }

    func suggestions(
        for text: String, scope: PlaceSearchScope, near: PlaceRegion?
    ) async -> PlaceResult<[PlaceSuggestion]> {
        counted(await base.suggestions(for: text, scope: scope, near: near))
    }

    func search(
        for text: String, scope: PlaceSearchScope, near: PlaceRegion?
    ) async -> PlaceResult<PlaceSearchResults> {
        counted(await base.search(for: text, scope: scope, near: near))
    }

    func routeDistance(
        from start: Coordinate, to end: Coordinate, by mode: TravelMode
    ) async -> PlaceResult<Double> {
        counted(await base.routeDistance(from: start, to: end, by: mode))
    }

    private func counted<Value>(_ result: PlaceResult<Value>) -> PlaceResult<Value> {
        if case .throttled = result { throttles += 1 }
        return result
    }
}
#endif
