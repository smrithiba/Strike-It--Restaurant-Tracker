import Foundation

/// Step 2 of the sync cleanup (design.md "Sync cleanup"): merges the copies of each starting bowl.
/// This only decides; the caller applies the decisions. Copies are matched by starting key, never
/// by name, so bowls the user creates are never merged.
public enum StartingBowlMergeRules {
    /// What step 2 decides. Nothing here depends on the order the records were given in.
    public struct MergeDecisions: Equatable, Sendable {
        /// For each starting key with more than one bowl, the ID of the copy to keep. The kept
        /// bowl itself doesn't change.
        public var kept: [String: UUID] = [:]
        /// Restaurants to move, already pointing at the kept copy; nothing else about them
        /// changes. Ordered by ID.
        public var moved: [RestaurantRecord] = []
        /// IDs of the copies to remove.
        public var removed: Set<UUID> = []
        /// One merged record for each removed copy. Ordered by bowl ID.
        public var mergedRecords: [DeletedBowlRecord] = []
    }

    /// Keeps the most recently renamed copy of each starting bowl, ties broken by `MergeTieBreak`.
    ///
    /// `bowls` is what is left after step 1. `time` goes on the merged records.
    public static func merge(bowls: [BowlRecord], restaurants: [RestaurantRecord], time: Date) -> MergeDecisions {
        let copiesByKey = Dictionary(grouping: bowls.filter { $0.startingKey != nil }, by: { $0.startingKey! })

        var decisions = MergeDecisions()
        var keptIDForRemovedID: [UUID: UUID] = [:]
        for (key, copies) in copiesByKey where copies.count > 1 {
            guard let kept = copies.min(by: isKept(_:over:)) else { continue }
            decisions.kept[key] = kept.id
            for copy in copies where copy.id != kept.id {
                keptIDForRemovedID[copy.id] = kept.id
                decisions.removed.insert(copy.id)
                decisions.mergedRecords.append(
                    DeletedBowlRecord(bowlID: copy.id, startingKey: key, reason: .merged, time: time))
            }
        }

        decisions.moved = restaurants.compactMap { restaurant in
            guard let target = restaurant.bowlID.flatMap({ keptIDForRemovedID[$0] }) else { return nil }
            var moved = restaurant
            moved.bowlID = target
            return moved
        }
        .sorted { $0.id.uuidString < $1.id.uuidString }
        decisions.mergedRecords.sort { $0.bowlID.uuidString < $1.bowlID.uuidString }
        return decisions
    }

    /// Whether `bowl` is kept over `other`: the later rename wins, and any rename beats none.
    private static func isKept(_ bowl: BowlRecord, over other: BowlRecord) -> Bool {
        let renamed = bowl.lastRenamedAt ?? .distantPast
        let otherRenamed = other.lastRenamedAt ?? .distantPast
        if renamed != otherRenamed { return renamed > otherRenamed }
        return MergeTieBreak.prefers(bowl.id, createdAt: bowl.createdAt, over: other.id, createdAt: other.createdAt)
    }
}
