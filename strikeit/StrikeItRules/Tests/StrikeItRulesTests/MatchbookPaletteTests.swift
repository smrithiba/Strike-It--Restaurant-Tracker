import Foundation
import Testing
import StrikeItRules

struct MatchbookPaletteTests {
    private let palette = MatchbookPalette.current

    private func startingBowl(_ bowl: StartingBowl, name: String? = nil) -> BowlRecord {
        BowlRecord(createdAt: .now, name: name ?? bowl.defaultName, startingKey: bowl.key, order: 0)
    }

    private var ownBowl: BowlRecord {
        BowlRecord(createdAt: .now, name: "tacos", order: 6)
    }

    /// Numbers are stored and synced, so a changed pair fails here.
    @Test func tenEntriesWithFixedNumbers() {
        #expect(palette.entries.map(\.number) == Array(1...10))
        #expect(palette.entries.map(\.cover) == [
            .red, .yellow, .yellow, .mint, .mint, .periwinkle, .periwinkle, .pink, .cream, .cream,
        ])
        #expect(palette.entries.map(\.stripe) == [
            .yellow, .red, .ink, .pink, .ink, .red, .yellow, .green, .green, .red,
        ])
        #expect(palette.replacements.isEmpty)
    }

    @Test func firstInABowl() {
        #expect(palette.pickEntry(for: startingBowl(.dinner), existing: []) == 2)
    }

    @Test(arguments: 1...10)
    func leastUsedInTheBowl(unused: Int) {
        // Every entry but one is used once. Entry 8 is pink, so dessert passes over it.
        let existing = (1...10).filter { $0 != unused }

        let picked = palette.pickEntry(for: startingBowl(.dessert), existing: existing)

        #expect(picked == (unused == 8 ? 1 : unused))
    }

    @Test func drinksSkipsPeriwinkle() {
        #expect(palette.pickEntry(for: startingBowl(.drinks), existing: [1, 2, 3, 4, 5]) == 8)
    }

    @Test func aBowlTheUserMadeSkipsNothing() {
        #expect(palette.pickEntry(for: ownBowl, existing: []) == 1)
    }

    @Test(arguments: [
        (StartingBowl.cafe, [1, 2, 3, 6, 7, 8, 9, 10]),
        (.dinner, [2, 3, 4, 5, 6, 7, 8, 9, 10]),
        (.fastCasual, [1, 2, 3, 4, 5, 6, 7, 8, 9, 10]),
        (.bakery, [1, 4, 5, 6, 7, 8, 9, 10]),
        (.dessert, [1, 2, 3, 4, 5, 6, 7, 9, 10]),
        (.drinks, [1, 2, 3, 4, 5, 8, 9, 10]),
    ])
    func eachStartingBowlSkipsItsCover(bowl: StartingBowl, allowed: [Int]) {
        var existing: [Int] = []
        for _ in allowed {
            existing.append(palette.pickEntry(for: startingBowl(bowl), existing: existing))
        }

        #expect(existing == allowed)
    }

    @Test func aRenamedStartingBowlStillSkipsItsCover() {
        let renamed = startingBowl(.cafe, name: "coffee")

        #expect(palette.pickEntry(for: renamed, existing: [1, 2, 3]) == 6)
    }

    @Test func tiesGoToTheEarliestEntry() {
        #expect(palette.pickEntry(for: ownBowl, existing: [1, 3]) == 2)
    }

    @Test func everyEntryUsedEquallyStartsAgainAtTheEarliest() {
        let twiceEach = Array(1...10) + Array(1...10)

        #expect(palette.pickEntry(for: ownBowl, existing: twiceEach) == 1)
        #expect(palette.pickEntry(for: startingBowl(.dinner), existing: twiceEach) == 2)
    }

    @Test func aNumberThePaletteDoesNotHaveCountsForNothing() {
        #expect(palette.entry(for: 0) == nil)
        #expect(palette.pickEntry(for: ownBowl, existing: [0, 0, 11]) == 1)
    }

    @Test func paletteRetuned() {
        var retuned = palette
        retuned.entries[0] = .init(number: 1, cover: .cream, stripe: .ink)

        // The same stored number shows the new colors.
        #expect(retuned.entry(for: 1) == .init(number: 1, cover: .cream, stripe: .ink))
    }

    @Test func entryRetired() {
        var retired = palette
        retired.replacements = [3: 1]

        #expect(retired.entry(for: 3) == palette.entry(for: 1))
    }

    @Test func entryRetired_isNeverPickedAndCountsAsItsReplacement() {
        var retired = palette
        retired.replacements = [3: 1]

        // 3 shows as 1, so 1 is used once and 2 is the earliest unused.
        #expect(retired.pickEntry(for: ownBowl, existing: [3]) == 2)
        #expect(retired.pickEntry(for: ownBowl, existing: [1, 2]) == 4)
    }

    @Test func entryRetired_twiceFollowsToTheLast() {
        var retired = palette
        retired.replacements = [3: 1, 1: 2]

        #expect(retired.entry(for: 3) == palette.entry(for: 2))
    }
}
