#if DEBUG
import Observation
import StrikeItRules

/// The "not found" switch screen's state (tasks.md 2.6).
@Observable
final class DebugNotFoundModel {
    private(set) var placeIDs: Set<String>
    private let storage: DebugNotFoundStorage

    init(storage: DebugNotFoundStorage = DebugNotFoundStorage()) {
        self.storage = storage
        placeIDs = storage.placeIDs
    }

    func set(_ on: Bool, for placeID: String) {
        if on { placeIDs.insert(placeID) } else { placeIDs.remove(placeID) }
        storage.placeIDs = placeIDs
    }

    func turnAllOff() {
        placeIDs = []
        storage.placeIDs = []
    }

    /// The saved restaurants' place IDs, each once, then any still switched on whose restaurant
    /// is gone, so it can be turned off.
    func rows(for restaurants: [RestaurantRecord]) -> [(placeID: String, notFoundDays: [String]?)] {
        var seen: Set<String> = []
        let saved = restaurants.filter { seen.insert($0.placeID).inserted }
            .map { (placeID: $0.placeID, notFoundDays: Optional($0.notFoundDays)) }
        return saved + placeIDs.subtracting(seen).sorted().map { (placeID: $0, notFoundDays: nil) }
    }
}
#endif
