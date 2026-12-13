import Foundation

// The stored records as plain values (design.md "What is stored"). The store service reads and
// writes these, and the cleanup rules work on them, so neither depends on the storage framework.

/// A restaurant's status. Stored as text; text this version doesn't know is kept as it is (design.md D5).
public enum RestaurantStatus: Hashable, Sendable {
    case wantToGo
    case wouldGoBack
    case wouldntGoBack
    case unknown(String)

    public init(storedText: String) {
        switch storedText {
        case "wantToGo": self = .wantToGo
        case "wouldGoBack": self = .wouldGoBack
        case "wouldntGoBack": self = .wouldntGoBack
        default: self = .unknown(storedText)
        }
    }

    public var storedText: String {
        switch self {
        case .wantToGo: "wantToGo"
        case .wouldGoBack: "wouldGoBack"
        case .wouldntGoBack: "wouldntGoBack"
        case .unknown(let text): text
        }
    }
}

/// One saved restaurant. Only the Apple place ID and the app's own fields (design.md D1).
public struct RestaurantRecord: Identifiable, Hashable, Sendable {
    public var id: UUID
    public var placeID: String
    public var status: RestaurantStatus
    /// Kept beside the link to the bowl, so it still names the bowl when the link is empty (A3).
    public var bowlID: UUID?
    public var note: String?
    public var paletteEntry: Int
    public var addedAt: Date
    public var lastEditedAt: Date
    /// Calendar days, as "yyyy-MM-dd", on which the lookup returned "not found" (D3).
    public var notFoundDays: [String]

    public init(
        id: UUID = UUID(),
        placeID: String,
        status: RestaurantStatus,
        bowlID: UUID?,
        note: String? = nil,
        paletteEntry: Int,
        addedAt: Date,
        lastEditedAt: Date,
        notFoundDays: [String] = []
    ) {
        self.id = id
        self.placeID = placeID
        self.status = status
        self.bowlID = bowlID
        self.note = note
        self.paletteEntry = paletteEntry
        self.addedAt = addedAt
        self.lastEditedAt = lastEditedAt
        self.notFoundDays = notFoundDays
    }
}

/// One bowl.
public struct BowlRecord: Identifiable, Hashable, Sendable {
    public var id: UUID
    public var createdAt: Date
    public var name: String
    /// The fixed key of a starting bowl; nil for bowls the user creates.
    public var startingKey: String?
    /// For bowls the user creates.
    public var vesselColor: Int?
    /// Position on the home page.
    public var order: Int
    /// Nil until the bowl is renamed.
    public var lastRenamedAt: Date?

    public init(
        id: UUID = UUID(),
        createdAt: Date,
        name: String,
        startingKey: String? = nil,
        vesselColor: Int? = nil,
        order: Int,
        lastRenamedAt: Date? = nil
    ) {
        self.id = id
        self.createdAt = createdAt
        self.name = name
        self.startingKey = startingKey
        self.vesselColor = vesselColor
        self.order = order
        self.lastRenamedAt = lastRenamedAt
    }
}

/// One record per deleted bowl, or per bowl copy removed by a merge (D5, A4).
public struct DeletedBowlRecord: Hashable, Sendable {
    public enum Reason: String, Sendable {
        case deleted
        case merged
    }

    public var bowlID: UUID
    public var startingKey: String?
    public var reason: Reason
    public var time: Date

    public init(bowlID: UUID, startingKey: String?, reason: Reason, time: Date) {
        self.bowlID = bowlID
        self.startingKey = startingKey
        self.reason = reason
        self.time = time
    }
}
