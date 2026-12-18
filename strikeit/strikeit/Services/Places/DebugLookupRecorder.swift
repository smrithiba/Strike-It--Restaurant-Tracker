#if DEBUG
import Foundation
import MapKit

/// An error as Apple sent it: domain and code, and the same for every error inside it
/// (tasks.md 2.6c).
nonisolated struct DebugAppleError: Codable, Equatable, Sendable {
    var domain: String
    var code: Int
    /// The error's other numbers, such as a code MapKit passes on from underneath. No text is
    /// kept, so nothing about a place can be.
    var numbers: [String: Int]
    var underlying: [DebugAppleError]

    init(_ error: any Error, depth: Int = 0) {
        let error = error as NSError
        domain = error.domain
        code = error.code
        numbers = error.userInfo.compactMapValues { $0 as? Int }
        // Limited, in case an error ever holds itself.
        underlying = depth < 5
            ? error.underlyingErrors.map { DebugAppleError($0, depth: depth + 1) }
            : []
    }

    /// Such as `MKErrorDomain 4, placemarkNotFound (underlying: NSURLErrorDomain -1001)`.
    var text: String {
        var text = "\(domain) \(code)"
        if let name = mapKitName { text += ", \(name)" }
        if !numbers.isEmpty {
            let list = numbers.sorted { $0.key < $1.key }.map { "\($0.key) \($0.value)" }
            text += " [\(list.joined(separator: ", "))]"
        }
        if !underlying.isEmpty {
            text += " (underlying: \(underlying.map(\.text).joined(separator: "; ")))"
        }
        return text
    }

    private var mapKitName: String? {
        guard domain == MKErrorDomain, code >= 0, let code = MKError.Code(rawValue: UInt(code))
        else { return nil }
        return switch code {
        case .unknown: "unknown"
        case .serverFailure: "serverFailure"
        case .loadingThrottled: "loadingThrottled"
        case .placemarkNotFound: "placemarkNotFound"
        case .directionsNotFound: "directionsNotFound"
        case .decodingFailed: "decodingFailed"
        @unknown default: nil
        }
    }
}

/// What the place service saw during one request, which its outcome alone doesn't say.
final class DebugLookupNote {
    var error: DebugAppleError?
    /// Apple couldn't read the place ID as an ID, so it was never asked.
    var unreadableID = false

    /// The note for the request being made now, if anything wants one.
    @TaskLocal nonisolated static var current: DebugLookupNote?
}

/// One request to Apple for a place.
nonisolated struct DebugLookupRequest: Codable, Equatable, Sendable {
    var placeID: String
    /// "success", "not found" and so on.
    var outcome: String
    var date: Date
    /// From sending to the answer, without any wait in the queue.
    var seconds: Double
    var error: DebugAppleError?
    var unreadableID: Bool

    static func name(of result: PlaceResult<PlaceDetails>) -> String {
        switch result {
        case .success: "success"
        case .notFound: "not found"
        case .throttled: "throttled"
        case .serverError: "server error"
        case .noConnection: "no connection"
        case .otherFailure: "other failure"
        }
    }
}

/// Keeps every place lookup sent through it, retries included. Sits between the lookup queue and
/// Apple, so neither has to change.
final class DebugLookupRecorder: PlaceService {
    private let base: any PlaceService
    private let now: () -> Date
    private let instant: () -> ContinuousClock.Instant
    private(set) var requests: [DebugLookupRequest] = []

    init(
        base: any PlaceService,
        now: @escaping () -> Date,
        instant: @escaping () -> ContinuousClock.Instant
    ) {
        self.base = base
        self.now = now
        self.instant = instant
    }

    func lookUp(placeID: String) async -> PlaceResult<PlaceDetails> {
        let note = DebugLookupNote()
        let date = now()
        let start = instant()
        let result = await DebugLookupNote.$current.withValue(note) {
            await base.lookUp(placeID: placeID)
        }
        requests.append(DebugLookupRequest(
            placeID: placeID, outcome: DebugLookupRequest.name(of: result), date: date,
            seconds: (instant() - start) / .seconds(1), error: note.error,
            unreadableID: note.unreadableID))
        return result
    }

    func suggestions(
        for text: String, scope: PlaceSearchScope, near: PlaceRegion?
    ) async -> PlaceResult<[PlaceSuggestion]> {
        await base.suggestions(for: text, scope: scope, near: near)
    }

    func search(
        for text: String, scope: PlaceSearchScope, near: PlaceRegion?
    ) async -> PlaceResult<PlaceSearchResults> {
        await base.search(for: text, scope: scope, near: near)
    }

    func routeDistance(
        from start: Coordinate, to end: Coordinate, by mode: TravelMode
    ) async -> PlaceResult<Double> {
        await base.routeDistance(from: start, to: end, by: mode)
    }
}
#endif
