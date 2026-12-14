import Foundation
import Testing
@testable import StrikeItRules

/// storage-sync scenarios for merging duplicate restaurants, each test named after its scenario.
struct DuplicateRestaurantMergeRulesTests {
    private let day = Date(timeIntervalSince1970: 1_800_000_000)
    private let lowID = UUID(uuidString: "0A000000-0000-0000-0000-000000000000")!
    private let highID = UUID(uuidString: "A0000000-0000-0000-0000-000000000000")!

    private func restaurant(
        _ note: String, place: String = "place", id: UUID = UUID(), status: RestaurantStatus = .wantToGo,
        added: TimeInterval = 0, edited: TimeInterval? = nil
    ) -> RestaurantRecord {
        RestaurantRecord(
            id: id, placeID: place, status: status, bowlID: UUID(), note: note, paletteEntry: 1,
            addedAt: day.addingTimeInterval(added), lastEditedAt: day.addingTimeInterval(edited ?? added))
    }

    private func merge(_ restaurants: [RestaurantRecord]) -> DuplicateRestaurantMergeRules.MergeDecisions {
        DuplicateRestaurantMergeRules.merge(restaurants: restaurants)
    }

    // MARK: Merge duplicate restaurants created by sync

    @Test func samePlaceAddedOnTwoDevices() {
        let phone = restaurant("phone", status: .wantToGo)
        var pad = restaurant("iPad", status: .wouldGoBack, added: 100)
        pad.paletteEntry = 4
        pad.notFoundDays = ["2027-01-15"]

        var expected = pad
        expected.id = phone.id
        expected.addedAt = phone.addedAt
        for entries in [[phone, pad], [pad, phone]] {
            #expect(merge(entries) == .init(updated: [expected], deleted: [pad.id]))
        }
    }

    @Test func olderEntryEditedLater() {
        let older = restaurant("edited", status: .wouldntGoBack, edited: 200)
        let newer = restaurant("added after", added: 100)
        // Its own fields are the newest, so it is kept as it is.
        #expect(merge([newer, older]) == .init(deleted: [newer.id]))
    }

    @Test func differentPlacesAreNeverMerged() {
        #expect(merge([restaurant("one", place: "a"), restaurant("two", place: "b")]) == .init())
        #expect(merge([restaurant("one", place: ""), restaurant("two", place: "")]) == .init())
    }

    // MARK: Breaking ties in merges

    @Test func twoCafeCopiesNeverRenamed() {
        // For restaurants: the earliest added is kept, though it has the higher ID.
        let original = restaurant("original", id: highID, added: -30 * 86_400)
        let fresh = restaurant("original", id: lowID)
        #expect(merge([fresh, original]).deleted == [fresh.id])
    }

    @Test func sameCreatedTime() {
        let low = restaurant("low", id: lowID)
        let high = restaurant("high", id: highID)
        for entries in [[low, high], [high, low]] {
            // Edited at the same time too, so the kept entry's own fields win.
            #expect(merge(entries) == .init(deleted: [highID]))
        }
    }

    @Test func twoNewerEntriesEditedAtTheSameTime() {
        let kept = restaurant("kept")
        let second = restaurant("second", added: 10, edited: 50)
        let third = restaurant("third", added: 20, edited: 50)
        #expect(merge([third, kept, second]).updated.map(\.note) == ["second"])
    }
}
