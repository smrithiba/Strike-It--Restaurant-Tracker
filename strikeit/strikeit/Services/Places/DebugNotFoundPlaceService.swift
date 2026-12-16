#if DEBUG
import Foundation

/// The place IDs the "not found" switch is on for (tasks.md 2.6, for check 2.8). Kept on this
/// phone only, across launches, until turned off.
struct DebugNotFoundStorage {
    private static let key = "debugNotFoundPlaceIDs"
    private let defaults: UserDefaults

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
    }

    var placeIDs: Set<String> {
        get { Set(defaults.stringArray(forKey: Self.key) ?? []) }
        nonmutating set { defaults.set(newValue.sorted(), forKey: Self.key) }
    }
}

/// Wraps the app's place service: a switched-on place ID answers a definite "not found" without
/// asking Apple, so it goes through the normal rules. Everything else passes through.
final class DebugNotFoundPlaceService: PlaceService {
    private let base: any PlaceService
    private let storage: DebugNotFoundStorage

    init(base: any PlaceService, storage: DebugNotFoundStorage = DebugNotFoundStorage()) {
        self.base = base
        self.storage = storage
    }

    func lookUp(placeID: String) async -> PlaceResult<PlaceDetails> {
        if storage.placeIDs.contains(placeID) { return .notFound }
        return await base.lookUp(placeID: placeID)
    }

    func suggestions(
        for text: String, scope: PlaceSearchScope, near: PlaceRegion?
    ) async -> PlaceResult<[PlaceSuggestion]> {
        await base.suggestions(for: text, scope: scope, near: near)
    }

    func search(
        for text: String, scope: PlaceSearchScope, near: PlaceRegion?
    ) async -> PlaceResult<PlaceSearchResults> {
        await base.search(for: text, scope: scope, near: near)
    }

    func routeDistance(
        from start: Coordinate, to end: Coordinate, by mode: TravelMode
    ) async -> PlaceResult<Double> {
        await base.routeDistance(from: start, to: end, by: mode)
    }
}
#endif
