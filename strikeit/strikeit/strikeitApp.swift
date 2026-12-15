import SwiftUI

@main
struct strikeitApp: App {
    /// Opened at launch, so iCloud sync starts with the app. No screen reads it yet.
    private let store: any Store
    private let cleanup: SyncCleanupRunner
    @Environment(\.scenePhase) private var scenePhase

    init() {
        do {
            (store, cleanup) = try Self.launch()
        } catch {
            fatalError("Could not open the store: \(error)")
        }
    }

    /// Opens the store and starts the app on it.
    static func launch() throws -> (store: SwiftDataStore, cleanup: SyncCleanupRunner) {
        let store = try openStore()
        return (store, start(store: store, phone: phoneOnlyValues()))
    }

    /// Creates the starting bowls on this device's first launch, then runs the sync cleanup once.
    /// The returned runner runs it again for as long as it is kept.
    static func start(store: any Store, phone: PhoneOnlyValues) -> SyncCleanupRunner {
        // If saving fails, the app goes on and tries again next launch (bowls spec, Open questions).
        try? StartingBowlSetup.run(store: store, phone: phone)
        let cleanup = SyncCleanupRunner(store: store)
        cleanup.run()
        return cleanup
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

    /// A test run starts empty, like its in-memory store, and leaves the app's real values alone.
    private static func phoneOnlyValues() -> PhoneOnlyValues {
        #if DEBUG
        let testSuite = "inMemoryStore"
        if usesInMemoryStore, let defaults = UserDefaults(suiteName: testSuite) {
            defaults.removePersistentDomain(forName: testSuite)
            return PhoneOnlyValues(defaults: defaults)
        }
        #endif
        return PhoneOnlyValues(defaults: .standard)
    }

    var body: some Scene {
        WindowGroup {
            PlaceholderScreen()
        }
        .onChange(of: scenePhase) { _, phase in
            cleanup.scenePhaseChanged(to: phase)
        }
    }
}
