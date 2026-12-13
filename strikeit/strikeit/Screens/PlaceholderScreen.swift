import SwiftUI
import StrikeItRules

struct PlaceholderScreen: View {
    /// Shown by the placeholder so the app visibly depends on the rules package.
    nonisolated static let rulesPackageName = StrikeItRules.name

    var body: some View {
        Text("Strike It")
            .font(.largeTitle)
            .accessibilityIdentifier("placeholderTitle")
    }
}

#Preview {
    PlaceholderScreen()
}
