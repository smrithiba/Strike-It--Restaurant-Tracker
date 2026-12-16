import Foundation
import OSLog
import StrikeItRules
import SwiftUI

/// Runs the sync cleanup when duplicates and deleted bowls can have arrived: at launch, on return
/// from the background and after an iCloud download (design.md A2). Never on a timer or after a save.
///
/// A pass runs on the main actor without suspending, so two never run at the same time.
final class SyncCleanupRunner {
    private static let log = Logger(subsystem: "smrithiba.strikeit", category: "cleanup")

    private let store: any Store
    /// The run that requests are waiting for; nil once it has started.
    private var scheduled: Task<Void, Never>?
    private var wasInBackground = false
    /// Called after every pass, failed ones too, since a download can have brought new records.
    var afterRun: (() -> Void)?

    #if DEBUG
    /// Told of each return from the background and each run, for the debug screen.
    var debugObserver: ((DebugCleanupEvent) -> Void)?
    #endif

    init(store: any Store) {
        self.store = store
        store.observeDownloads { [weak self] event in
            if event == .finished(succeeded: true) {
                self?.request()
            }
        }
    }

    /// Asks for a run soon. Requests made before it starts share it, including any that arrive
    /// while an earlier run is going, so those cause one more run and not one each.
    func request() {
        guard scheduled == nil else { return }
        scheduled = Task {
            scheduled = nil
            run()
        }
    }

    /// One pass, right away. A failed one changes nothing, and the next trigger tries again.
    func run() {
        defer { afterRun?() }
        do {
            let bowls = try store.bowls()
            let restaurants = try store.restaurants()
            let decisions = SyncCleanup.decide(
                bowls: bowls, restaurants: restaurants, deletedBowls: try store.deletedBowls(), time: .now)
            try store.apply(decisions)
            #if DEBUG
            debugObserver?(.ran(bowls: bowls, restaurants: restaurants, decisions: decisions))
            #endif
        } catch {
            Self.log.error("Sync cleanup failed: \(error)")
            #if DEBUG
            debugObserver?(.failed("\(error)"))
            #endif
        }
    }

    /// Coming back passes through inactive, and becoming inactive alone (Control Center, a call
    /// banner) isn't going to the background.
    func scenePhaseChanged(to phase: ScenePhase) {
        switch phase {
        case .background:
            wasInBackground = true
        case .active where wasInBackground:
            wasInBackground = false
            #if DEBUG
            debugObserver?(.returned)
            #endif
            request()
        default:
            break
        }
    }

    #if DEBUG
    /// For tests: returns once every requested run is done.
    func waitUntilIdle() async {
        while let scheduled {
            await scheduled.value
        }
    }
    #endif
}

#if DEBUG
/// What the runner tells the debug screen. `bowls` and `restaurants` are as they were before the run.
enum DebugCleanupEvent {
    case returned
    case ran(bowls: [BowlRecord], restaurants: [RestaurantRecord], decisions: SyncCleanup.Decisions)
    case failed(String)
}
#endif
