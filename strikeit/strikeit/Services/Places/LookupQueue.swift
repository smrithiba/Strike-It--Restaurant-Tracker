import Foundation

/// The lookup queue's numbers, kept together so task 2.7 can tune them on a phone (design.md D6).
nonisolated struct LookupPacing: Sendable {
    var requestsAtOnce = 3
    /// The wait after a throttle. Each throttle in a row doubles it, up to the longest wait.
    var firstThrottleWait = Duration.seconds(2)
    var longestThrottleWait = Duration.seconds(60)
    var serverErrorRetries = 2
    var serverErrorRetryWait = Duration.seconds(2)
}

/// A request the queue paces. Two that are equal are sent once and share the answer.
nonisolated enum QueuedRequest: Hashable, Sendable {
    case place(id: String)
    case route(from: Coordinate, to: Coordinate, by: TravelMode)
}

/// Paces every place lookup and route request, so Apple doesn't throttle the app (design.md D6).
/// Type-ahead and search don't come here; they go straight to the place service.
///
/// Throttling and server errors are handled here. Every other answer goes back to whoever asked.
final class LookupQueue {
    private enum Answer {
        case place(PlaceResult<PlaceDetails>)
        case route(PlaceResult<Double>)
    }

    private final class Job {
        /// The lowest rank is sent first.
        var rank: Int
        var isSending = false
        /// True while a server error's retry is waiting its turn.
        var isHeldForRetry = false
        var retries = 0
        var askers: [(Answer) -> Void] = []

        init(rank: Int) {
            self.rank = rank
        }
    }

    private let places: any PlaceService
    private let pacing: LookupPacing
    private let calendar: Calendar
    private let now: () -> Date
    private let sleep: (Duration) async -> Void

    /// Everything asked for and not yet answered.
    private var jobs: [QueuedRequest: Job] = [:]
    private var frontRank = 0
    private var backRank = 0
    private var sending = 0

    private var isPaused = false
    /// How many pauses there have been, to tell whether a request was sent before the latest one.
    private var pauses = 0
    private var throttlesInARow = 0

    /// When each place ID last came back "not found". Forgotten when the app closes.
    private var notFoundAt: [String: Date] = [:]

    /// Told each time Apple throttles a request, which is never passed back as its answer.
    var onThrottle: ((QueuedRequest) -> Void)?

    init(
        places: any PlaceService,
        pacing: LookupPacing = LookupPacing(),
        calendar: Calendar = .autoupdatingCurrent,
        now: @escaping () -> Date = Date.init,
        sleep: @escaping (Duration) async -> Void = { try? await Task.sleep(for: $0) }
    ) {
        self.places = places
        self.pacing = pacing
        self.calendar = calendar
        self.now = now
        self.sleep = sleep
    }

    /// Never answers `throttled`: the queue waits and asks again. An ID already "not found"
    /// today answers "not found" without asking Apple.
    func lookUp(placeID: String) async -> PlaceResult<PlaceDetails> {
        await withCheckedContinuation { continuation in
            lookUp(placeID: placeID) { continuation.resume(returning: $0) }
        }
    }

    /// The same, but the lookup is waiting its turn as soon as this returns, so `moveToFront`
    /// can reorder it at once.
    func lookUp(placeID: String, answered: @escaping (PlaceResult<PlaceDetails>) -> Void) {
        if let date = notFoundAt[placeID], calendar.isDate(date, inSameDayAs: now()) {
            return answered(.notFound)
        }
        ask(.place(id: placeID)) { answer in
            guard case .place(let result) = answer else { return answered(.otherFailure) }
            answered(result)
        }
    }

    /// The route's distance in meters. Never answers `throttled`.
    func routeDistance(
        from start: Coordinate, to end: Coordinate, by mode: TravelMode
    ) async -> PlaceResult<Double> {
        let request = QueuedRequest.route(from: start, to: end, by: mode)
        guard case .route(let result) = await answer(to: request) else { return .otherFailure }
        return result
    }

    /// Sends these next, in this order, for the screen in view. Any not waiting are ignored.
    func moveToFront(_ requests: [QueuedRequest]) {
        for request in requests.reversed() {
            frontRank -= 1
            jobs[request]?.rank = frontRank
        }
    }

    private func answer(to request: QueuedRequest) async -> Answer {
        await withCheckedContinuation { continuation in
            ask(request) { continuation.resume(returning: $0) }
        }
    }

    private func ask(_ request: QueuedRequest, answered: @escaping (Answer) -> Void) {
        if let job = jobs[request] {
            job.askers.append(answered)
        } else {
            backRank += 1
            let job = Job(rank: backRank)
            job.askers.append(answered)
            jobs[request] = job
            sendNext()
        }
    }

    private func sendNext() {
        while !isPaused, sending < pacing.requestsAtOnce {
            let ready = jobs.filter { !$0.value.isSending && !$0.value.isHeldForRetry }
            guard let (request, job) = ready.min(by: { $0.value.rank < $1.value.rank }) else { return }
            job.isSending = true
            sending += 1
            let pausesWhenSent = pauses
            Task {
                let answer = await send(request)
                finish(request, job, with: answer, sentAfter: pausesWhenSent)
            }
        }
    }

    private func send(_ request: QueuedRequest) async -> Answer {
        switch request {
        case .place(let id):
            .place(await places.lookUp(placeID: id))
        case .route(let start, let end, let mode):
            .route(await places.routeDistance(from: start, to: end, by: mode))
        }
    }

    private func finish(
        _ request: QueuedRequest, _ job: Job, with answer: Answer, sentAfter pausesWhenSent: Int
    ) {
        sending -= 1
        job.isSending = false
        let outcome = Self.outcome(of: answer)
        // Any other answer shows Apple wasn't throttling then, so the next wait starts over (D6).
        if outcome != .throttled { throttlesInARow = 0 }
        switch outcome {
        case .throttled:
            // It keeps its rank, so it goes again from where it was. A request sent before the
            // latest pause was part of the same burst, so it doesn't start another.
            if pausesWhenSent == pauses { pause() }
            onThrottle?(request)
        case .serverError where job.retries < pacing.serverErrorRetries:
            retryLater(job)
        case .notFound:
            if case .place(let id) = request { notFoundAt[id] = now() }
            deliver(answer, to: request)
        case .success, .serverError, .noConnection, .otherFailure:
            deliver(answer, to: request)
        }
        sendNext()
    }

    private func pause() {
        // The shift is limited so a long run of throttles can't overflow.
        let doubled = pacing.firstThrottleWait * (1 << min(throttlesInARow, 16))
        let wait = min(doubled, pacing.longestThrottleWait)
        throttlesInARow += 1
        pauses += 1
        isPaused = true
        Task {
            await sleep(wait)
            isPaused = false
            sendNext()
        }
    }

    private func retryLater(_ job: Job) {
        job.retries += 1
        job.isHeldForRetry = true
        backRank += 1
        job.rank = backRank
        Task {
            await sleep(pacing.serverErrorRetryWait)
            job.isHeldForRetry = false
            sendNext()
        }
    }

    private func deliver(_ answer: Answer, to request: QueuedRequest) {
        guard let job = jobs.removeValue(forKey: request) else { return }
        for asker in job.askers { asker(answer) }
    }

    /// An answer's kind, whatever its value.
    private static func outcome(of answer: Answer) -> PlaceResult<Bool> {
        switch answer {
        case .place(let result): kind(of: result)
        case .route(let result): kind(of: result)
        }
    }

    private static func kind<Value>(of result: PlaceResult<Value>) -> PlaceResult<Bool> {
        switch result {
        case .success: .success(true)
        case .notFound: .notFound
        case .throttled: .throttled
        case .serverError: .serverError
        case .noConnection: .noConnection
        case .otherFailure: .otherFailure
        }
    }
}
