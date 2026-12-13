import Testing
@testable import StrikeItRules

struct StrikeItRulesTests {
    @Test func packageLoads() {
        #expect(StrikeItRules.name == "StrikeItRules")
    }
}
