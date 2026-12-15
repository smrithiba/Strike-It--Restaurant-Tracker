import SwiftUI
import StrikeItRules

struct PlaceholderScreen: View {
    /// Shown by the placeholder so the app visibly depends on the rules package.
    nonisolated static let rulesPackageName = StrikeItRules.name

    #if DEBUG
    var debugModel: DebugModel?
    @State private var showsDebugScreen = false
    #endif

    var body: some View {
        VStack(spacing: 24) {
            Text("Strike It")
                .font(.largeTitle)
                .accessibilityIdentifier("placeholderTitle")
            #if DEBUG
            if let debugModel {
                Button("Debug screen") { showsDebugScreen = true }
                    .sheet(isPresented: $showsDebugScreen) { DebugScreen(model: debugModel) }
            }
            #endif
        }
    }
}

#Preview {
    PlaceholderScreen()
}
