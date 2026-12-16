import CoreLocation
import MapKit
import Testing
@testable import strikeit

/// How the place service reads Apple's answers (tasks.md 2.3). Nothing here calls Apple Maps.
@MainActor
struct MapKitReadingTests {
    private func item(latitude: Double, longitude: Double) -> MKMapItem {
        MKMapItem(
            location: CLLocation(latitude: latitude, longitude: longitude),
            address: MKAddress(fullAddress: "1 Main St, Springfield", shortAddress: nil))
    }

    @Test func nameAddressCategoryAndPosition_areRead_andNoIDWhenAppleGivesNone() {
        let item = item(latitude: 40.5, longitude: -73.5)
        item.name = "The Long Table"
        item.pointOfInterestCategory = .bakery

        let details = MapKitPlaceService.details(of: item)

        #expect(details.placeID == nil)
        #expect(details.alternateIDs == [])
        #expect(details.name == "The Long Table")
        #expect(details.address == "1 Main St, Springfield")
        #expect(details.category == .bakery)
        #expect(details.coordinate == Coordinate(latitude: 40.5, longitude: -73.5))
    }

    @Test func currentAndAlternateIDs_areRead_alternatesSorted() {
        let details = MapKitPlaceService.details(
            placeID: "current", alternateIDs: Set(["c", "a", "b"]), name: nil, address: nil,
            category: nil, coordinate: Coordinate(latitude: 1, longitude: 2))

        #expect(details.placeID == "current")
        #expect(details.alternateIDs == ["a", "b", "c"])
        #expect(details.category == nil)
    }

    @Test func aSearchsPlacesAndArea_areRead() {
        let area = MKCoordinateRegion(
            center: CLLocationCoordinate2D(latitude: 40, longitude: -73),
            span: MKCoordinateSpan(latitudeDelta: 0.2, longitudeDelta: 0.3))

        let results = MapKitPlaceService.results(of: [item(latitude: 1, longitude: 2)], in: area)

        #expect(results.places.map(\.coordinate) == [Coordinate(latitude: 1, longitude: 2)])
        #expect(results.area == PlaceRegion(
            center: Coordinate(latitude: 40, longitude: -73), latitudeSpan: 0.2, longitudeSpan: 0.3))
    }

    @Test(arguments: [(TravelMode.walking, MKDirectionsTransportType.walking), (.driving, .automobile)])
    func walkingAndDriving_askForThatKindOfRoute(mode: TravelMode, type: MKDirectionsTransportType) {
        let request = MapKitPlaceService.directionsRequest(
            from: Coordinate(latitude: 1, longitude: 2), to: Coordinate(latitude: 3, longitude: 4), by: mode)

        #expect(request.transportType == type)
        #expect(request.source?.location.coordinate.latitude == 1)
        #expect(request.destination?.location.coordinate.longitude == 4)
    }

    @Test func routeDistance_isTheFirstRoutes_andNoRouteInAResponseIsNotNotFound() {
        #expect(MapKitPlaceService.distance(ofRoutes: [900, 1200]) == .success(900))
        #expect(MapKitPlaceService.distance(ofRoutes: []) == .otherFailure)
    }
}
