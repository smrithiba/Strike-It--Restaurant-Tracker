import Foundation
import Observation
import OSLog
import StrikeItRules
import SwiftUI

/// Looks up every saved restaurant's place through the queue and keeps the answers, in memory only
/// (design.md D1). Each answer goes through the "not found" rules to the store.
///
/// Details and outcomes go by place ID, so two entries for one place share a lookup.
@Observable
final class PlaceLookups {
    /// How the latest lookup of a place ended, or where it is now.
    enum Outcome: Equatable {
        case waiting
        case found
        case notFound
        /// Apple throttled it; the queue will ask again.
        case throttled
        case serverError
        case noConnection
        case otherFailure
    }

    /// Back after this long in the background, every place is looked up again.
    static let longBreak: TimeInterval = 24 * 60 * 60

    private static let log = Logger(subsystem: "smrithiba.strikeit", category: "lookups")

    private var details: [String: PlaceDetails] = [:]
    private var outcomes: [String: Outcome] = [:]
    /// Goes up with every answer, which can have changed what is stored.
    private(set) var answerCount = 0
    /// True while the no-connection message should be up.
    private(set) var showsNoConnection = false
    /// Goes up each time the message shows, so a screen can tell one showing from the next.
    private(set) var noConnectionShowings = 0
    /// Told each time the message shows.
    @ObservationIgnored var onNoConnectionShown: () -> Void = {}
    /// Lookups already on their way at "Not now"; their failing doesn't bring the message back.
    @ObservationIgnored private var dismissed: Set<String> = []

    @ObservationIgnored private let store: any Store
    @ObservationIgnored private let queue: LookupQueue
    @ObservationIgnored private let calendar: Calendar
    @ObservationIgnored private let now: () -> Date

    /// Place IDs already looked up, or being looked up, this session.
    @ObservationIgnored private var asked: Set<String> = []
    @ObservationIgnored private var pending: Set<String> = []
    /// The restaurants the screen in view needs, first one first.
    @ObservationIgnored private var inView: [UUID] = []
    /// When every place was last queued; nil until the first time.
    @ObservationIgnored private var lastFullLookup: Date?
    @ObservationIgnored private var backgroundedAt: Date?

    init(
        store: any Store,
        queue: LookupQueue,
        calendar: Calendar = .autoupdatingCurrent,
        now: @escaping () -> Date = Date.init
    ) {
        self.store = store
        self.queue = queue
        self.calendar = calendar
        self.now = now
        queue.onThrottle = { [weak self] request in
            if case .place(let id) = request { self?.outcomes[id] = .throttled }
        }
    }

    // MARK: What screens ask

    /// Nil until a lookup succeeds, and again after a "not found".
    func details(forPlaceID placeID: String) -> PlaceDetails? {
        details[placeID]
    }

    func outcome(forPlaceID placeID: String) -> Outcome? {
        outcomes[placeID]
    }

    /// Those that can show, in the order given (matchbook-display).
    func showable(_ restaurants: [RestaurantRecord]) -> [RestaurantRecord] {
        restaurants.filter { details[$0.placeID] != nil }
    }

    /// Looks these up next, such as an opened bowl's, and first in any refresh from now on.
    func moveToFront(_ restaurantIDs: [UUID]) {
        inView = restaurantIDs
        lookUpNew()
        guard let restaurants = saved() else { return }
        let first = inViewFirst(restaurants).prefix { inView.contains($0.id) }
        queue.moveToFront(first.map { .place(id: $0.placeID) })
    }

    // MARK: The no-connection message

    /// Looks up the restaurants with no details. Those already showing aren't asked again.
    func retry() {
        showsNoConnection = false
        dismissed = []
        guard let restaurants = saved() else { return }
        for restaurant in inViewFirst(restaurants) where details[restaurant.placeID] == nil {
            lookUp(restaurant.placeID)
        }
    }

    /// "Not now": the message stays closed until a lookup asked for later fails, or the app
    /// returns while places are still missing for want of a connection.
    func dismissNoConnection() {
        showsNoConnection = false
        dismissed = pending
    }

    private func showNoConnection() {
        guard !showsNoConnection else { return }
        showsNoConnection = true
        noConnectionShowings += 1
        onNoConnectionShown()
    }

    private var isMissingPlacesForWantOfConnection: Bool {
        outcomes.contains { $0.value == .noConnection && details[$0.key] == nil }
    }

    // MARK: When to look up

    /// Looks up any saved restaurant not yet looked up this session, and forgets deleted ones.
    /// The first call, at launch, is all of them.
    func lookUpNew() {
        guard let restaurants = saved() else { return }
        if lastFullLookup == nil { lastFullLookup = now() }
        forget(allBut: Set(restaurants.map(\.placeID)))
        for restaurant in inViewFirst(restaurants) where !asked.contains(restaurant.placeID) {
            lookUp(restaurant.placeID)
        }
    }

    /// Looks every saved place up again. Each keeps its details until the new lookup answers.
    private func refresh() {
        guard let restaurants = saved() else { return }
        lastFullLookup = now()
        forget(allBut: Set(restaurants.map(\.placeID)))
        for restaurant in inViewFirst(restaurants) {
            lookUp(restaurant.placeID)
        }
    }

    /// Refreshes on return from a long break, or on a new day since every place was last queued.
    func scenePhaseChanged(to phase: ScenePhase) {
        switch phase {
        case .background:
            backgroundedAt = now()
        case .active:
            guard let left = backgroundedAt else { return }
            backgroundedAt = nil
            let isNewDay = lastFullLookup.map { !calendar.isDate($0, inSameDayAs: now()) } ?? true
            if isNewDay || now().timeIntervalSince(left) >= Self.longBreak {
                refresh()
            }
            // Places the refresh just asked for again are waiting, so they don't count here.
            if isMissingPlacesForWantOfConnection { showNoConnection() }
        default:
            break
        }
    }

    // MARK: Lookups

    private func lookUp(_ placeID: String) {
        asked.insert(placeID)
        dismissed.remove(placeID)
        // One already on its way will answer for this too.
        guard pending.insert(placeID).inserted else { return }
        outcomes[placeID] = .waiting
        queue.lookUp(placeID: placeID) { [weak self] result in
            self?.answered(result, forPlaceID: placeID)
        }
    }

    private func answered(_ result: PlaceResult<PlaceDetails>, forPlaceID placeID: String) {
        pending.remove(placeID)
        let wasDismissed = dismissed.remove(placeID) != nil
        defer { answerCount += 1 }
        guard let restaurants = saved() else { return }
        // Deleted while waiting: nothing to keep.
        let matching = restaurants.filter { $0.placeID == placeID }
        guard !matching.isEmpty else { return forget(placeID) }

        let outcome: LookupOutcome
        let kind: Outcome
        var found: PlaceDetails?
        switch result {
        case .success(let place):
            (outcome, kind, found) = (.success(currentPlaceID: place.placeID), .found, place)
        case .notFound:
            (outcome, kind) = (.notFound, .notFound)
            details[placeID] = nil
        case .throttled: (outcome, kind) = (.throttled, .throttled)
        case .serverError: (outcome, kind) = (.serverError, .serverError)
        case .noConnection: (outcome, kind) = (.noConnection, .noConnection)
        case .otherFailure: (outcome, kind) = (.otherFailure, .otherFailure)
        }

        var storedIDs: Set<String> = []
        for restaurant in matching {
            let decision = LookupRules.decide(outcome, for: restaurant, now: now(), calendar: calendar)
            var storedID = restaurant.placeID
            do {
                try store.apply(decision)
                if case .update(let changed) = decision { storedID = changed.placeID }
            } catch {
                Self.log.error("Could not save a lookup result: \(error)")
            }
            storedIDs.insert(storedID)
        }
        // Under Apple's new ID if the store took it, so it isn't asked for a second time.
        for id in storedIDs {
            asked.insert(id)
            outcomes[id] = kind
            if let found { details[id] = found }
        }
        if !storedIDs.contains(placeID) { forget(placeID) }
        if kind == .noConnection, !wasDismissed { showNoConnection() }
    }

    private func forget(_ placeID: String) {
        asked.remove(placeID)
        dismissed.remove(placeID)
        details[placeID] = nil
        outcomes[placeID] = nil
    }

    private func forget(allBut saved: Set<String>) {
        for placeID in asked.subtracting(saved) {
            forget(placeID)
        }
    }

    private func inViewFirst(_ restaurants: [RestaurantRecord]) -> [RestaurantRecord] {
        let byID = Dictionary(restaurants.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        let first = inView.compactMap { byID[$0] }
        let ids = Set(inView)
        return first + restaurants.filter { !ids.contains($0.id) }
    }

    /// Nil if the store can't be read; the next trigger tries again.
    private func saved() -> [RestaurantRecord]? {
        do {
            return try store.restaurants()
        } catch {
            Self.log.error("Could not read the restaurants: \(error)")
            return nil
        }
    }
}
