import Foundation

/// How a request to Apple Maps ended: always exactly one of these (design.md D3).
nonisolated enum PlaceResult<Value: Sendable>: Sendable {
    case success(Value)
    /// Apple's own "not found": no place for that ID, nothing for that search, or no route.
    case notFound
    case throttled
    case serverError
    case noConnection
    /// Anything else, including failures whose kind can't be told. Never counts as "not found".
    case otherFailure
}

extension PlaceResult: Equatable where Value: Equatable {}

nonisolated struct Coordinate: Hashable, Sendable {
    var latitude: Double
    var longitude: Double
}

/// A rectangle on the map, as a center and the degrees it spans.
nonisolated struct PlaceRegion: Hashable, Sendable {
    var center: Coordinate
    var latitudeSpan: Double
    var longitudeSpan: Double
}

/// Apple's category for a place, as Apple's own text.
nonisolated struct PlaceCategory: RawRepresentable, Hashable, Sendable {
    let rawValue: String

    static let cafe = PlaceCategory(rawValue: "MKPOICategoryCafe")
    static let bakery = PlaceCategory(rawValue: "MKPOICategoryBakery")
    static let restaurant = PlaceCategory(rawValue: "MKPOICategoryRestaurant")
    static let foodMarket = PlaceCategory(rawValue: "MKPOICategoryFoodMarket")
    static let nightlife = PlaceCategory(rawValue: "MKPOICategoryNightlife")
    static let brewery = PlaceCategory(rawValue: "MKPOICategoryBrewery")
    static let winery = PlaceCategory(rawValue: "MKPOICategoryWinery")
    static let distillery = PlaceCategory(rawValue: "MKPOICategoryDistillery")
}

/// What Apple Maps says about a place. Kept in memory only, never stored or synced (design.md D1).
nonisolated struct PlaceDetails: Equatable, Sendable {
    /// Apple's current ID for the place. Nil if Apple gives none; such a result can't be added.
    var placeID: String?
    /// Other IDs Apple knows the same place by.
    var alternateIDs: [String] = []
    var name: String?
    var address: String?
    var category: PlaceCategory?
    var coordinate: Coordinate

    var hasPlaceID: Bool { placeID != nil }
}

/// One line of type-ahead. Apple gives no place ID for these; a full search does.
nonisolated struct PlaceSuggestion: Equatable, Sendable {
    var title: String
    var subtitle: String
}

nonisolated struct PlaceSearchResults: Equatable, Sendable {
    var places: [PlaceDetails]
    /// The area Apple returns with the results; for a searched city, the city's area.
    var area: PlaceRegion
}

/// What a search may return. Which one the add flow uses is open (restaurant-entries spec).
nonisolated enum PlaceSearchScope: Hashable, Sendable {
    /// Places, addresses and areas such as cities.
    case anything
    case foodAndDrink
}

nonisolated enum TravelMode: Hashable, Sendable {
    case walking
    case driving
}

/// The only way the app asks Apple Maps anything. The stand-in for tests is `StandInPlaceService`.
protocol PlaceService {
    func lookUp(placeID: String) async -> PlaceResult<PlaceDetails>

    /// Type-ahead for partly typed text. `near` favors results in that region.
    func suggestions(
        for text: String, scope: PlaceSearchScope, near: PlaceRegion?
    ) async -> PlaceResult<[PlaceSuggestion]>

    /// A full search for a name. `near` favors results in that region.
    func search(
        for text: String, scope: PlaceSearchScope, near: PlaceRegion?
    ) async -> PlaceResult<PlaceSearchResults>

    /// The route's distance in meters.
    func routeDistance(
        from start: Coordinate, to end: Coordinate, by mode: TravelMode
    ) async -> PlaceResult<Double>
}
