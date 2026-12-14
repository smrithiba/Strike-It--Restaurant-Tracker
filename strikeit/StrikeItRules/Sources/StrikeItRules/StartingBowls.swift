import Foundation

/// The six bowls a new user starts with, in home-page order (bowls spec, "Starting bowls").
/// The raw value is the bowl's fixed key, which matches copies made on different devices.
/// Keys are stored and synced: never change one after the first release.
public enum StartingBowl: String, CaseIterable, Sendable {
    case cafe
    case dinner
    case fastCasual = "fast-casual"
    case bakery
    case dessert
    case drinks

    public var key: String { rawValue }

    /// The bowl's name until the user renames it.
    public var defaultName: String {
        switch self {
        case .cafe: "café"
        case .dinner: "dinner"
        case .fastCasual: "fast casual"
        case .bakery: "bakery"
        case .dessert: "dessert"
        case .drinks: "drinks"
        }
    }

    /// New records for the starting bowls whose key none of `existing` has.
    public static func records(createdAt: Date, missingFrom existing: [BowlRecord]) -> [BowlRecord] {
        let present = Set(existing.compactMap(\.startingKey))
        return allCases.enumerated()
            .filter { !present.contains($0.element.key) }
            .map { order, bowl in
                BowlRecord(createdAt: createdAt, name: bowl.defaultName, startingKey: bowl.key, order: order)
            }
    }
}
