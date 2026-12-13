import Testing
@testable import strikeit

struct strikeitTests {
    @Test func appLinksRulesPackage() {
        #expect(PlaceholderScreen.rulesPackageName == "StrikeItRules")
    }
}
