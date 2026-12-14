import Foundation
import Testing
import StrikeItRules

struct StartingBowlsTests {
    private let now = Date(timeIntervalSince1970: 1_800_000_000)

    /// The keys are stored and synced, so a changed one fails here.
    @Test func sixBowlsWithFixedKeysInOrder() {
        let bowls = StartingBowl.records(createdAt: now, missingFrom: [])

        #expect(bowls.map(\.startingKey) == ["cafe", "dinner", "fast-casual", "bakery", "dessert", "drinks"])
        #expect(bowls.map(\.name) == ["café", "dinner", "fast casual", "bakery", "dessert", "drinks"])
        #expect(bowls.map(\.order) == [0, 1, 2, 3, 4, 5])
        #expect(Set(bowls.map(\.id)).count == 6)
        #expect(bowls.allSatisfy { $0.createdAt == now && $0.vesselColor == nil && $0.lastRenamedAt == nil })
    }

    /// Matched by key, not name: a renamed starting bowl counts, the user's own "drinks" doesn't.
    @Test func onlyMissingKeysAreCreated() {
        let renamed = BowlRecord(createdAt: now, name: "bars", startingKey: "dessert", order: 4)
        let own = BowlRecord(createdAt: now, name: "drinks", order: 6)

        let bowls = StartingBowl.records(createdAt: now, missingFrom: [renamed, own])

        #expect(bowls.map(\.startingKey) == ["cafe", "dinner", "fast-casual", "bakery", "drinks"])
        #expect(bowls.map(\.order) == [0, 1, 2, 3, 5])
    }
}
