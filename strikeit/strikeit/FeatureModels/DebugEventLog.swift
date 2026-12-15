#if DEBUG
import Foundation
import Observation
import StrikeItRules

/// What has happened since launch, newest first, for the debug screen. Kept in memory only.
@Observable
final class DebugEventLog {
    struct Event: Identifiable {
        let id = UUID()
        let time: Date
        let text: String
    }

    private(set) var events: [Event] = []
    /// The result of the last iCloud check and when it ran; nil until one has.
    private(set) var iCloud: (status: String, time: Date)?
    /// Nil in test runs, which must never reach iCloud (design.md D5).
    private let checkICloud: (() async -> String)?

    init(checkICloud: (() async -> String)? = nil) {
        self.checkICloud = checkICloud
    }

    func record(_ text: String, time: Date = .now) {
        events.insert(Event(time: time, text: text), at: 0)
    }

    /// Records the store's downloads, and the runner's returns and runs.
    func watch(store: any Store, cleanup: SyncCleanupRunner) {
        store.observeDownloads { [weak self] event in
            switch event {
            case .started: self?.record("iCloud download started")
            case .finished(succeeded: true): self?.record("iCloud download finished: succeeded")
            case .finished(succeeded: false): self?.record("iCloud download finished: failed")
            }
        }
        cleanup.debugObserver = { [weak self] event in
            guard let self else { return }
            switch event {
            case .returned:
                record("Returned from background")
                checkICloudNow()
            case .ran(let bowls, let restaurants, let decisions):
                record(Self.summary(bowls: bowls, restaurants: restaurants, decisions: decisions))
            case .failed(let error):
                record("Cleanup failed: \(error)")
            }
        }
    }

    func checkICloudNow() {
        guard let checkICloud else { return }
        Task {
            iCloud = (await checkICloud(), .now)
        }
    }

    /// One line for each thing the run changed. `bowls` and `restaurants` are from before the run.
    static func summary(
        bowls: [BowlRecord], restaurants: [RestaurantRecord], decisions: SyncCleanup.Decisions
    ) -> String {
        let bowlNames = Dictionary(bowls.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        let before = Dictionary(restaurants.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        func bowl(_ id: UUID?) -> String {
            id.flatMap { bowlNames[$0] } ?? "a missing bowl"
        }
        func place(_ id: UUID) -> String {
            before[id].map { "\"\($0.placeID)\" in \(bowl($0.bowlID))" } ?? id.uuidString
        }

        let mergedBowls = Set(decisions.mergedRecords.map(\.bowlID))
        var lines: [String] = []
        for id in decisions.removedBowls.sorted(by: { $0.uuidString < $1.uuidString }) {
            lines.append("\(mergedBowls.contains(id) ? "Merged away" : "Removed deleted") bowl \(bowl(id))")
        }
        for updated in decisions.updatedBowls {
            lines.append("Bowl \(bowl(updated.id)) took a newer copy's fields, name \(updated.name)")
        }
        for updated in decisions.updatedRestaurants {
            guard let old = before[updated.id] else { continue }
            if old.bowlID != updated.bowlID {
                lines.append("Moved \(place(updated.id)) to \(bowl(updated.bowlID))")
            }
            var sameBowl = updated
            sameBowl.bowlID = old.bowlID
            if sameBowl != old {
                lines.append("Updated \(place(updated.id)) from a newer copy")
            }
        }
        for id in decisions.deletedRestaurants.sorted(by: { $0.uuidString < $1.uuidString }) {
            let why = decisions.mergedRestaurants.contains(id) ? "Merged away duplicate" : "Deleted with its bowl:"
            lines.append("\(why) \(place(id))")
        }
        return (["Cleanup ran: \(lines.isEmpty ? "no changes" : "")"] + lines).joined(separator: "\n")
    }
}
#endif
