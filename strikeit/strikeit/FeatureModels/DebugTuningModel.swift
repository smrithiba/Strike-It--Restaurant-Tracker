#if DEBUG
import Foundation
import Observation

/// The tuning screen's state (design.md D6, for check 2.7). It has no store, so a run can't save
/// anything. Nothing runs until a button asks for it.
@Observable
final class DebugTuningModel {
    static let sizes = [50, 200, 500]
    static let levels = [1, 2, 3, 5, 8]
    static let recheckGap = Duration.seconds(1)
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
        let recorder = DebugLookupRecorder(base: counter, now: now, instant: instant)
        var pacing = LookupPacing()
        pacing.requestsAtOnce = atOnce
        let queue = LookupQueue(places: recorder, pacing: pacing, sleep: sleep)
        let ids = placeIDs.prefix(size)
        let date = now()
        let start = instant()

        // One task per lookup, so the queue has the whole collection waiting at once.
        var finished = 0
        let lookups = ids.map { id in
            Task {
                let outcome = DebugLookupRequest.name(of: await queue.lookUp(placeID: id))
                finished += 1
                activity = "Running \(size) at \(atOnce) at once: \(finished) finished"
                return (id: id, outcome: outcome)
            }
        }
        var failedIDs: [String: [String]] = [:]
        for lookup in lookups {
            let end = await lookup.value
            if end.outcome != "success" { failedIDs[end.outcome, default: []].append(end.id) }
        }

        let seconds = (instant() - start) / .seconds(1)
        let networkAtEnd = await network()
        results.append(DebugTuningResult(
            date: date, size: size, atOnce: atOnce, seconds: seconds, throttles: counter.throttles,
            failures: failedIDs.mapValues(\.count),
            network: Self.network(from: networkAtStart, to: networkAtEnd),
            interrupted: leftForegroundDuringRun,
            failedIDs: failedIDs,
            requestTimes: DebugOutcomeTimes.of(recorder.requests),
            requests: recorder.requests.filter { $0.outcome != "success" }))
        save()
    }

    /// The last run that isn't itself a recheck.
    private var lastRun: DebugTuningResult? {
        results.last { $0.recheckOf == nil }
    }

    /// The last run's "not found" IDs; none for a run saved without them.
    var recheckIDs: [String] {
        lastRun?.failedIDs?["not found"] ?? []
    }

    var canRecheck: Bool { !isBusy && !recheckIDs.isEmpty }

    /// Asks Apple again for those IDs, one at a time with a gap, and without the queue, so each
    /// answer is kept as it came.
    func recheck() async {
        guard canRecheck, let run = lastRun else { return }
        let ids = recheckIDs
        activity = "Looking up again: 0 of \(ids.count)"
        message = nil
        leftForegroundDuringRun = false
        defer { activity = nil }

        let networkAtStart = await network()
        let counter = DebugThrottleCounter(base: places)
        let recorder = DebugLookupRecorder(base: counter, now: now, instant: instant)
        let date = now()
        let start = instant()

        var failedIDs: [String: [String]] = [:]
        for (index, id) in ids.enumerated() {
            if index > 0 { await sleep(Self.recheckGap) }
            let outcome = DebugLookupRequest.name(of: await recorder.lookUp(placeID: id))
            if outcome != "success" { failedIDs[outcome, default: []].append(id) }
            activity = "Looking up again: \(index + 1) of \(ids.count)"
        }

        let seconds = (instant() - start) / .seconds(1)
        let networkAtEnd = await network()
        results.append(DebugTuningResult(
            date: date, size: ids.count, atOnce: 1, seconds: seconds, throttles: counter.throttles,
            failures: failedIDs.mapValues(\.count),
            network: Self.network(from: networkAtStart, to: networkAtEnd),
            interrupted: leftForegroundDuringRun,
            failedIDs: failedIDs,
            requestTimes: DebugOutcomeTimes.of(recorder.requests),
            requests: recorder.requests,
            recheckOf: run.date))
        save()
    }

    func leftForeground() {
        leftForegroundDuringRun = true
    }

    /// For copying into tasks.md.
    var resultsText: String {
        results.indices.map(text).joined(separator: "\n")
    }

    /// One result: the line for the run, then what Apple sent.
    func text(at index: Int) -> String {
        let result = results[index]
        var lines = [Self.line(result)]
        if let times = result.requestTimes {
            let list = times.map { times in
                "\(times.outcome) \(times.count) (median \(Self.milliseconds(times.median)), "
                    + "longest \(Self.milliseconds(times.longest)))"
            }
            lines.append("  requests: " + list.joined(separator: "; "))
        }
        lines += Self.errorLines(result.requests ?? [])
        if let repeats = repeatLine(at: index) { lines.append(repeats) }
        return lines.joined(separator: "\n")
    }

    /// The IDs that didn't succeed, run by run, and those a recheck found.
    var failedIDsText: String {
        results.compactMap { result -> String? in
            var groups = result.failedIDs ?? [:]
            if result.recheckOf != nil {
                groups["success"] = result.requests?.filter { $0.outcome == "success" }.map(\.placeID)
            }
            let lines = groups.filter { !$0.value.isEmpty }.sorted { $0.key < $1.key }
                .map { "  \($0.key) (\($0.value.count)): \($0.value.joined(separator: " "))" }
            return lines.isEmpty ? nil : ([Self.line(result)] + lines).joined(separator: "\n")
        }
        .joined(separator: "\n")
    }

    static func line(_ result: DebugTuningResult) -> String {
        let seconds = result.seconds.formatted(.number.precision(.fractionLength(1)))
        var line = "\(dateText(result.date)), \(result.network): "
        if let run = result.recheckOf {
            line += "recheck of the \(dateText(run)) run: \(result.size) places, one at a time: "
        } else {
            line += "\(result.size) places, \(result.atOnce) at once: "
        }
        line += "\(seconds) s, \(result.throttles) throttling errors"
        for (name, count) in result.failures.sorted(by: { $0.key < $1.key }) {
            line += ", \(count) \(name)"
        }
        if result.interrupted { line += " (interrupted: the app left the screen)" }
        return line
    }

    /// Each different answer from Apple that wasn't a success, and how many requests got it.
    private static func errorLines(_ requests: [DebugLookupRequest]) -> [String] {
        var counts: [String: Int] = [:]
        for request in requests where request.outcome != "success" {
            let detail = if request.unreadableID {
                "place ID unreadable, Apple not asked"
            } else {
                request.error?.text ?? "no error from Apple"
            }
            counts["\(request.outcome): \(detail)", default: 0] += 1
        }
        return counts.sorted { $0.key < $1.key }.map { "  \($0.value) × \($0.key)" }
    }

    /// How many of a run's "not found" IDs the run of the same size before it also didn't find.
    private func repeatLine(at index: Int) -> String? {
        let result = results[index]
        guard result.recheckOf == nil, let ids = result.failedIDs?["not found"], !ids.isEmpty,
              let previous = results[..<index].last(where: { $0.recheckOf == nil && $0.size == result.size })
        else { return nil }
        guard let earlier = previous.failedIDs else {
            return "  the previous \(result.size) run kept no IDs to compare"
        }
        let again = Set(ids).intersection(earlier["not found"] ?? []).count
        return "  also not found in the previous \(result.size) run: \(again) of \(ids.count)"
    }

    private static func dateText(_ date: Date) -> String {
        date.formatted(.dateTime.year().month().day().hour().minute())
    }

    private static func milliseconds(_ seconds: Double) -> String {
        (seconds * 1000).formatted(.number.precision(.fractionLength(1))) + " ms"
    }

    private static func network(from start: String, to end: String) -> String {
        start == end ? start : "\(start), then \(end)"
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
