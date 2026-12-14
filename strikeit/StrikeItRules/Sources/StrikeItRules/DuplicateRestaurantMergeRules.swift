import Foundation

/// Step 4 of the sync cleanup (design.md "Sync cleanup"): merges the restaurants that share a
/// place ID. This only decides; the caller applies the decisions. Only the stored place ID is
/// compared, never alternate IDs.
public enum DuplicateRestaurantMergeRules {
    /// What step 4 decides. Nothing here depends on the order the records were given in.
    public struct MergeDecisions: Equatable, Sendable {
        /// Kept entries that take another entry's newer fields, as they should be saved. A kept
        /// entry that doesn't change isn't listed. Ordered by ID.
        public var updated: [RestaurantRecord] = []
        /// IDs of the entries to delete.
        public var deleted: Set<UUID> = []
    }

    /// Keeps the entry of each place that was added first (`MergeTieBreak`), and gives it every
    /// field except ID and added time from the most recently added or edited one.
    public static func merge(restaurants: [RestaurantRecord]) -> MergeDecisions {
        // An empty place ID is the stored default, not a place, so it matches nothing.
        let entriesByPlace = Dictionary(grouping: restaurants.filter { !$0.placeID.isEmpty }, by: \.placeID)

        var decisions = MergeDecisions()
        for entries in entriesByPlace.values where entries.count > 1 {
            let oldestFirst = entries.sorted {
                MergeTieBreak.prefers($0.id, createdAt: $0.addedAt, over: $1.id, createdAt: $1.addedAt)
            }
            let kept = oldestFirst[0]
            // Only a later change replaces the source, so the kept entry wins a tie, and after it
            // the next oldest.
            let source = oldestFirst.dropFirst().reduce(kept) { source, entry in
                changed(entry) > changed(source) ? entry : source
            }
            var merged = source
            merged.id = kept.id
            merged.addedAt = kept.addedAt
            if merged != kept {
                decisions.updated.append(merged)
            }
            decisions.deleted.formUnion(oldestFirst.dropFirst().map(\.id))
        }
        decisions.updated.sort { $0.id.uuidString < $1.id.uuidString }
        return decisions
    }

    /// The later of the entry's added and last-edited times.
    private static func changed(_ restaurant: RestaurantRecord) -> Date {
        max(restaurant.addedAt, restaurant.lastEditedAt)
    }
}
