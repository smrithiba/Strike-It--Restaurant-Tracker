import Foundation

/// The tie-break every sync merge ends with (storage-sync "Breaking ties in merges"): keep the
/// oldest copy, then the one with the lowest ID. "Oldest" is a bowl's created time or a
/// restaurant's added time.
public enum MergeTieBreak {
    /// Whether the first copy is kept over the second. IDs are compared as their `uuidString`,
    /// so every device gets the same answer.
    public static func prefers(_ id: UUID, createdAt: Date, over otherID: UUID, createdAt otherCreatedAt: Date) -> Bool {
        (createdAt, id.uuidString) < (otherCreatedAt, otherID.uuidString)
    }
}
