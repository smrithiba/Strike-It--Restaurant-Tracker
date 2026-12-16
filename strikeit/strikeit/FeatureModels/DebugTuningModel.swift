#if DEBUG
import Foundation
import Observation

/// The tuning screen's state (design.md D6, for check 2.7). It has no store, so a run can't save
/// anything. Nothing runs until a button asks for it.
@Observable
final class DebugTuningModel {
    static let sizes = [50, 200, 500]
    static let levels = [1, 2, 3, 5, 8]
    private static let poolSize = sizes.max()!

    private static let kinds = [
        "restaurants", "cafes", "bakeries", "bars", "pizza", "sushi",
        "tacos", "brunch", "ramen", "indian food", "thai food", "italian food",
    ]
    private static let cities: [(name: String, center: Coordinate)] = [
        ("New York", Coordinate(latitude: 40.7359, longitude: -73.9911)),
        ("San Francisco", Coordinate(latitude: 37.7749, longitude: -122.4194)),
        ("Chicago", Coordinate(latitude: 41.8819, longitude: -87.6278)),
        ("London", Coordinate(latitude: 51.5136, longitude: -0.1365)),
        ("Los Angeles", Coordinate(latitude: 34.0522, longitude: -118.2437)),
        ("Seattle", Coordinate(latitude: 47.6062, longitude: -122.3321)),
    ]

    /// The collections are the first 50, 200 and 500 of these, the same in every run.
    private(set) var placeIDs: [String] = []
    /// Oldest first.
    private(set) var results: [DebugTuningResult] = []
    /// What is running now; nil if nothing is.
    private(set) var activity: String?
    private(set) var message: String?

    private let places: any PlaceService
    private let file: DebugTuningFile
    private let network: () async -> String
    private let now: () -> Date
    private let instant: () -> ContinuousClock.Instant
    private let sleep: (Duration) async -> Void
    private var leftForegroundDuringRun = false

    init(
        places: any PlaceService,
        file: DebugTuningFile,
        network: @escaping () async -> String,
        now: @escaping () -> Date = Date.init,
        instant: @escaping () -> ContinuousClock.Instant = { ContinuousClock.now },
        sleep: @escaping (Duration) async -> Void = { try? await Task.sleep(for: $0) }
    ) {
        self.places = places
        self.file = file
        self.network = network
        self.now = now
        self.instant = instant
        self.sleep = sleep
        do {
            let contents = try file.read()
            placeIDs = contents.placeIDs
            results = contents.results
        } catch {
            message = "Could not read the saved IDs and results: \(error)"
        }
    }

    /// Asks Apple Maps itself, without the "not found" switch.
    static func onThisPhone() -> DebugTuningModel {
        DebugTuningModel(
            places: MapKitPlaceService(), file: .onThisPhone, network: DebugNetworkKind.current)
    }

    var isBusy: Bool { activity != nil }
    var hasEveryID: Bool { placeIDs.count >= Self.poolSize }

    func canRun(size: Int) -> Bool { !isBusy && placeIDs.count >= size }

    /// Searches several cities for several kinds of food places until there are enough IDs,
    /// keeping only the IDs. Run again, it carries on from those already collected.
    func collectIDs() async {
        guard !isBusy, !hasEveryID else { return }
        activity = "Collecting IDs: \(placeIDs.count) of \(Self.poolSize)"
        message = nil
        defer { activity = nil }

        var known = Set(placeIDs)
        var failuresInARow = 0
        for kind in Self.kinds {
            for city in Self.cities {
                let region = PlaceRegion(center: city.center, latitudeSpan: 0.1, longitudeSpan: 0.1)
                var answer = await places.search(
                    for: "\(kind) in \(city.name)", scope: .foodAndDrink, near: region)
                var waits = 0
                while case .throttled = answer, waits < 3 {
                    waits += 1
                    await sleep(.seconds(30))
                    answer = await places.search(
                        for: "\(kind) in \(city.name)", scope: .foodAndDrink, near: region)
                }
                switch answer {
                case .success(let found):
                    failuresInARow = 0
                    for id in found.places.compactMap(\.placeID)
                    where placeIDs.count < Self.poolSize && known.insert(id).inserted {
                        placeIDs.append(id)
                    }
                    save()
                case .notFound:
                    // A search with no results.
                    failuresInARow = 0
                case .throttled, .serverError, .noConnection, .otherFailure:
                    failuresInARow += 1
                }
                activity = "Collecting IDs: \(placeIDs.count) of \(Self.poolSize)"
                if hasEveryID { return }
                if failuresInARow == 3 {
                    message = "Stopped after 3 searches in a row failed. Try again later."
                    return
                }
                await sleep(.seconds(1))
            }
        }
        message = "Every search is done, with only \(placeIDs.count) IDs."
    }

    /// Looks up one collection through a new queue, so nothing is already looked up.
    func run(size: Int, atOnce: Int) async {
        guard canRun(size: size) else { return }
        activity = "Running \(size) at \(atOnce) at once"
        message = nil
        leftForegroundDuringRun = false
        defer { activity = nil }

        let networkAtStart = await network()
        let counter = DebugThrottleCounter(base: places)
        var pacing = LookupPacing()
        pacing.requestsAtOnce = atOnce
        let queue = LookupQueue(places: counter, pacing: pacing, sleep: sleep)
        let ids = placeIDs.prefix(size)
        let date = now()
        let start = instant()

        // One task per lookup, so the queue has the whole collection waiting at once.
        var finished = 0
        let lookups = ids.map { id in
            Task {
                let failure = Self.failureName(await queue.lookUp(placeID: id))
                finished += 1
                activity = "Running \(size) at \(atOnce) at once: \(finished) finished"
                return failure
            }
        }
        var failures: [String: Int] = [:]
        for lookup in lookups {
            if let failure = await lookup.value { failures[failure, default: 0] += 1 }
        }

        let seconds = (instant() - start) / .seconds(1)
        let networkAtEnd = await network()
        results.append(DebugTuningResult(
            date: date, size: size, atOnce: atOnce, seconds: seconds, throttles: counter.throttles,
            failures: failures,
            network: networkAtStart == networkAtEnd ? networkAtStart : "\(networkAtStart), then \(networkAtEnd)",
            interrupted: leftForegroundDuringRun))
        save()
    }

    func leftForeground() {
        leftForegroundDuringRun = true
    }

    /// For copying into tasks.md.
    var resultsText: String {
        results.map(Self.line).joined(separator: "\n")
    }

    static func line(_ result: DebugTuningResult) -> String {
        let date = result.date.formatted(.dateTime.year().month().day().hour().minute())
        let seconds = result.seconds.formatted(.number.precision(.fractionLength(1)))
        var line = "\(date), \(result.network): \(result.size) places, \(result.atOnce) at once: "
            + "\(seconds) s, \(result.throttles) throttling errors"
        for (name, count) in result.failures.sorted(by: { $0.key < $1.key }) {
            line += ", \(count) \(name)"
        }
        if result.interrupted { line += " (interrupted: the app left the screen)" }
        return line
    }

    private static func failureName(_ result: PlaceResult<PlaceDetails>) -> String? {
        switch result {
        case .success: nil
        case .notFound: "not found"
        case .throttled: "throttled"
        case .serverError: "server error"
        case .noConnection: "no connection"
        case .otherFailure: "other failure"
        }
    }

    private func save() {
        do {
            try file.write(DebugTuningFile.Contents(placeIDs: placeIDs, results: results))
        } catch {
            message = "Could not save the IDs and results: \(error)"
        }
    }
}
#endif
