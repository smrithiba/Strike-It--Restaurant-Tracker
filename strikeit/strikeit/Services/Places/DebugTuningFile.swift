#if DEBUG
import Foundation

/// How long the requests that ended one way took.
nonisolated struct DebugOutcomeTimes: Codable, Equatable, Sendable {
    var outcome: String
    var count: Int
    var median: Double
    var longest: Double

    /// One entry for each outcome among the requests, by name.
    static func of(_ requests: [DebugLookupRequest]) -> [DebugOutcomeTimes] {
        Dictionary(grouping: requests, by: \.outcome)
            .map { outcome, requests in
                let times = requests.map(\.seconds).sorted()
                let middle = times.count / 2
                let median = times.count.isMultiple(of: 2)
                    ? (times[middle - 1] + times[middle]) / 2
                    : times[middle]
                return DebugOutcomeTimes(
                    outcome: outcome, count: times.count, median: median, longest: times[times.count - 1])
            }
            .sorted { $0.outcome < $1.outcome }
    }
}

/// One tuning run, or one slow recheck (design.md D6).
nonisolated struct DebugTuningResult: Codable, Equatable, Sendable {
    var date: Date
    var size: Int
    var atOnce: Int
    var seconds: Double
    var throttles: Int
    /// Lookups that ended any other way than success: a run with many of these isn't a fair time.
    var failures: [String: Int]
    /// "Wi-Fi", "cellular" and so on.
    var network: String
    /// The app went to the background during the run, so its time can't be used.
    var interrupted: Bool

    // Missing from results saved before tasks.md 2.6c, so each must stay optional.

    /// The IDs whose lookup didn't succeed in the end, by how it ended.
    var failedIDs: [String: [String]]? = nil
    /// Every request sent to Apple, retries included.
    var requestTimes: [DebugOutcomeTimes]? = nil
    /// For a run, the requests that didn't succeed; for a recheck, every request.
    var requests: [DebugLookupRequest]? = nil
    /// For a recheck, the date of the run whose "not found" IDs it asked again.
    var recheckOf: Date? = nil
}

/// What the tuning screen keeps on the phone, in a plain file outside the store: the test place
/// IDs (never any details, D1) and the results, which are gathered over two days.
nonisolated struct DebugTuningFile: Sendable {
    nonisolated struct Contents: Codable, Equatable, Sendable {
        var placeIDs: [String] = []
        var results: [DebugTuningResult] = []
    }

    let url: URL

    static var onThisPhone: DebugTuningFile {
        DebugTuningFile(url: URL.applicationSupportDirectory.appending(path: "DebugTuning.json"))
    }

    /// Empty if there is no file yet.
    func read() throws -> Contents {
        guard FileManager.default.fileExists(atPath: url.path) else { return Contents() }
        return try JSONDecoder().decode(Contents.self, from: Data(contentsOf: url))
    }

    func write(_ contents: Contents) throws {
        try FileManager.default.createDirectory(
            at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
        try JSONEncoder().encode(contents).write(to: url, options: .atomic)
    }
}
#endif
