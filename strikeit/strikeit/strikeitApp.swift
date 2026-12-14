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

    /// True in any test run, which must never open the iCloud store (design.md D5).
    static var usesInMemoryStore: Bool {
        #if DEBUG
        // Unit tests run inside the app, with XCTest loaded into it. UI tests run the app as its
        // own process, so they pass the argument instead.
        NSClassFromString("XCTestCase") != nil || ProcessInfo.processInfo.arguments.contains("-inMemoryStore")
        #else
        false
        #endif
    }

    private static func openStore() throws -> SwiftDataStore {
        usesInMemoryStore ? try .inMemory() : try .cloudKit()
    }

    var body: some Scene {
        WindowGroup {
            PlaceholderScreen()
        }
    }
}
