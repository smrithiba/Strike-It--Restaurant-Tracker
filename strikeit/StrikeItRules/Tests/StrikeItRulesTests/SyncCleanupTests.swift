import Foundation
import Testing
@testable import StrikeItRules

/// The whole cleanup, run on one device's records. Each test named after a storage-sync scenario.
struct SyncCleanupTests {
    private let day = Date(timeIntervalSince1970: 1_800_000_000)
    private let cleanupTime = Date(timeIntervalSince1970: 1_900_000_000)

    /// What one device holds.
    private struct Device {
        var bowls: [BowlRecord] = []
        var restaurants: [RestaurantRecord] = []
        var deletedBowls: [DeletedBowlRecord] = []
    }

    private func decide(_ device: Device) -> SyncCleanup.Decisions {
        SyncCleanup.decide(
            bowls: device.bowls, restaurants: device.restaurants, deletedBowls: device.deletedBowls,
            time: cleanupTime)
    }

    private func apply(_ decisions: SyncCleanup.Decisions, to device: Device) -> Device {
        var result = device
        result.bowls.removeAll { decisions.removedBowls.contains($0.id) }
        result.bowls = result.bowls.map { bowl in decisions.updatedBowls.first { $0.id == bowl.id } ?? bowl }
        result.restaurants.removeAll { decisions.deletedRestaurants.contains($0.id) }
        result.restaurants = result.restaurants.map { restaurant in
            decisions.updatedRestaurants.first { $0.id == restaurant.id } ?? restaurant
        }
        result.deletedBowls += decisions.mergedRecords
        return result
    }

    /// Runs the cleanup, and checks that running it again on the result changes nothing.
    private func clean(_ device: Device, sourceLocation: SourceLocation = #_sourceLocation) -> Device {
        let result = apply(decide(device), to: device)
        #expect(decide(result) == .init(), sourceLocation: sourceLocation)
        return result
    }

    private func bowl(
        _ name: String, key: String? = nil, created: TimeInterval = 0, renamed: TimeInterval? = nil
    ) -> BowlRecord {
        BowlRecord(
            createdAt: day.addingTimeInterval(created), name: name, startingKey: key, order: 0,
            lastRenamedAt: renamed.map { day.addingTimeInterval($0) })
    }

    private func restaurant(
        _ place: String, in bowl: BowlRecord, status: RestaurantStatus = .wantToGo, note: String? = nil,
        added: TimeInterval = 0, edited: TimeInterval? = nil
    ) -> RestaurantRecord {
        RestaurantRecord(
            placeID: place, status: status, bowlID: bowl.id, note: note, paletteEntry: 1,
            addedAt: day.addingTimeInterval(added), lastEditedAt: day.addingTimeInterval(edited ?? added))
    }

    private func record(of bowl: BowlRecord, _ reason: DeletedBowlRecord.Reason = .deleted) -> DeletedBowlRecord {
        DeletedBowlRecord(bowlID: bowl.id, startingKey: bowl.startingKey, reason: reason, time: day)
    }

    /// `entry` with `source`'s fields, keeping its own ID and added time.
    private func merged(_ entry: RestaurantRecord, taking source: RestaurantRecord) -> RestaurantRecord {
        var result = source
        result.id = entry.id
        result.addedAt = entry.addedAt
        return result
    }

    private func byID(_ restaurants: [RestaurantRecord]) -> [RestaurantRecord] {
        restaurants.sorted { $0.id.uuidString < $1.id.uuidString }
    }

    // MARK: Merge duplicate restaurants created by sync

    @Test func samePlaceAddedOnTwoDevices() {
        let dinner = bowl("dinner")
        let brunch = bowl("brunch")
        let phone = restaurant("p", in: dinner, status: .wantToGo, note: "phone")
        let pad = restaurant("p", in: brunch, status: .wouldGoBack, note: "iPad", added: 100)

        let result = clean(Device(bowls: [dinner, brunch], restaurants: [phone, pad]))

        #expect(result.restaurants == [merged(phone, taking: pad)])
    }

    @Test func olderEntryEditedLater() {
        let dinner = bowl("dinner")
        let older = restaurant("p", in: dinner, status: .wouldGoBack, edited: 200)
        let newer = restaurant("p", in: dinner, added: 100)

        #expect(clean(Device(bowls: [dinner], restaurants: [newer, older])).restaurants == [older])
    }

    @Test func newerCopyIsInADeletedBowl() {
        let dinner = bowl("dinner")
        let brunch = bowl("brunch")
        let kept = restaurant("p", in: dinner)
        let inBrunch = restaurant("p", in: brunch, added: 100)
        let entries = [kept, inBrunch]
        // The phone, which deleted brunch, and the iPad once the delete arrives, with or without
        // the brunch bowl still there.
        for bowls in [[dinner], [dinner, brunch]] {
            let result = clean(Device(bowls: bowls, restaurants: entries, deletedBowls: [record(of: brunch)]))
            #expect(result.restaurants == [kept])
        }
    }

    @Test func restaurantMergedOnTwoDevicesBeforeTheySync() {
        let dinner = bowl("dinner")
        let older = restaurant("p", in: dinner)
        let newer = restaurant("p", in: dinner, added: 100)
        var edited = newer
        edited.status = .wouldGoBack
        edited.lastEditedAt = day.addingTimeInterval(200)

        let phoneDecisions = decide(Device(bowls: [dinner], restaurants: [older, edited]))
        let padDecisions = decide(Device(bowls: [dinner], restaurants: [older, newer]))
        var phone = apply(phoneDecisions, to: Device(bowls: [dinner], restaurants: [older, edited]))
        var pad = apply(padDecisions, to: Device(bowls: [dinner], restaurants: [older, newer]))
        // Sync: each gets the other's deletions, and the iPad gets the phone's newer kept entry.
        phone.restaurants.removeAll { padDecisions.deletedRestaurants.contains($0.id) }
        pad.restaurants.removeAll { phoneDecisions.deletedRestaurants.contains($0.id) }
        #expect(pad.restaurants.map(\.id) == [older.id])
        pad.restaurants = phone.restaurants

        for device in [phone, pad] {
            #expect(clean(device).restaurants == [merged(older, taking: edited)])
        }
    }

    // MARK: Hidden restaurants wait to be merged

    @Test func newestEntrysBowlTurnsOutToBeDeleted() {
        let dinner = bowl("dinner")
        let brunch = bowl("brunch")
        let phone = restaurant("p", in: dinner)
        let pad = restaurant("p", in: brunch, status: .wouldGoBack, added: 100)
        var device = Device(bowls: [dinner], restaurants: [phone])

        // The iPad's entry arrives first; nothing says yet that brunch was deleted.
        device.restaurants.append(pad)
        device = clean(device)
        #expect(device.restaurants == [phone, pad])

        device.deletedBowls.append(record(of: brunch))
        device = clean(device)
        #expect(device.restaurants == [phone])
    }

    @Test func newestEntrysBowlArrives() {
        let dinner = bowl("dinner")
        let brunch = bowl("brunch")
        let phone = restaurant("p", in: dinner)
        let pad = restaurant("p", in: brunch, status: .wouldGoBack, added: 100)
        var device = Device(bowls: [dinner], restaurants: [phone])

        // The iPad's entry arrives before its bowl.
        device.restaurants.append(pad)
        device = clean(device)
        #expect(device.restaurants == [phone, pad])

        device.bowls.append(brunch)
        device = clean(device)
        #expect(device.restaurants == [merged(phone, taking: pad)])
        #expect(device.restaurants.map(\.bowlID) == [brunch.id])
        #expect(device.restaurants.map(\.status) == [.wouldGoBack])
    }

    // MARK: Merge duplicate starting bowls

    @Test func twoCafeBowlsAfterSync() {
        let first = StartingBowl.records(createdAt: day, missingFrom: [])
        let second = StartingBowl.records(createdAt: day.addingTimeInterval(100), missingFrom: [])
        let restaurants = (first + second).enumerated().map { restaurant("p\($0.offset)", in: $0.element) }

        let result = clean(Device(bowls: second + first, restaurants: restaurants))

        #expect(Set(result.bowls) == Set(first))
        #expect(result.restaurants.map(\.bowlID) == (first + first).map(\.id))
    }

    @Test func renamedOnOneDevice() {
        let plain = bowl("dessert", key: "dessert")
        let sweets = bowl("sweets", key: "dessert", created: 100, renamed: 200)

        let result = clean(Device(bowls: [sweets, plain]))

        #expect(result.bowls.map(\.id) == [plain.id])
        #expect(result.bowls.map(\.name) == ["sweets"])
    }

    @Test func restaurantsMovedByAMerge() {
        let cafe = bowl("café", key: "cafe")
        let copy = bowl("café", key: "cafe", created: 100)
        let moves = restaurant("p", in: copy, note: "note", edited: 50)
        var expected = moves
        expected.bowlID = cafe.id

        #expect(clean(Device(bowls: [cafe, copy], restaurants: [moves])).restaurants == [expected])
    }

    @Test func userCreatedBowlsWithTheSameName() {
        let phone = bowl("brunch")
        let pad = bowl("brunch", created: 100)
        let device = Device(bowls: [phone, pad], restaurants: [restaurant("a", in: phone), restaurant("b", in: pad)])
        #expect(decide(device) == .init())
    }

    @Test func bowlMergedOnTwoDevicesBeforeTheySync() {
        let cafe = bowl("café", key: "cafe")
        let copy = bowl("café", key: "cafe", created: 100)
        var coffee = copy
        coffee.name = "coffee"
        coffee.lastRenamedAt = day.addingTimeInterval(200)
        let restaurants = [restaurant("a", in: cafe), restaurant("b", in: copy)]

        let phoneDecisions = decide(Device(bowls: [cafe, coffee], restaurants: restaurants))
        let padDecisions = decide(Device(bowls: [cafe, copy], restaurants: restaurants))
        var phone = apply(phoneDecisions, to: Device(bowls: [cafe, coffee], restaurants: restaurants))
        var pad = apply(padDecisions, to: Device(bowls: [cafe, copy], restaurants: restaurants))
        phone.bowls.removeAll { padDecisions.removedBowls.contains($0.id) }
        pad.bowls.removeAll { phoneDecisions.removedBowls.contains($0.id) }
        // The iPad didn't write the kept copy, so the phone's write is the only one to sync.
        #expect(pad.bowls.map(\.id) == [cafe.id])
        #expect(padDecisions.updatedBowls == [])
        pad.bowls = phone.bowls

        for device in [phone, pad] {
            let result = clean(device)
            #expect(result.bowls.map(\.id) == [cafe.id])
            #expect(result.bowls.map(\.name) == ["coffee"])
            #expect(result.restaurants.map(\.bowlID) == [cafe.id, cafe.id])
        }
    }

    // MARK: Breaking ties in merges

    @Test func twoCafeCopiesNeverRenamed() {
        let original = bowl("café", key: "cafe", created: -30 * 86_400)
        let fresh = bowl("café", key: "cafe")
        let added = restaurant("p", in: fresh)

        let result = clean(Device(bowls: [fresh, original], restaurants: [added]))

        #expect(result.bowls == [original])
        #expect(result.restaurants.map(\.bowlID) == [original.id])
    }

    @Test func sameCreatedTime() {
        let copies = [bowl("café", key: "cafe"), bowl("café", key: "cafe")]
        let lowest = copies.map(\.id).min { $0.uuidString < $1.uuidString }!
        for bowls in [copies, copies.reversed()] {
            #expect(clean(Device(bowls: bowls)).bowls.map(\.id) == [lowest])
        }
    }

    // MARK: Deleted bowls and missing bowls, through the whole cleanup

    @Test func newDeviceAfterADelete() {
        let old = bowl("drinks", key: "drinks")
        let fresh = bowl("drinks", key: "drinks", created: 100)
        #expect(clean(Device(bowls: [fresh])).bowls == [fresh])
        #expect(clean(Device(bowls: [fresh], deletedBowls: [record(of: old)])).bowls == [])
    }

    @Test func renamedThenDeleted() {
        let renamed = bowl("bars", key: "drinks", renamed: 10)
        let fresh = bowl("drinks", key: "drinks", created: 100)
        #expect(clean(Device(bowls: [fresh], deletedBowls: [record(of: renamed)])).bowls == [])
    }

    @Test func ownBowlWithTheSameName() {
        let old = bowl("drinks", key: "drinks")
        let own = bowl("drinks")
        let device = Device(bowls: [own], restaurants: [restaurant("p", in: own)], deletedBowls: [record(of: old)])
        #expect(decide(device) == .init())
    }

    @Test func restaurantArrivesBeforeItsBowl() {
        let brunch = bowl("brunch")
        let early = restaurant("p", in: brunch)
        #expect(decide(Device(restaurants: [early])) == .init())
        #expect(decide(Device(bowls: [brunch], restaurants: [early])) == .init())
    }

    @Test func bowlDeletedOnAnotherDevice() {
        let brunch = bowl("brunch")
        let late = restaurant("p", in: brunch)
        for bowls in [[brunch], []] {
            let device = Device(bowls: bowls, restaurants: [late], deletedBowls: [record(of: brunch)])
            let result = clean(device)
            #expect(result.bowls == [])
            #expect(result.restaurants == [])
        }
    }

    @Test func addedToADeletedStartingBowlsFreshCopy() {
        let old = bowl("drinks", key: "drinks")
        let fresh = bowl("drinks", key: "drinks", created: 100)
        let added = restaurant("p", in: fresh)
        let result = clean(Device(bowls: [fresh], restaurants: [added], deletedBowls: [record(of: old)]))
        #expect(result.bowls == [])
        #expect(result.restaurants == [])
    }

    @Test func restaurantAddedToACopyJustBeforeAMerge() {
        let cafe = bowl("café", key: "cafe")
        let copy = bowl("café", key: "cafe", created: 100)
        let late = restaurant("p", in: copy)
        var expected = late
        expected.bowlID = cafe.id

        let result = clean(Device(bowls: [cafe], restaurants: [late], deletedBowls: [record(of: copy, .merged)]))

        #expect(result.restaurants == [expected])
    }

    @Test func survivingBowlStays() {
        let cafe = bowl("café", key: "cafe")
        let copy = bowl("café", key: "cafe", created: 100)
        let result = clean(Device(bowls: [cafe, copy]))
        #expect(result.bowls == [cafe])
        #expect(result.deletedBowls == [
            DeletedBowlRecord(bowlID: copy.id, startingKey: "cafe", reason: .merged, time: cleanupTime)
        ])
    }

    @Test func cafeMergedThenDeleted() {
        let cafe = bowl("café", key: "cafe")
        let copy = bowl("café", key: "cafe", created: 100)
        let late = restaurant("p", in: copy)
        let device = Device(restaurants: [late], deletedBowls: [record(of: copy, .merged), record(of: cafe)])
        #expect(clean(device).restaurants == [])
    }

    // MARK: Everything together

    /// Both devices made the starting bowls and added restaurants, some the same place.
    private func twoDevices() -> (device: Device, expected: Device) {
        let phone = StartingBowl.records(createdAt: day, missingFrom: [])
        let pad = StartingBowl.records(createdAt: day.addingTimeInterval(1000), missingFrom: [])
        let (cafe, dinner, drinks) = (phone[0], phone[1], phone[5])
        var coffee = pad[0]
        coffee.name = "coffee"
        coffee.lastRenamedAt = day.addingTimeInterval(1500)

        let onlyPhone = restaurant("phone-only", in: cafe, added: 10)
        let onlyPad = restaurant("pad-only", in: pad[1], added: 1100)
        let samePhone = restaurant("same", in: dinner, note: "phone", added: 20)
        let samePad = restaurant("same", in: coffee, status: .wouldGoBack, note: "iPad", added: 1200)
        // The iPad's copy of this place is in drinks, which the phone deleted.
        let goneKept = restaurant("gone", in: dinner, added: 30)
        let goneNewer = restaurant("gone", in: pad[5], added: 1300)

        let device = Device(
            bowls: phone.filter { $0.id != drinks.id } + [coffee] + pad.dropFirst(),
            restaurants: [onlyPhone, onlyPad, samePhone, samePad, goneKept, goneNewer],
            deletedBowls: [record(of: drinks)])

        var keptCafe = coffee
        keptCafe.id = cafe.id
        keptCafe.createdAt = cafe.createdAt
        var movedPad = onlyPad
        movedPad.bowlID = dinner.id
        var same = merged(samePhone, taking: samePad)
        same.bowlID = cafe.id
        let expected = Device(
            bowls: [keptCafe] + phone[1...4],
            restaurants: [onlyPhone, movedPad, same, goneKept])
        return (device, expected)
    }

    @Test func twoDevicesEndInTheExpectedState() {
        let (device, expected) = twoDevices()

        let result = clean(device)

        #expect(Set(result.bowls) == Set(expected.bowls))
        #expect(result.bowls.count == expected.bowls.count)
        #expect(byID(result.restaurants) == byID(expected.restaurants))
        // The five iPad copies other than drinks, which was removed as deleted.
        #expect(result.deletedBowls.filter { $0.reason == .merged }.count == 5)
    }

    @Test func inputOrderNeverChangesTheResult() {
        let device = twoDevices().device
        let expected = decide(device)
        for _ in 0..<50 {
            let shuffled = Device(
                bowls: device.bowls.shuffled(), restaurants: device.restaurants.shuffled(),
                deletedBowls: device.deletedBowls.shuffled())
            #expect(decide(shuffled) == expected)
        }
    }
}
