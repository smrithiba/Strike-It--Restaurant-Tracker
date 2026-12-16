#if DEBUG
import StrikeItRules
import SwiftUI

/// The debug screen's links to the screens for checks 2.7 and 2.8.
struct DebugCheckLinks: View {
    let restaurants: [RestaurantRecord]

    var body: some View {
        Section("Checks") {
            NavigationLink("Lookup tuning") { DebugTuningScreen() }
            NavigationLink("\"Not found\" switch") { DebugNotFoundScreen(restaurants: restaurants) }
        }
    }
}
#endif
