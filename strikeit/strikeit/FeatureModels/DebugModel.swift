#if DEBUG
import Foundation
import Observation
import StrikeItRules

/// The debug screen's state: what is stored, and the few changes the two-phone checks need
/// (tasks.md 1.12 and 1.13). Not part of the product.
@Observable
final class DebugModel {
    /// The plain bowl's colors, in the order of the bowls spec, "Vessels for user-created bowls".
    static let vesselColors = ["terracotta", "sage", "lavender", "cobalt", "teal", "rose"]

    private(set) var bowls: [BowlRecord] = []
    /// Newest added first, including any whose bowl isn't on this device.
    private(set) var restaurants: [RestaurantRecord] = []
    /// The last read or write that failed.
    private(set) var errorText: String?

    let log: DebugEventLog
    let lookups: PlaceLookups?
    private let store: any Store
    private let phone: PhoneOnlyValues

    init(store: any Store, phone: PhoneOnlyValues, log: DebugEventLog, lookups: PlaceLookups? = nil) {
        self.lookups = lookups
        self.store = store
        self.phone = phone
        self.log = log
    }

    /// This device's phone-only values (tasks.md 1.4), as text.
    var phoneOnlyValues: [(name: String, value: String)] {
        [
            ("Created starting bowls", phone.createdStartingBowls ? "yes" : "no"),
            ("iCloud notice dismissed", phone.iCloudNoticeDismissed ? "yes" : "no"),
            ("Stored iCloud availability", phone.iCloudAvailableAtLastCheck.map { $0 ? "yes" : "no" } ?? "never set"),
        ]
    }

    func reload() {
        attempt {}
    }

    /// What Apple Maps said about the restaurant's place, and how its latest lookup ended.
    func lookupLines(for restaurant: RestaurantRecord) -> [String] {
        guard let lookups else { return [] }
        var lines = ["Lookup: \(lookups.outcome(forPlaceID: restaurant.placeID).map(Self.text) ?? "not asked")"]
        if let details = lookups.details(forPlaceID: restaurant.placeID) {
            lines.append("Name: \(details.name ?? "none")")
            lines.append("Category: \(details.category?.rawValue ?? "none")")
            lines.append("Position: \(details.coordinate.latitude), \(details.coordinate.longitude)")
        }
        return lines
    }

    private static func text(_ outcome: PlaceLookups.Outcome) -> String {
        switch outcome {
        case .waiting: "waiting"
        case .found: "found"
        case .notFound: "not found"
        case .throttled: "throttled"
        case .serverError: "server error"
        case .noConnection: "no connection"
        case .otherFailure: "other failure"
        }
    }

    /// The bowl's name; nil if it isn't on this device, so its restaurants are hidden.
    func bowlName(_ id: UUID?) -> String? {
        bowls.first { $0.id == id }?.name
    }

    func addBowl(name: String, now: Date = .now) {
        guard let name = Self.nonEmpty(name) else { return }
        attempt {
            let existing = try store.bowls()
            let order = existing.map(\.order).max().map { $0 + 1 } ?? 0
            try store.save(BowlRecord(
                createdAt: now, name: name, vesselColor: Self.nextColor(after: existing), order: order))
            log.record("Added bowl \(name)")
        }
    }

    /// The color after that of the newest user-created bowl on this device. What the product does
    /// after a delete is open (bowls spec, Open questions).
    private static func nextColor(after bowls: [BowlRecord]) -> Int {
        let newest = bowls
            .filter { $0.startingKey == nil && $0.vesselColor != nil }
            .max { $0.createdAt < $1.createdAt }
        return newest?.vesselColor.map { ($0 + 1) % vesselColors.count } ?? 0
    }

    func renameBowl(id: UUID, to name: String, now: Date = .now) {
        guard let name = Self.nonEmpty(name) else { return }
        attempt {
            guard var bowl = try store.bowls().first(where: { $0.id == id }) else { return }
            let oldName = bowl.name
            bowl.name = name
            bowl.lastRenamedAt = now
            try store.save(bowl)
            log.record("Renamed bowl \(oldName) to \(name)")
        }
    }

    func deleteBowl(id: UUID, now: Date = .now) {
        attempt {
            guard let bowl = try store.bowls().first(where: { $0.id == id }) else { return }
            try store.deleteBowl(id: id, time: now)
            log.record("Deleted bowl \(bowl.name)")
        }
    }

    /// Doesn't block a place ID that is already saved, so duplicates can be made on purpose.
    func addRestaurant(placeID: String, status: RestaurantStatus, bowlID: UUID, now: Date = .now) {
        guard let placeID = Self.nonEmpty(placeID) else { return }
        attempt {
            try store.save(RestaurantRecord(
                placeID: placeID, status: status, bowlID: bowlID, paletteEntry: 0,
                addedAt: now, lastEditedAt: now))
            log.record("Added restaurant \"\(placeID)\"")
        }
    }

    private static func nonEmpty(_ text: String) -> String? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    /// Makes the change, then reads everything again.
    private func attempt(_ change: () throws -> Void) {
        do {
            try change()
            // A restaurant added here is looked up, like one that arrives from iCloud.
            lookups?.lookUpNew()
            bowls = try store.bowls()
            restaurants = try store.restaurants()
            errorText = nil
        } catch {
            errorText = "\(error)"
        }
    }
}
#endif
