import Foundation
import StrikeItRules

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

    /// Removes the bowl only. Its restaurants keep their bowl ID.
    func deleteBowl(id: UUID) throws
    func deleteRestaurant(id: UUID) throws

    /// Applies one pass of the sync cleanup, saved together: all of it or none.
    func apply(_ cleanup: SyncCleanup.Decisions) throws
}
