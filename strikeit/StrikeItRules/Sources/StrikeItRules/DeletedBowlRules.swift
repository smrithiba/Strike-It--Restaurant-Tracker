import Foundation

/// Steps 1 and 3 of the sync cleanup (design.md "Sync cleanup"). These only decide; the caller
/// applies the decisions. Bowls are matched by ID or starting key, never by name, and nothing is
/// deleted because time passed.
public enum DeletedBowlRules {
    /// Step 1: the IDs of the bowls to remove. A bowl goes if its ID has a deleted record, or if
    /// it is a starting bowl whose key has one. Merged records never remove a bowl.
    public static func bowlsToRemove(_ bowls: [BowlRecord], deletedBowls: [DeletedBowlRecord]) -> Set<UUID> {
        let deleted = deletedBowls.filter { $0.reason == .deleted }
        let ids = Set(deleted.map(\.bowlID))
        let keys = Set(deleted.compactMap(\.startingKey))
        return Set(bowls
            .filter { bowl in ids.contains(bowl.id) || bowl.startingKey.map(keys.contains) == true }
            .map(\.id))
    }

    /// What step 3 decides about the restaurants whose bowl isn't present.
    public struct MissingBowlDecisions: Equatable, Sendable {
        /// Restaurants to move, already pointing at their new bowl; nothing else about them changes.
        public var moved: [RestaurantRecord] = []
        /// IDs of the restaurants to delete.
        public var deleted: Set<UUID> = []
        /// IDs of the restaurants that stay stored but hidden, until their bowl arrives.
        /// Screens and fill levels leave these out.
        public var hidden: Set<UUID> = []
    }

    /// Step 3: settles every restaurant whose bowl isn't present.
    ///
    /// `removedByStep1` is what `bowlsToRemove` returned earlier in the same pass; those bowls'
    /// restaurants are deleted. It is needed because a starting bowl removed by its key has no
    /// record under its own ID: once it's gone, nothing else says it was deleted. A bowl step 1
    /// would remove is treated the same if it is still in `bowls`.
    public static func settleMissingBowls(
        restaurants: [RestaurantRecord],
        bowls: [BowlRecord],
        deletedBowls: [DeletedBowlRecord],
        removedByStep1: Set<UUID>
    ) -> MissingBowlDecisions {
        let removed = removedByStep1.union(bowlsToRemove(bowls, deletedBowls: deletedBowls))
        let present = bowls.filter { !removed.contains($0.id) }
        let presentIDs = Set(present.map(\.id))
        // Step 2 has merged the copies, so each starting key has at most one bowl.
        let bowlIDForKey = Dictionary(
            present.compactMap { bowl in bowl.startingKey.map { ($0, bowl.id) } },
            uniquingKeysWith: { first, _ in first })

        let deletedRecords = deletedBowls.filter { $0.reason == .deleted }
        let deletedIDs = Set(deletedRecords.map(\.bowlID))
        let deletedKeys = Set(deletedRecords.compactMap(\.startingKey))
        let mergedKeyForID = Dictionary(
            deletedBowls
                .filter { $0.reason == .merged }
                .compactMap { record in record.startingKey.map { (record.bowlID, $0) } },
            uniquingKeysWith: { first, _ in first })

        var decisions = MissingBowlDecisions()
        for restaurant in restaurants {
            guard let bowlID = restaurant.bowlID else {
                decisions.hidden.insert(restaurant.id)
                continue
            }
            if presentIDs.contains(bowlID) { continue }

            let mergedKey = mergedKeyForID[bowlID]
            if removed.contains(bowlID) || deletedIDs.contains(bowlID) || mergedKey.map(deletedKeys.contains) == true {
                decisions.deleted.insert(restaurant.id)
            } else if let target = mergedKey.flatMap({ bowlIDForKey[$0] }) {
                var moved = restaurant
                moved.bowlID = target
                decisions.moved.append(moved)
            } else {
                decisions.hidden.insert(restaurant.id)
            }
        }
        return decisions
    }
}
