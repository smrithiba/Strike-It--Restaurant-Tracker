import Foundation
import Testing
@testable import StrikeItRules

/// storage-sync scenarios for merging starting-bowl copies, each test named after its scenario.
struct StartingBowlMergeRulesTests {
    private let day = Date(timeIntervalSince1970: 1_800_000_000)
    private let mergeTime = Date(timeIntervalSince1970: 1_900_000_000)
    private let lowID = UUID(uuidString: "0A000000-0000-0000-0000-000000000000")!
    private let highID = UUID(uuidString: "A0000000-0000-0000-0000-000000000000")!

    private func bowl(
        _ name: String, key: String? = nil, id: UUID = UUID(), created: TimeInterval = 0, renamed: TimeInterval? = nil
    ) -> BowlRecord {
        BowlRecord(
            id: id, createdAt: day.addingTimeInterval(created), name: name, startingKey: key, order: 0,
            lastRenamedAt: renamed.map { day.addingTimeInterval($0) })
    }

    private func restaurant(in bowlID: UUID?) -> RestaurantRecord {
        RestaurantRecord(
            placeID: "place", status: .wouldGoBack, bowlID: bowlID, note: "window table",
            paletteEntry: 2, addedAt: day, lastEditedAt: day.addingTimeInterval(60))
    }

    private func merge(
        _ bowls: [BowlRecord], _ restaurants: [RestaurantRecord] = []
    ) -> StartingBowlMergeRules.MergeDecisions {
        StartingBowlMergeRules.merge(bowls: bowls, restaurants: restaurants, time: mergeTime)
    }

    /// Where each restaurant ends up once the decisions are applied.
    private func bowlIDs(
        of restaurants: [RestaurantRecord], after decisions: StartingBowlMergeRules.MergeDecisions
    ) -> [UUID?] {
        restaurants.map { restaurant in
            decisions.moved.first { $0.id == restaurant.id }?.bowlID ?? restaurant.bowlID
        }
    }

    // MARK: Merge duplicate starting bowls

    @Test func twoCafeBowlsAfterSync() {
        let first = StartingBowl.records(createdAt: day, missingFrom: [])
        let second = StartingBowl.records(createdAt: day.addingTimeInterval(100), missingFrom: [])
        let restaurants = (first + second).map { restaurant(in: $0.id) }

        let decisions = merge(second + first, restaurants)

        // One of each starting bowl remains, holding the restaurants from both copies.
        #expect(decisions.kept == Dictionary(uniqueKeysWithValues: first.map { ($0.startingKey!, $0.id) }))
        #expect(decisions.removed == Set(second.map(\.id)))
        #expect(bowlIDs(of: restaurants, after: decisions) == (first + first).map(\.id))
    }

    @Test func renamedOnOneDevice() {
        // The name comes from the renamed copy, though the older one is kept.
        let plain = bowl("dessert", key: "dessert", id: lowID)
        let sweets = bowl("sweets", key: "dessert", id: highID, created: 100, renamed: 200)

        for bowls in [[plain, sweets], [sweets, plain]] {
            let decisions = merge(bowls)
            var merged = sweets
            merged.id = plain.id
            merged.createdAt = plain.createdAt
            #expect(decisions.kept == ["dessert": plain.id])
            #expect(decisions.updated == [merged])
            #expect(decisions.removed == [sweets.id])
        }
    }

    @Test func mostRecentlyRenamedCopysNameWins() {
        let earlier = bowl("sweets", key: "dessert", id: lowID, renamed: 100)
        let later = bowl("puddings", key: "dessert", id: highID, created: 50, renamed: 200)
        for bowls in [[earlier, later], [later, earlier]] {
            let decisions = merge(bowls)
            #expect(decisions.kept == ["dessert": earlier.id])
            #expect(decisions.updated.map(\.name) == ["puddings"])
            #expect(decisions.updated.map(\.lastRenamedAt) == [later.lastRenamedAt])
        }
    }

    @Test func restaurantsMovedByAMerge() {
        let survivor = bowl("café", key: "cafe")
        let copy = bowl("café", key: "cafe", created: 100)
        let stays = restaurant(in: survivor.id)
        let moves = restaurant(in: copy.id)
        var expected = moves
        expected.bowlID = survivor.id

        // Only the bowl changes: status, note, added and last-edited times stay as they were.
        #expect(merge([survivor, copy], [stays, moves]).moved == [expected])
    }

    @Test func userCreatedBowlsWithTheSameName() {
        let phone = bowl("brunch")
        let pad = bowl("brunch", created: 100)
        // Nor is the user's own "café" matched with the starting bowl.
        let own = bowl("café")
        let cafe = bowl("café", key: "cafe")
        let restaurants = [restaurant(in: phone.id), restaurant(in: pad.id), restaurant(in: own.id)]

        #expect(merge([phone, pad, own, cafe], restaurants) == .init())
    }

    // MARK: Breaking ties in merges

    @Test func twoCafeCopiesNeverRenamed() {
        // The original has the higher ID, so only its age can keep it.
        let original = bowl("café", key: "cafe", id: highID, created: -30 * 86_400)
        let fresh = bowl("café", key: "cafe", id: lowID)
        let added = restaurant(in: fresh.id)

        for bowls in [[original, fresh], [fresh, original]] {
            let decisions = merge(bowls, [added])
            #expect(decisions.kept == ["cafe": original.id])
            #expect(decisions.removed == [fresh.id])
            #expect(decisions.moved.map(\.bowlID) == [original.id])
        }
    }

    @Test func sameCreatedTime() {
        let low = bowl("café", key: "cafe", id: lowID)
        let high = bowl("café", key: "cafe", id: highID)
        #expect(merge([low, high]).kept == ["cafe": lowID])
        #expect(merge([high, low]).kept == ["cafe": lowID])
    }

    @Test func sameRenameTimeFallsBackToTheTieBreak() {
        let older = bowl("coffee", key: "cafe", id: highID, renamed: 200)
        let newer = bowl("beans", key: "cafe", id: lowID, created: 100, renamed: 200)
        let decisions = merge([newer, older])
        #expect(decisions.kept == ["cafe": older.id])
        // The kept copy's own name wins the tie, so it isn't rewritten.
        #expect(decisions.updated == [])
    }

    // MARK: Merged copies are recorded as merged

    @Test func survivingBowlStays() {
        let survivor = bowl("café", key: "cafe")
        let copy = bowl("café", key: "cafe", created: 100)

        let records = merge([survivor, copy]).mergedRecords

        #expect(records == [DeletedBowlRecord(bowlID: copy.id, startingKey: "cafe", reason: .merged, time: mergeTime)])
        #expect(DeletedBowlRules.bowlsToRemove([survivor, copy], deletedBowls: records) == [])
    }

    // MARK: Many copies

    @Test func threeOrMoreCopies() {
        let copies = (0..<4).map { bowl("café", key: "cafe", created: TimeInterval($0)) }
        let renamed = bowl("coffee", key: "cafe", created: 10, renamed: 20)
        let all = copies + [renamed]
        let restaurants = all.map { restaurant(in: $0.id) }

        let decisions = merge(all, restaurants)

        #expect(decisions.kept == ["cafe": copies[0].id])
        #expect(decisions.updated.map(\.id) == [copies[0].id])
        #expect(decisions.updated.map(\.name) == ["coffee"])
        #expect(decisions.removed == Set(all.dropFirst().map(\.id)))
        #expect(Set(decisions.mergedRecords.map(\.bowlID)) == decisions.removed)
        #expect(decisions.mergedRecords.count == 4)
        #expect(decisions.moved.count == 4)
        #expect(bowlIDs(of: restaurants, after: decisions) == Array(repeating: copies[0].id, count: 5))
    }

    @Test func inputOrderNeverChangesTheResult() {
        // Two copies of every starting bowl, all with the same times, so only the IDs decide.
        let bowls = StartingBowl.records(createdAt: day, missingFrom: [])
            + StartingBowl.records(createdAt: day, missingFrom: [])
            + [bowl("brunch"), bowl("brunch")]
        let restaurants = bowls.map { restaurant(in: $0.id) } + [restaurant(in: nil)]
        let expected = merge(bowls, restaurants)
        #expect(expected.removed.count == 6)

        for _ in 0..<50 {
            #expect(merge(bowls.shuffled(), restaurants.shuffled()) == expected)
        }
    }
}
