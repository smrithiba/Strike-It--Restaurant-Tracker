import Foundation
import StrikeItRules

/// An iCloud download starting or ending, as the store reports it.
enum DownloadEvent: Equatable, Sendable {
    case started
    /// `succeeded` is false if the download stopped on an error, so this device hasn't caught up.
    case finished(succeeded: Bool)
}

/// The only way the app reads and writes stored data (design.md A1).
/// The stand-in for tests is `SwiftDataStore.inMemory()`.
protocol Store {
    /// All bowls, in home-page order.
    func bowls() throws -> [BowlRecord]
    /// All restaurants, including any whose bowl is missing, newest added first.
    func restaurants() throws -> [RestaurantRecord]
    func deletedBowls() throws -> [DeletedBowlRecord]

    /// Adds the bowl, or updates the one with the same ID.
    func save(_ bowl: BowlRecord) throws
    /// The same for several bowls, saved together: all of them or none.
    func save(_ bowls: [BowlRecord]) throws
    /// Adds the restaurant, or updates the one with the same ID. Sets its bowl link to match `bowlID`.
    func save(_ restaurant: RestaurantRecord) throws
    func add(_ deletedBowl: DeletedBowlRecord) throws

    /// Sets the restaurant's bowl link and bowl ID together (A3). Changes nothing else.
    /// Does nothing if there is no such restaurant.
    func setBowl(_ bowlID: UUID, forRestaurant restaurantID: UUID) throws

    /// The user's delete: removes the bowl and every restaurant whose bowl ID is its ID, and adds a
    /// deleted-bowl record so other devices learn of it. Saved together: all of it or none.
    /// Does nothing if there is no such bowl. The sync cleanup's removals go through `apply`.
    func deleteBowl(id: UUID, time: Date) throws
    func deleteRestaurant(id: UUID) throws

    /// Applies what one lookup result decided, all of it or none. An update saves only the place ID
    /// and "not found" days, so it can't undo another change. Does nothing if there is no such
    /// restaurant, so a late lookup never brings back a deleted one.
    func apply(_ lookup: LookupRules.Decision) throws

    /// Applies one pass of the sync cleanup, saved together: all of it or none.
    func apply(_ cleanup: SyncCleanup.Decisions) throws

    /// Calls `handler` on every download event from now on, for as long as the store lives.
    func observeDownloads(_ handler: @escaping @MainActor (DownloadEvent) -> Void)
}

extension Store {
    /// The palette entry to save a new restaurant in `bowl` with, from the restaurants stored in
    /// it now (matchbook-display, "Picking a matchbook's color").
    func paletteEntry(forNewRestaurantIn bowl: BowlRecord) throws -> Int {
        // By bowl ID, not the link, which iCloud can leave empty (A3).
        let existing = try restaurants().filter { $0.bowlID == bowl.id }.map(\.paletteEntry)
        return MatchbookPalette.current.pickEntry(for: bowl, existing: existing)
    }
}
