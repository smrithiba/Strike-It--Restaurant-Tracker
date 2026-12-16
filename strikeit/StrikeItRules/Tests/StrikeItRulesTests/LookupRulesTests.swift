import Foundation
import Testing
@testable import StrikeItRules

/// The "not found" rules. Each scenario's test is named after it.
struct LookupRulesTests {
    private let newYork = TimeZone(identifier: "America/New_York")!

    private func calendar(_ identifier: Calendar.Identifier = .gregorian, in timeZone: TimeZone? = nil) -> Calendar {
        var calendar = Calendar(identifier: identifier)
        calendar.timeZone = timeZone ?? newYork
        return calendar
    }

    /// A time in December 2026, New York time.
    private func time(_ day: Int, _ hour: Int) -> Date {
        calendar().date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour))!
    }

    private func restaurant(notFoundDays: [String] = []) -> RestaurantRecord {
        RestaurantRecord(
            placeID: "old", status: .wouldGoBack, bowlID: UUID(), note: "booth", paletteEntry: 2,
            addedAt: time(1, 12), lastEditedAt: time(2, 12), notFoundDays: notFoundDays)
    }

    private func decide(
        _ outcome: LookupOutcome, for restaurant: RestaurantRecord, at now: Date, calendar: Calendar? = nil
    ) -> LookupRules.Decision {
        LookupRules.decide(outcome, for: restaurant, now: now, calendar: calendar ?? self.calendar())
    }

    /// The restaurant after each result in turn, or nil once removed.
    private func after(_ lookups: [(LookupOutcome, Date)], _ start: RestaurantRecord) -> RestaurantRecord? {
        var current = start
        for (outcome, now) in lookups {
            switch decide(outcome, for: current, at: now) {
            case .unchanged: break
            case .update(let changed): current = changed
            case .delete(let id):
                #expect(id == start.id)
                return nil
            }
        }
        return current
    }

    // MARK: place-lookup "Keep the stored place ID current"

    @Test func appleIssuesANewID() {
        let start = restaurant()
        var expected = start
        expected.placeID = "new"

        // Status, bowl, note and both times are all as they were.
        #expect(decide(.success(currentPlaceID: "new"), for: start, at: time(10, 12)) == .update(expected))
    }

    @Test func oldIDStopsWorkingLater() {
        // The new ID is stored, so later lookups ask for it and never for the old one.
        let stored = after([(.success(currentPlaceID: "new"), time(10, 12))], restaurant())!
        #expect(stored.placeID == "new")
        #expect(decide(.success(currentPlaceID: "new"), for: stored, at: time(20, 12)) == .unchanged)
    }

    @Test func sortOrderUnchanged() {
        let start = restaurant()
        let stored = after([(.success(currentPlaceID: "new"), time(10, 12))], start)!
        #expect(stored.addedAt == start.addedAt)
        #expect(stored.lastEditedAt == start.lastEditedAt)
    }

    @Test(arguments: [nil, "", "old"])
    func successWithoutADifferentID_changesNothing(currentPlaceID: String?) {
        #expect(
            decide(.success(currentPlaceID: currentPlaceID), for: restaurant(), at: time(10, 12)) == .unchanged)
    }

    // MARK: place-lookup "Only a definite "not found" counts toward removal"

    @Test(arguments: [LookupOutcome.throttled, .serverError, .noConnection, .otherFailure])
    func throttledLookup(outcome: LookupOutcome) {
        // With none, one or two days already counted, a failure adds none and removes nothing.
        for days in [[], ["2026-12-08"], ["2026-12-08", "2026-12-09"]] {
            #expect(decide(outcome, for: restaurant(notFoundDays: days), at: time(10, 12)) == .unchanged)
        }
    }

    @Test func successfulLookupAfterNotFoundDays() {
        let start = restaurant(notFoundDays: ["2026-12-08", "2026-12-09"])
        var cleared = start
        cleared.notFoundDays = []

        #expect(decide(.success(currentPlaceID: "old"), for: start, at: time(10, 12)) == .update(cleared))
    }

    // MARK: place-lookup "A day the app is used"

    @Test func lateNightAndNextMorning() {
        let stored = after([(.notFound, time(10, 23)), (.notFound, time(11, 8))], restaurant())
        #expect(stored?.notFoundDays == ["2026-12-10", "2026-12-11"])
    }

    @Test func twiceInOneDay() {
        let stored = after([(.notFound, time(10, 9)), (.notFound, time(10, 18))], restaurant())
        #expect(stored?.notFoundDays == ["2026-12-10"])
    }

    @Test func theDayIsTheOneInThePhonesTimeZone() {
        // 11 pm in New York is already the next day in London.
        let london = calendar(in: TimeZone(identifier: "Europe/London")!)
        let start = restaurant()
        var expected = start
        expected.notFoundDays = ["2026-12-11"]

        #expect(decide(.notFound, for: start, at: time(10, 23), calendar: london) == .update(expected))
    }

    @Test func aPhoneOnAnotherCalendarWritesTheSameDay() {
        let stored = after([(.notFound, time(10, 9))], restaurant())!

        #expect(
            decide(.notFound, for: stored, at: time(10, 18), calendar: calendar(.buddhist)) == .unchanged)
    }

    // MARK: restaurant-entries "Remove restaurants whose place no longer exists"

    @Test func notFoundOnOneDayOnly() {
        let start = restaurant()
        var expected = start
        expected.notFoundDays = ["2026-12-10"]

        #expect(decide(.notFound, for: start, at: time(10, 12)) == .update(expected))
    }

    @Test func notFoundOn3SeparateDays() {
        // The days needn't be in a row.
        let two = after([(.notFound, time(3, 12)), (.notFound, time(10, 12))], restaurant())!
        #expect(two.notFoundDays.count == 2)
        #expect(decide(.notFound, for: two, at: time(20, 12)) == .delete(two.id))
    }

    @Test func foundInBetween() {
        let stored = after(
            [
                (.notFound, time(10, 12)), (.notFound, time(11, 12)),
                (.success(currentPlaceID: "old"), time(12, 12)), (.notFound, time(13, 12)),
            ], restaurant())

        #expect(stored?.notFoundDays == ["2026-12-13"])
    }

    // MARK: storage-sync ""Not found" days shared through iCloud"

    @Test func daysOnTwoDevices() {
        // The phone counts two days, and its record syncs to the iPad.
        let synced = after([(.notFound, time(10, 12)), (.notFound, time(11, 12))], restaurant())!

        #expect(decide(.notFound, for: synced, at: time(12, 12)) == .delete(synced.id))
    }

    @Test func successOnAnotherDevice() {
        let onPhone = after([(.notFound, time(10, 12)), (.notFound, time(11, 12))], restaurant())!
        // The iPad has the same record, and finds the place. Its change is the later one, so it wins.
        let synced = after([(.success(currentPlaceID: "old"), time(11, 18))], onPhone)!

        #expect(synced.notFoundDays == [])
        #expect(after([(.notFound, time(12, 12))], synced)?.notFoundDays == ["2026-12-12"])
    }
}
