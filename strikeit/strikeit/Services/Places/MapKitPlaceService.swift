import Foundation
import MapKit

/// The place service on Apple Maps. No test calls it.
final class MapKitPlaceService: PlaceService {
    /// Which of Apple's requests failed, since "not found" is a different error for routes.
    nonisolated enum Request {
        case place
        case route
    }

    func lookUp(placeID: String) async -> PlaceResult<PlaceDetails> {
        // Text Apple can't read as an ID says nothing about whether the place still exists.
        guard let identifier = MKMapItem.Identifier(rawValue: placeID) else {
            #if DEBUG
            DebugLookupNote.current?.unreadableID = true
            #endif
            return .otherFailure
        }
        do {
            let item = try await MKMapItemRequest(mapItemIdentifier: identifier).mapItem
            return .success(Self.details(of: item))
        } catch {
            #if DEBUG
            DebugLookupNote.current?.error = DebugAppleError(error)
            #endif
            return Self.failure(error, of: .place)
        }
    }

    func suggestions(
        for text: String, scope: PlaceSearchScope, near: PlaceRegion?
    ) async -> PlaceResult<[PlaceSuggestion]> {
        // Apple's completer never answers an empty query.
        guard !text.isEmpty else { return .success([]) }
        let completion = Completion()
        let completer = completion.completer
        switch scope {
        case .anything:
            completer.resultTypes = [.address, .pointOfInterest]
        case .foodAndDrink:
            completer.resultTypes = .pointOfInterest
            completer.pointOfInterestFilter = Self.foodAndDrink
        }
        if let near { completer.region = Self.region(near) }
        return await completion.results(for: text)
    }

    func search(
        for text: String, scope: PlaceSearchScope, near: PlaceRegion?
    ) async -> PlaceResult<PlaceSearchResults> {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = text
        switch scope {
        case .anything:
            request.resultTypes = [.address, .pointOfInterest]
        case .foodAndDrink:
            request.resultTypes = .pointOfInterest
            request.pointOfInterestFilter = Self.foodAndDrink
        }
        if let near { request.region = Self.region(near) }
        do {
            let response = try await MKLocalSearch(request: request).start()
            return .success(Self.results(of: response.mapItems, in: response.boundingRegion))
        } catch {
            return Self.failure(error, of: .place)
        }
    }

    func routeDistance(
        from start: Coordinate, to end: Coordinate, by mode: TravelMode
    ) async -> PlaceResult<Double> {
        do {
            let request = Self.directionsRequest(from: start, to: end, by: mode)
            let response = try await MKDirections(request: request).calculate()
            return Self.distance(ofRoutes: response.routes.map(\.distance))
        } catch {
            return Self.failure(error, of: .route)
        }
    }

    /// Sorts Apple's errors into the service's outcomes. Anything unrecognised is `otherFailure`.
    nonisolated static func failure<Value>(_ error: any Error, of request: Request) -> PlaceResult<Value> {
        let error = error as NSError
        // Being offline can arrive wrapped in one of Apple Maps' own errors, so look inside first.
        var cause: NSError? = error
        while let current = cause {
            if current.domain == NSURLErrorDomain, offlineCodes.contains(current.code) { return .noConnection }
            cause = current.userInfo[NSUnderlyingErrorKey] as? NSError
        }
        guard error.domain == MKErrorDomain, error.code >= 0,
              let code = MKError.Code(rawValue: UInt(error.code))
        else { return .otherFailure }
        switch code {
        case .loadingThrottled: return .throttled
        case .serverFailure: return .serverError
        case .placemarkNotFound: return request == .place ? .notFound : .otherFailure
        case .directionsNotFound: return request == .route ? .notFound : .otherFailure
        default: return .otherFailure
        }
    }

    private nonisolated static let offlineCodes = [
        NSURLErrorNotConnectedToInternet, NSURLErrorNetworkConnectionLost,
        NSURLErrorDataNotAllowed, NSURLErrorInternationalRoamingOff,
    ]

    private static let foodAndDrink = MKPointOfInterestFilter(including: [
        .restaurant, .cafe, .bakery, .foodMarket, .nightlife, .brewery, .winery, .distillery,
    ])

    // MARK: Reading Apple's answers

    static func details(of item: MKMapItem) -> PlaceDetails {
        let coordinate = item.location.coordinate
        return details(
            placeID: item.identifier?.rawValue,
            alternateIDs: item.alternateIdentifiers.map(\.rawValue),
            name: item.name,
            address: item.address?.fullAddress,
            category: item.pointOfInterestCategory?.rawValue,
            coordinate: Coordinate(latitude: coordinate.latitude, longitude: coordinate.longitude))
    }

    /// Over plain values, since a test can't give an `MKMapItem` its IDs.
    nonisolated static func details(
        placeID: String?, alternateIDs: some Sequence<String>, name: String?, address: String?,
        category: String?, coordinate: Coordinate
    ) -> PlaceDetails {
        // Apple gives the alternates as a set; sorted, two answers for one place compare equal.
        PlaceDetails(
            placeID: placeID, alternateIDs: alternateIDs.sorted(), name: name, address: address,
            category: category.map { PlaceCategory(rawValue: $0) }, coordinate: coordinate)
    }

    static func results(of items: [MKMapItem], in area: MKCoordinateRegion) -> PlaceSearchResults {
        PlaceSearchResults(
            places: items.map(details),
            area: PlaceRegion(
                center: Coordinate(latitude: area.center.latitude, longitude: area.center.longitude),
                latitudeSpan: area.span.latitudeDelta,
                longitudeSpan: area.span.longitudeDelta))
    }

    static func directionsRequest(
        from start: Coordinate, to end: Coordinate, by mode: TravelMode
    ) -> MKDirections.Request {
        let request = MKDirections.Request()
        request.source = mapItem(at: start)
        request.destination = mapItem(at: end)
        request.transportType = mode == .walking ? .walking : .automobile
        return request
    }

    /// The first route's distance. A response with no route says nothing, so it isn't "not found".
    nonisolated static func distance(ofRoutes distances: [Double]) -> PlaceResult<Double> {
        guard let first = distances.first else { return .otherFailure }
        return .success(first)
    }

    private static func region(_ region: PlaceRegion) -> MKCoordinateRegion {
        MKCoordinateRegion(
            center: CLLocationCoordinate2D(
                latitude: region.center.latitude, longitude: region.center.longitude),
            span: MKCoordinateSpan(
                latitudeDelta: region.latitudeSpan, longitudeDelta: region.longitudeSpan))
    }

    private static func mapItem(at coordinate: Coordinate) -> MKMapItem {
        MKMapItem(
            location: CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude),
            address: nil)
    }
}

/// One type-ahead request: Apple's completer reports to a delegate, and this waits for its answer.
private final class Completion: NSObject, MKLocalSearchCompleterDelegate {
    let completer = MKLocalSearchCompleter()
    private var waiting: CheckedContinuation<PlaceResult<[PlaceSuggestion]>, Never>?

    func results(for text: String) async -> PlaceResult<[PlaceSuggestion]> {
        await withTaskCancellationHandler {
            await withCheckedContinuation { continuation in
                guard !Task.isCancelled else { return continuation.resume(returning: .otherFailure) }
                waiting = continuation
                completer.delegate = self
                completer.queryFragment = text
            }
        } onCancel: {
            // The next keystroke cancels this one.
            Task { @MainActor in self.finish(.otherFailure) }
        }
    }

    func completerDidUpdateResults(_ completer: MKLocalSearchCompleter) {
        finish(.success(completer.results.map { PlaceSuggestion(title: $0.title, subtitle: $0.subtitle) }))
    }

    func completer(_ completer: MKLocalSearchCompleter, didFailWithError error: any Error) {
        finish(MapKitPlaceService.failure(error, of: .place))
    }

    private func finish(_ result: PlaceResult<[PlaceSuggestion]>) {
        guard let waiting else { return }
        self.waiting = nil
        completer.cancel()
        waiting.resume(returning: result)
    }
}
