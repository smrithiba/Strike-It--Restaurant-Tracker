import CoreData
import Foundation
import StrikeItRules
import SwiftData

/// The store on SwiftData, synced through the user's private iCloud (design.md D5).
final class SwiftDataStore: Store {
    static let cloudContainerIdentifier = "iCloud.smrithiba.strikeit"

    private static let schema = Schema([StoredRestaurant.self, StoredBowl.self, StoredDeletedBowl.self])

    private let container: ModelContainer
    private let downloads: Downloads
    #if DEBUG
    /// For tests: writing or removing the record with this ID throws `InjectedFailure`. A
    /// deleted-bowl record goes by its bowl's ID.
    var failingRecordID: UUID?
    /// For tests: every save throws `InjectedFailure`, after all its changes have been made.
    var failsSaving = false
    struct InjectedFailure: Error {}
    #endif
    private var context: ModelContext { container.mainContext }

    private init(configuration: ModelConfiguration) throws {
        // Listening starts before the container does, so no early download is missed.
        downloads = Downloads(listeningToICloud: configuration.cloudKitContainerIdentifier != nil)
        container = try ModelContainer(for: Self.schema, configurations: [configuration])
        context.autosaveEnabled = false
    }

    /// How the app's real store is set up. Separate so a test can check it without opening a store
    /// that could reach iCloud.
    static var cloudKitConfiguration: ModelConfiguration {
        ModelConfiguration(schema: schema, cloudKitDatabase: .private(cloudContainerIdentifier))
    }

    /// The app's real store. Without iCloud, the data stays on the phone.
    static func cloudKit() throws -> SwiftDataStore {
        try SwiftDataStore(configuration: cloudKitConfiguration)
    }

    /// The stand-in for tests: nothing on disk, nothing synced.
    static func inMemory() throws -> SwiftDataStore {
        try SwiftDataStore(configuration: ModelConfiguration(
            schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none))
    }

    #if DEBUG
    /// A file on the phone that doesn't sync, for tests that read back what another store wrote.
    static func localFile(url: URL) throws -> SwiftDataStore {
        try SwiftDataStore(configuration: ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none))
    }
    #endif

    // MARK: Reading

    func bowls() throws -> [BowlRecord] {
        try context.fetch(FetchDescriptor<StoredBowl>(sortBy: [SortDescriptor(\.order), SortDescriptor(\.createdAt)]))
            .map { bowl in
                BowlRecord(
                    id: bowl.id,
                    createdAt: bowl.createdAt,
                    name: bowl.name,
                    startingKey: bowl.startingKey,
                    vesselColor: bowl.vesselColor,
                    order: bowl.order,
                    lastRenamedAt: bowl.lastRenamedAt
                )
            }
    }

    func restaurants() throws -> [RestaurantRecord] {
        try context.fetch(FetchDescriptor<StoredRestaurant>(sortBy: [SortDescriptor(\.addedAt, order: .reverse)]))
            .map { restaurant in
                RestaurantRecord(
                    id: restaurant.id,
                    placeID: restaurant.placeID,
                    status: RestaurantStatus(storedText: restaurant.status),
                    bowlID: restaurant.bowlID,
                    note: restaurant.note,
                    paletteEntry: restaurant.paletteEntry,
                    addedAt: restaurant.addedAt,
                    lastEditedAt: restaurant.lastEditedAt,
                    notFoundDays: restaurant.notFoundDays
                )
            }
    }

    func deletedBowls() throws -> [DeletedBowlRecord] {
        try context.fetch(FetchDescriptor<StoredDeletedBowl>(sortBy: [SortDescriptor(\.time)]))
            .compactMap { deleted in
                // A reason this version doesn't know is skipped, so it can't cause a removal.
                DeletedBowlRecord.Reason(rawValue: deleted.reason).map { reason in
                    DeletedBowlRecord(
                        bowlID: deleted.bowlID, startingKey: deleted.startingKey, reason: reason, time: deleted.time)
                }
            }
    }

    // MARK: Writing

    func save(_ bowl: BowlRecord) throws {
        try save([bowl])
    }

    func save(_ bowls: [BowlRecord]) throws {
        try commitTogether {
            for bowl in bowls {
                try apply(bowl)
            }
        }
    }

    /// Makes the change for one bowl without committing it.
    private func apply(_ bowl: BowlRecord) throws {
        try failIfAskedTo(bowl.id)
        let existing = try storedBowl(id: bowl.id)
        let stored = existing ?? StoredBowl(id: bowl.id)
        stored.createdAt = bowl.createdAt
        stored.name = bowl.name
        stored.startingKey = bowl.startingKey
        stored.vesselColor = bowl.vesselColor
        stored.order = bowl.order
        stored.lastRenamedAt = bowl.lastRenamedAt
        if existing == nil {
            context.insert(stored)
            // Restaurants saved before their bowl get their link now.
            let id: UUID? = bowl.id
            let waiting = try context.fetch(FetchDescriptor<StoredRestaurant>(predicate: #Predicate { $0.bowlID == id }))
            for restaurant in waiting {
                restaurant.bowl = stored
            }
        }
    }

    func save(_ restaurant: RestaurantRecord) throws {
        try commitTogether { try apply(restaurant) }
    }

    private func apply(_ restaurant: RestaurantRecord) throws {
        try failIfAskedTo(restaurant.id)
        let existing = try storedRestaurant(id: restaurant.id)
        let stored = existing ?? StoredRestaurant(id: restaurant.id)
        if existing == nil {
            context.insert(stored)
        }
        stored.placeID = restaurant.placeID
        stored.status = restaurant.status.storedText
        stored.note = restaurant.note
        stored.paletteEntry = restaurant.paletteEntry
        stored.addedAt = restaurant.addedAt
        stored.lastEditedAt = restaurant.lastEditedAt
        stored.notFoundDays = restaurant.notFoundDays
        try link(stored, toBowl: restaurant.bowlID)
    }

    func add(_ deletedBowl: DeletedBowlRecord) throws {
        try commitTogether { try insert(deletedBowl) }
    }

    private func insert(_ deletedBowl: DeletedBowlRecord) throws {
        try failIfAskedTo(deletedBowl.bowlID)
        let stored = StoredDeletedBowl(bowlID: deletedBowl.bowlID)
        stored.startingKey = deletedBowl.startingKey
        stored.reason = deletedBowl.reason.rawValue
        stored.time = deletedBowl.time
        context.insert(stored)
    }

    func setBowl(_ bowlID: UUID, forRestaurant restaurantID: UUID) throws {
        guard let restaurant = try storedRestaurant(id: restaurantID) else { return }
        try link(restaurant, toBowl: bowlID)
        try commit()
    }

    func deleteBowl(id: UUID, time: Date) throws {
        guard let bowl = try storedBowl(id: id) else { return }
        let startingKey = bowl.startingKey
        try commitTogether {
            // By bowl ID, not the link, which iCloud can leave empty (A3).
            let bowlID: UUID? = id
            let inBowl = try context.fetch(
                FetchDescriptor<StoredRestaurant>(predicate: #Predicate { $0.bowlID == bowlID }))
            for restaurant in inBowl {
                try failIfAskedTo(restaurant.id)
                context.delete(restaurant)
            }
            try failIfAskedTo(id)
            context.delete(bowl)
            try insert(DeletedBowlRecord(bowlID: id, startingKey: startingKey, reason: .deleted, time: time))
        }
    }

    func deleteRestaurant(id: UUID) throws {
        guard let restaurant = try storedRestaurant(id: id) else { return }
        context.delete(restaurant)
        try commit()
    }

    // MARK: Lookup results

    func apply(_ lookup: LookupRules.Decision) throws {
        try commitTogether {
            switch lookup {
            case .unchanged:
                break
            case .update(let restaurant):
                if let stored = try storedRestaurant(id: restaurant.id) {
                    try failIfAskedTo(restaurant.id)
                    stored.placeID = restaurant.placeID
                    stored.notFoundDays = restaurant.notFoundDays
                }
            case .delete(let id):
                if let stored = try storedRestaurant(id: id) {
                    try failIfAskedTo(id)
                    context.delete(stored)
                }
            }
        }
    }

    // MARK: Sync cleanup

    func apply(_ cleanup: SyncCleanup.Decisions) throws {
        try commitTogether {
            // Restaurants are moved before any bowl goes.
            for bowl in cleanup.updatedBowls {
                try apply(bowl)
            }
            for restaurant in cleanup.updatedRestaurants {
                try apply(restaurant)
            }
            for id in cleanup.deletedRestaurants {
                try failIfAskedTo(id)
                if let restaurant = try storedRestaurant(id: id) {
                    context.delete(restaurant)
                }
            }
            for id in cleanup.removedBowls {
                try failIfAskedTo(id)
                if let bowl = try storedBowl(id: id) {
                    context.delete(bowl)
                }
            }
            for record in cleanup.mergedRecords {
                try insert(record)
            }
        }
    }

    // MARK: Downloads

    func observeDownloads(_ handler: @escaping @MainActor (DownloadEvent) -> Void) {
        downloads.handlers.append(handler)
    }

    /// What an iCloud sync event means for downloads: nil unless it's an import. One with no end
    /// date is still running.
    nonisolated static func downloadEvent(isImport: Bool, endDate: Date?, succeeded: Bool) -> DownloadEvent? {
        guard isImport else { return nil }
        return endDate == nil ? .started : .finished(succeeded: succeeded)
    }

    // MARK: Inspection, for tests

    #if DEBUG
    /// The stand-in's way to act out a download starting or finishing.
    func sendDownload(_ event: DownloadEvent) {
        downloads.report(event)
    }

    /// The iCloud container the app's real store is set up to sync with.
    static var configuredCloudKitContainer: String? {
        cloudKitConfiguration.cloudKitContainerIdentifier
    }

    /// The bowl the restaurant's stored link points to, which can be empty while `bowlID` isn't.
    func linkedBowlID(ofRestaurant id: UUID) throws -> UUID? {
        try storedRestaurant(id: id)?.bowl?.id
    }

    /// The restaurants the bowl's side of the link holds.
    func linkedRestaurantIDs(ofBowl id: UUID) throws -> Set<UUID> {
        Set((try storedBowl(id: id)?.restaurants ?? []).map(\.id))
    }

    /// Removes a bowl and nothing else, leaving its restaurants naming a bowl that isn't there.
    func removeBowlOnly(id: UUID) throws {
        guard let bowl = try storedBowl(id: id) else { return }
        context.delete(bowl)
        try commit()
    }

    /// Empties a restaurant's link and keeps its bowl ID, as iCloud can (A3).
    func unlinkBowl(fromRestaurant id: UUID) throws {
        try storedRestaurant(id: id)?.bowl = nil
        try commit()
    }

    /// Stores a deleted-bowl record with any reason text, as a later app version might.
    func insertDeletedBowl(bowlID: UUID, storedReason: String) throws {
        let stored = StoredDeletedBowl(bowlID: bowlID)
        stored.reason = storedReason
        context.insert(stored)
        try commit()
    }

    /// The names of every field and link a stored restaurant has.
    static var storedRestaurantFields: Set<String> {
        Set(schema.entitiesByName["StoredRestaurant"]?.storedProperties.map(\.name) ?? [])
    }
    #endif

    // MARK: Helpers

    /// Makes the changes and saves them together; if any of it fails, none of it is kept.
    private func commitTogether(_ changes: () throws -> Void) throws {
        do {
            try changes()
        } catch {
            context.rollback()
            throw error
        }
        try commit()
    }

    /// Lets a test make the change to one record fail, partway through a save.
    private func failIfAskedTo(_ recordID: UUID) throws {
        #if DEBUG
        if recordID == failingRecordID {
            throw InjectedFailure()
        }
        #endif
    }

    /// The one place a restaurant's bowl is set, so the link and the ID stay together (A3).
    private func link(_ restaurant: StoredRestaurant, toBowl bowlID: UUID?) throws {
        restaurant.bowlID = bowlID
        restaurant.bowl = try bowlID.flatMap { try storedBowl(id: $0) }
    }

    private func storedBowl(id: UUID) throws -> StoredBowl? {
        try context.fetch(FetchDescriptor<StoredBowl>(predicate: #Predicate { $0.id == id })).first
    }

    private func storedRestaurant(id: UUID) throws -> StoredRestaurant? {
        try context.fetch(FetchDescriptor<StoredRestaurant>(predicate: #Predicate { $0.id == id })).first
    }

    private func commit() throws {
        do {
            #if DEBUG
            if failsSaving {
                throw InjectedFailure()
            }
            #endif
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}

/// Who to tell about downloads. SwiftData syncs through Core Data's CloudKit container, which posts
/// a notification when each import or export starts and ends.
private final class Downloads {
    var handlers: [@MainActor (DownloadEvent) -> Void] = []
    private var observer: (any NSObjectProtocol)?

    init(listeningToICloud: Bool) {
        guard listeningToICloud else { return }
        observer = NotificationCenter.default.addObserver(
            forName: NSPersistentCloudKitContainer.eventChangedNotification, object: nil, queue: nil
        ) { [weak self] notification in
            let key = NSPersistentCloudKitContainer.eventNotificationUserInfoKey
            guard let cloudEvent = notification.userInfo?[key] as? NSPersistentCloudKitContainer.Event,
                  let event = SwiftDataStore.downloadEvent(
                    isImport: cloudEvent.type == .import, endDate: cloudEvent.endDate,
                    succeeded: cloudEvent.succeeded)
            else { return }
            // Posted on a background thread. The main queue keeps the events in order.
            DispatchQueue.main.async {
                MainActor.assumeIsolated { self?.report(event) }
            }
        }
    }

    func report(_ event: DownloadEvent) {
        for handler in handlers {
            handler(event)
        }
    }
}
