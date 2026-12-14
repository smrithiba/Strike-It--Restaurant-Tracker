import Foundation

/// Step 2 of the sync cleanup (design.md "Sync cleanup"): merges the copies of each starting bowl.
/// This only decides; the caller applies the decisions. Copies are matched by starting key, never
/// by name, so bowls the user creates are never merged.
public enum StartingBowlMergeRules {
    /// What step 2 decides. Nothing here depends on the order the records were given in.
    public struct MergeDecisions: Equatable, Sendable {
        /// For each starting key with more than one bowl, the ID of the copy to keep.
        public var kept: [String: UUID] = [:]
        /// Kept copies that take another copy's newer fields, as they should be saved. A kept copy
        /// that doesn't change isn't listed, so a device never rewrites it for nothing. Ordered by ID.
        public var updated: [BowlRecord] = []
        /// Restaurants to move, already pointing at the kept copy; nothing else about them
        /// changes. Ordered by ID.
        public var moved: [RestaurantRecord] = []
        /// IDs of the copies to remove.
        public var removed: Set<UUID> = []
        /// One merged record for each removed copy. Ordered by bowl ID.
        public var mergedRecords: [DeletedBowlRecord] = []
    }

    /// Keeps the copy of each starting bowl that was created first (`MergeTieBreak`), and gives it
    /// every field except ID and created time from the most recently renamed copy.
    ///
    /// `bowls` is what is left after step 1. `time` goes on the merged records.
    public static func merge(bowls: [BowlRecord], restaurants: [RestaurantRecord], time: Date) -> MergeDecisions {
        let copiesByKey = Dictionary(grouping: bowls.filter { $0.startingKey != nil }, by: { $0.startingKey! })

        var decisions = MergeDecisions()
        var keptIDForRemovedID: [UUID: UUID] = [:]
        for (key, copies) in copiesByKey where copies.count > 1 {
            let oldestFirst = copies.sorted(by: isOlder(_:than:))
            let kept = oldestFirst[0]
            decisions.kept[key] = kept.id
            // Only a later rename replaces the source, so the kept copy wins a tie, and after it
            // the next oldest. No rename at all counts as the earliest.
            let source = oldestFirst.dropFirst().reduce(kept) { source, copy in
                renamed(copy) > renamed(source) ? copy : source
            }
            var merged = source
            merged.id = kept.id
            merged.createdAt = kept.createdAt
            if merged != kept {
                decisions.updated.append(merged)
            }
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
        decisions.updated.sort { $0.id.uuidString < $1.id.uuidString }
        decisions.mergedRecords.sort { $0.bowlID.uuidString < $1.bowlID.uuidString }
        return decisions
    }

    private static func isOlder(_ bowl: BowlRecord, than other: BowlRecord) -> Bool {
        MergeTieBreak.prefers(bowl.id, createdAt: bowl.createdAt, over: other.id, createdAt: other.createdAt)
    }

    private static func renamed(_ bowl: BowlRecord) -> Date {
        bowl.lastRenamedAt ?? .distantPast
    }
}
