#if DEBUG
import Foundation

/// One tuning run (design.md D6).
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
