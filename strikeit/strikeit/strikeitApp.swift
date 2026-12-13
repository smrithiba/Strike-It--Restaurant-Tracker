import SwiftUI

@main
struct strikeitApp: App {
    /// Opened at launch, so iCloud sync starts with the app. No screen reads it yet.
    private let store: any Store

    init() {
        do {
            store = try SwiftDataStore.cloudKit()
        } catch {
            fatalError("Could not open the store: \(error)")
        }
    }

    var body: some Scene {
        WindowGroup {
            PlaceholderScreen()
        }
    }
}
