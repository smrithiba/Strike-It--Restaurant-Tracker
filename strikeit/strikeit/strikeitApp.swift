import SwiftUI

@main
struct strikeitApp: App {
    /// Opened at launch, so iCloud sync starts with the app. No screen reads it yet.
    private let store: any Store

    init() {
        do {
            store = try Self.openStore()
        } catch {
            fatalError("Could not open the store: \(error)")
        }
    }

    private static func openStore() throws -> SwiftDataStore {
        #if DEBUG
        // UI tests pass this, so they never open the iCloud store (design.md D5).
        if ProcessInfo.processInfo.arguments.contains("-inMemoryStore") {
            return try .inMemory()
        }
        #endif
        return try .cloudKit()
    }

    var body: some Scene {
        WindowGroup {
            PlaceholderScreen()
        }
    }
}
