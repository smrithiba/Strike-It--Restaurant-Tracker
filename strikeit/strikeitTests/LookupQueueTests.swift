#if DEBUG
import Foundation
import Testing
@testable import strikeit

/// The lookup queue (tasks.md 2.2). No test waits in real time or calls Apple Maps: the stand-in
/// answers, `HeldPlaces` decides when, and `FakeSleeper` stands in for every wait.
@MainActor
struct LookupQueueTests {
    private let standIn = StandInPlaceService()
    private let held: HeldPlaces
    private let sleeper = FakeSleeper()
    private let clock = FakeClock()

    init() {
        held = HeldPlaces(standIn)
    }

    private func makeQueue() -> LookupQueue {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return LookupQueue(
            places: held, calendar: calendar,
            now: { [clock] in clock.now }, sleep: { [sleeper] in await sleeper.sleep($0) })
    }

    // MARK: - Spec scenarios (place-lookup)

    @Test func bowlOpenedDuringLaunchLookups_thatBowlsPlacesAreLookedUpNext() async {
        let queue = makeQueue()
        let others = (1...6).map { "other\($0)" }
        let dessert = ["dessert1", "dessert2", "dessert3"]
        succeed(others + dessert)
        let answers = ask(queue, for: others + dessert)
        await settle()
        #expect(sent == ["other1", "other2", "other3"])

        queue.moveToFront(dessert.map { .place(id: $0) })
        for _ in 1...3 {
            held.releaseOldest()
            await settle()
        }

        #expect(Array(sent[3...]) == dessert)
        await finish(answers)
    }

    @Test func throttledDuringLaunch_remainingLookupsPauseAndResumeOnTheirOwn() async {
        let queue = makeQueue()
        let ids = ["a", "b", "c", "d", "e"]
        succeed(ids)
        standIn.lookups["a"] = [.throttled, .success(details("a"))]
        held.isHolding = false
        sleeper.wakesAtOnce = false
        let answers = ask(queue, for: ids)
        await settle()

        // Paused: what was already sent has finished, and nothing more goes out.
        #expect(sent == ["a", "b", "c"])
        #expect(!answers.hasAnswer(for: "a"))
        #expect(!answers.hasAnswer(for: "d"))
        #expect(sleeper.waits == [.seconds(2)])

        sleeper.wake()
        await finish(answers)

        #expect(sent == ["a", "b", "c", "a", "d", "e"])
        for id in ids {
            #expect(answers.result(for: id) == .success(details(id)))
        }
    }

    @Test func typingWhileLookupsRun_suggestionsDontWaitForQueuedLookups() async {
        let queue = makeQueue()
        let ids = ["a", "b", "c", "d", "e"]
        succeed(ids)
        let suggestion = PlaceSuggestion(title: "The Long Table", subtitle: "Main St")
        standIn.suggestionAnswers["long"] = [.success([suggestion])]
        let answers = ask(queue, for: ids)
        await settle()

        let result = await held.suggestions(for: "long", scope: .anything, near: nil)

        #expect(result == .success([suggestion]))
        #expect(standIn.requests.last == .suggestions("long", .anything, near: nil))
        #expect(sent == ["a", "b", "c"])
        #expect(!answers.hasAnswer(for: "a"))
        held.isHolding = false
        held.releaseAll()
        await finish(answers)
    }

    // MARK: - Pacing

    @Test func neverMoreThanThreeAtOnce() async {
        let queue = makeQueue()
        let ids = (1...10).map(String.init)
        succeed(ids)
        let answers = ask(queue, for: ids)
        await settle()

        while held.count > 0 {
            #expect(held.count <= 3)
            held.releaseOldest()
            await settle()
        }

        #expect(held.most == 3)
        #expect(sent == ids)
        await finish(answers)
    }

    @Test func throttlesInARow_doubleTheWait_upToSixtySeconds() async {
        let queue = makeQueue()
        standIn.lookups["a"] = Array(repeating: .throttled, count: 7) + [.success(details("a"))]
        held.isHolding = false

        let result = await queue.lookUp(placeID: "a")

        #expect(result == .success(details("a")))
        #expect(sleeper.waits == [2, 4, 8, 16, 32, 60, 60].map { .seconds($0) })
    }

    @Test func oneBurstOfThrottles_isOneWait() async {
        let queue = makeQueue()
        let ids = ["a", "b", "c"]
        for id in ids {
            standIn.lookups[id] = [.throttled, .success(details(id))]
        }
        sleeper.wakesAtOnce = false
        let answers = ask(queue, for: ids)
        await settle()

        held.releaseAll()
        await settle()

        #expect(sleeper.waits == [.seconds(2)])
        held.isHolding = false
        sleeper.wake()
        await finish(answers)
    }

    @Test func success_resetsTheWait() async {
        let queue = makeQueue()
        held.isHolding = false
        standIn.lookups["a"] = [.throttled, .throttled, .success(details("a"))]
        standIn.lookups["b"] = [.throttled, .success(details("b"))]

        _ = await queue.lookUp(placeID: "a")
        _ = await queue.lookUp(placeID: "b")

        #expect(sleeper.waits == [.seconds(2), .seconds(4), .seconds(2)])
    }

    @Test(arguments: [
        PlaceResult<PlaceDetails>.notFound, .serverError, .noConnection, .otherFailure,
    ])
    func anyAnswerButAThrottle_resetsTheWait(answer: PlaceResult<PlaceDetails>) async {
        let queue = makeQueue()
        held.isHolding = false
        standIn.lookups["a"] = [.throttled, answer]
        standIn.lookups["b"] = [.throttled, .success(details("b"))]

        _ = await queue.lookUp(placeID: "a")
        _ = await queue.lookUp(placeID: "b")

        // A server error is retried, after its own 2-second wait.
        let retries: [Duration] = answer == .serverError ? [.seconds(2), .seconds(2)] : []
        #expect(sleeper.waits == [.seconds(2)] + retries + [.seconds(2)])
    }

    // MARK: - Server errors

    @Test func serverError_isRetriedTwice_thenPassedBack() async {
        let queue = makeQueue()
        standIn.lookups["a"] = [.serverError]
        held.isHolding = false

        let result = await queue.lookUp(placeID: "a")

        #expect(result == .serverError)
        #expect(sent == ["a", "a", "a"])
        #expect(sleeper.waits == [.seconds(2), .seconds(2)])
    }

    @Test func serverErrorRetry_waitsBehindWhatsAlreadyWaiting_withoutHoldingItUp() async {
        let queue = makeQueue()
        let ids = ["a", "b", "c", "d"]
        succeed(ids)
        standIn.lookups["a"] = [.serverError, .success(details("a"))]
        sleeper.wakesAtOnce = false
        let answers = ask(queue, for: ids)
        await settle()

        held.releaseOldest()
        await settle()
        #expect(sent == ["a", "b", "c", "d"])

        held.isHolding = false
        held.releaseAll()
        await settle()
        #expect(sent == ["a", "b", "c", "d"])

        sleeper.wake()
        await finish(answers)
        #expect(sent == ["a", "b", "c", "d", "a"])
    }

    // MARK: - "Not found"

    @Test func notFoundID_isNotSentAgainThatDay_butIsTheNext() async {
        let queue = makeQueue()
        standIn.lookups["a"] = [.notFound]
        held.isHolding = false
        clock.now = date("2026-12-15T09:00:00Z")
        #expect(await queue.lookUp(placeID: "a") == .notFound)

        clock.now = date("2026-12-15T23:00:00Z")
        #expect(await queue.lookUp(placeID: "a") == .notFound)
        #expect(sent == ["a"])

        clock.now = date("2026-12-16T08:00:00Z")
        #expect(await queue.lookUp(placeID: "a") == .notFound)
        #expect(sent == ["a", "a"])
    }

    // MARK: - Passing answers back

    @Test(arguments: [PlaceResult<PlaceDetails>.noConnection, .otherFailure])
    func otherOutcomes_arePassedBackUnchanged(outcome: PlaceResult<PlaceDetails>) async {
        let queue = makeQueue()
        standIn.lookups["a"] = [outcome]
        held.isHolding = false

        #expect(await queue.lookUp(placeID: "a") == outcome)
        #expect(sent == ["a"])
        #expect(sleeper.waits.isEmpty)
    }

    @Test func routes_areQueuedAndThrottledLikeLookups() async {
        let queue = makeQueue()
        let start = Coordinate(latitude: 1, longitude: 2)
        let end = Coordinate(latitude: 3, longitude: 4)
        let route = StandInPlaceService.Route(start: start, end: end, mode: .walking)
        standIn.routes[route] = [.throttled, .success(900)]

        let result = await queue.routeDistance(from: start, to: end, by: .walking)

        #expect(result == .success(900))
        #expect(standIn.requests == [.route(route), .route(route)])
        #expect(sleeper.waits == [.seconds(2)])
    }

    @Test func sameIDAskedTwiceAtOnce_isSentOnce_andBothAreAnswered() async {
        let queue = makeQueue()
        succeed(["a"])
        let first = ask(queue, for: ["a"])
        let second = ask(queue, for: ["a"])
        await settle()

        held.releaseAll()
        await finish(first)
        await finish(second)

        #expect(sent == ["a"])
        #expect(first.result(for: "a") == .success(details("a")))
        #expect(second.result(for: "a") == .success(details("a")))
    }

    // MARK: - Helpers

    /// The place IDs sent to Apple, in order.
    private var sent: [String] {
        standIn.requests.compactMap {
            if case .lookUp(let id) = $0 { id } else { nil }
        }
    }

    private func details(_ id: String) -> PlaceDetails {
        PlaceDetails(placeID: id, coordinate: Coordinate(latitude: 1, longitude: 2))
    }

    private func succeed(_ ids: [String]) {
        for id in ids {
            standIn.lookups[id] = [.success(details(id))]
        }
    }

    private func date(_ text: String) -> Date {
        ISO8601DateFormatter().date(from: text)!
    }

    /// Asks for each ID in order, without waiting for the answers.
    private func ask(_ queue: LookupQueue, for ids: [String]) -> Answers {
        let answers = Answers()
        for id in ids {
            answers.tasks.append(Task {
                answers.results[id] = await queue.lookUp(placeID: id)
            })
        }
        return answers
    }

    /// Releases anything still held until every answer is in.
    private func finish(_ answers: Answers) async {
        held.isHolding = false
        held.releaseAll()
        for task in answers.tasks { await task.value }
    }

    /// Lets everything that can run on the main actor do so. It doesn't wait in real time.
    private func settle() async {
        for _ in 0..<1_000 { await Task.yield() }
    }
}

private final class Answers {
    var tasks: [Task<Void, Never>] = []
    var results: [String: PlaceResult<PlaceDetails>] = [:]

    func hasAnswer(for id: String) -> Bool { results[id] != nil }
    func result(for id: String) -> PlaceResult<PlaceDetails>? { results[id] }
}

final class FakeClock {
    var now = Date(timeIntervalSince1970: 0)
}

/// Records each wait. It returns at once, or when the test calls `wake`.
final class FakeSleeper {
    var wakesAtOnce = true
    private(set) var waits: [Duration] = []
    private var sleeping: [CheckedContinuation<Void, Never>] = []

    func sleep(_ duration: Duration) async {
        waits.append(duration)
        guard !wakesAtOnce else { return }
        await withCheckedContinuation { sleeping.append($0) }
    }

    func wake() {
        let woken = sleeping
        sleeping = []
        for continuation in woken { continuation.resume() }
    }
}

/// The stand-in, with its lookups held back until the test releases them.
final class HeldPlaces: PlaceService {
    var isHolding = true
    /// The most lookups ever held together.
    private(set) var most = 0
    private var waiting: [CheckedContinuation<Void, Never>] = []
    private let standIn: StandInPlaceService

    init(_ standIn: StandInPlaceService) {
        self.standIn = standIn
    }

    var count: Int { waiting.count }

    func releaseOldest() {
        guard !waiting.isEmpty else { return }
        waiting.removeFirst().resume()
    }

    func releaseAll() {
        while !waiting.isEmpty { releaseOldest() }
    }

    func lookUp(placeID: String) async -> PlaceResult<PlaceDetails> {
        let answer = await standIn.lookUp(placeID: placeID)
        if isHolding {
            await withCheckedContinuation { continuation in
                waiting.append(continuation)
                most = max(most, waiting.count)
            }
        }
        return answer
    }

    func suggestions(
        for text: String, scope: PlaceSearchScope, near: PlaceRegion?
    ) async -> PlaceResult<[PlaceSuggestion]> {
        await standIn.suggestions(for: text, scope: scope, near: near)
    }

    func search(
        for text: String, scope: PlaceSearchScope, near: PlaceRegion?
    ) async -> PlaceResult<PlaceSearchResults> {
        await standIn.search(for: text, scope: scope, near: near)
    }

    func routeDistance(
        from start: Coordinate, to end: Coordinate, by mode: TravelMode
    ) async -> PlaceResult<Double> {
        await standIn.routeDistance(from: start, to: end, by: mode)
    }
}
#endif
