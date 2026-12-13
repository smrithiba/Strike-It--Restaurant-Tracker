import Foundation
import SwiftData

// The stored shape of the records (design.md "What is stored"). iCloud sync requires every field
// to have a default or be optional, links to be optional with an inverse, and no unique fields or
// "deny" delete rules (D5). After the first release, fields can only be added.

@Model
final class StoredRestaurant {
    var id: UUID = UUID()
    var placeID: String = ""
    var status: String = ""
    var bowl: StoredBowl?
    var bowlID: UUID?
    var note: String?
    var paletteEntry: Int = 0
    var addedAt: Date = Date.distantPast
    var lastEditedAt: Date = Date.distantPast
    var notFoundDays: [String] = []

    init(id: UUID) {
        self.id = id
    }
}

@Model
final class StoredBowl {
    var id: UUID = UUID()
    var createdAt: Date = Date.distantPast
    var name: String = ""
    var startingKey: String?
    var vesselColor: Int?
    var order: Int = 0
    var lastRenamedAt: Date?
    @Relationship(deleteRule: .nullify, inverse: \StoredRestaurant.bowl)
    var restaurants: [StoredRestaurant]?

    init(id: UUID) {
        self.id = id
    }
}

@Model
final class StoredDeletedBowl {
    var bowlID: UUID = UUID()
    var startingKey: String?
    var reason: String = ""
    var time: Date = Date.distantPast

    init(bowlID: UUID) {
        self.bowlID = bowlID
    }
}
