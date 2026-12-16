import Foundation

/// How one lookup of a saved restaurant's place ended (design.md D3).
public enum LookupOutcome: Equatable, Sendable {
    /// Apple Maps returned the place, under its current ID if Apple gave one.
    case success(currentPlaceID: String?)
    /// Apple's definite "not found". The only result that counts toward removal.
    case notFound
    case throttled
    case serverError
    case noConnection
    case otherFailure
}

/// What one lookup result does to a saved restaurant. This only decides; the store applies it.
public enum LookupRules {
    public enum Decision: Equatable, Sendable {
        case unchanged
        /// Save the restaurant as given. Only its place ID or "not found" days differ.
        case update(RestaurantRecord)
        /// Remove the restaurant, telling no one.
        case delete(UUID)
    }

    /// The restaurant is removed on this many separate "not found" days.
    public static let daysBeforeRemoval = 3

    /// `calendar` carries the phone's time zone, which sets where one day ends and the next begins.
    public static func decide(
        _ outcome: LookupOutcome, for restaurant: RestaurantRecord, now: Date, calendar: Calendar
    ) -> Decision {
        var changed = restaurant
        switch outcome {
        case .success(let currentPlaceID):
            changed.notFoundDays = []
            // An empty ID is the stored default, not a place.
            if let currentPlaceID, !currentPlaceID.isEmpty {
                changed.placeID = currentPlaceID
            }
        case .notFound:
            let today = day(of: now, in: calendar.timeZone)
            if !changed.notFoundDays.contains(today) {
                changed.notFoundDays.append(today)
            }
            if Set(changed.notFoundDays).count >= daysBeforeRemoval {
                return .delete(restaurant.id)
            }
        case .throttled, .serverError, .noConnection, .otherFailure:
            return .unchanged
        }
        return changed == restaurant ? .unchanged : .update(changed)
    }

    /// "yyyy-MM-dd". Always Gregorian, whatever calendar the phone is set to: the days are shared
    /// between devices, and one day written two ways would count twice.
    private static func day(of date: Date, in timeZone: TimeZone) -> String {
        var gregorian = Calendar(identifier: .gregorian)
        gregorian.timeZone = timeZone
        let parts = gregorian.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year!, parts.month!, parts.day!)
    }
}
