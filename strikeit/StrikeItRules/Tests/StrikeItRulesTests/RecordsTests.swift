import Testing
@testable import StrikeItRules

struct RecordsTests {
    @Test(arguments: [RestaurantStatus.wantToGo, .wouldGoBack, .wouldntGoBack, .unknown("visitedTwice")])
    func statusSurvivesBeingStoredAsText(status: RestaurantStatus) {
        #expect(RestaurantStatus(storedText: status.storedText) == status)
    }
}
