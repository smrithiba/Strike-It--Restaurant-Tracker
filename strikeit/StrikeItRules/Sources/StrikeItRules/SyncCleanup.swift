import Foundation

/// The whole sync cleanup: steps 1 to 4 of design.md "Sync cleanup", in that order, each seeing
/// the result of the one before. This only decides; the store applies the decisions together.
public enum SyncCleanup {
    /// What one pass changes. Nothing here depends on the order the records were given in, and
    /// only records that change are listed.
    public struct Decisions: Equatable, Sendable {
        /// IDs of the bowls to remove, whether deleted or merged away.
        public var removedBowls: Set<UUID> = []
        /// Kept starting bowls to save with newer fields. Ordered by ID.
        public var updatedBowls: [BowlRecord] = []
        /// Restaurants to save: moved, merged or both. Ordered by ID.
        public var updatedRestaurants: [RestaurantRecord] = []
        /// IDs of the restaurants to delete.
        public var deletedRestaurants: Set<UUID> = []
        /// Those of `deletedRestaurants` that were merged into another entry for the same place.
        public var mergedRestaurants: Set<UUID> = []
        /// Merged records to add, one for each bowl copy merged away. Ordered by bowl ID.
        public var mergedRecords: [DeletedBowlRecord] = []
    }

    /// `time` goes on the merged records.
    public static func decide(
        bowls: [BowlRecord], restaurants: [RestaurantRecord], deletedBowls: [DeletedBowlRecord], time: Date
    ) -> Decisions {
        // 1. Remove deleted bowls.
        let removedByStep1 = DeletedBowlRules.bowlsToRemove(bowls, deletedBowls: deletedBowls)
        var remainingBowls = bowls.filter { !removedByStep1.contains($0.id) }

        // 2. Merge starting-bowl copies.
        let bowlMerge = StartingBowlMergeRules.merge(bowls: remainingBowls, restaurants: restaurants, time: time)
        remainingBowls = replacing(remainingBowls.filter { !bowlMerge.removed.contains($0.id) }, with: bowlMerge.updated)
        var remaining = replacing(restaurants, with: bowlMerge.moved)

        // 3. Settle restaurants whose bowl is missing.
        let missing = DeletedBowlRules.settleMissingBowls(
            restaurants: remaining, bowls: remainingBowls,
            deletedBowls: deletedBowls + bowlMerge.mergedRecords, removedByStep1: removedByStep1)
        remaining = replacing(remaining.filter { !missing.deleted.contains($0.id) }, with: missing.moved)

        // 4. Merge duplicate restaurants. One still hidden waits until its bowl arrives: the kept
        // entry could otherwise take a bowl that turns out to be deleted, and be deleted with it.
        let duplicates = DuplicateRestaurantMergeRules.merge(
            restaurants: remaining.filter { !missing.hidden.contains($0.id) })
        remaining = replacing(remaining.filter { !duplicates.deleted.contains($0.id) }, with: duplicates.updated)

        let before = Dictionary(restaurants.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return Decisions(
            removedBowls: removedByStep1.union(bowlMerge.removed),
            updatedBowls: bowlMerge.updated,
            updatedRestaurants: remaining
                .filter { before[$0.id] != $0 }
                .sorted { $0.id.uuidString < $1.id.uuidString },
            deletedRestaurants: missing.deleted.union(duplicates.deleted),
            mergedRestaurants: duplicates.deleted,
            mergedRecords: bowlMerge.mergedRecords)
    }

    /// `records`, with each one that has a newer version in `changes` swapped for it.
    private static func replacing<Record: Identifiable>(_ records: [Record], with changes: [Record]) -> [Record] {
        let byID = Dictionary(changes.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return records.map { byID[$0.id] ?? $0 }
    }
}
