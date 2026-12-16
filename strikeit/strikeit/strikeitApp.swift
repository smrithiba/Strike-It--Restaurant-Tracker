import SwiftUI

@main
struct strikeitApp: App {
    /// Opened at launch, so iCloud sync starts with the app. No screen reads it yet.
    private let store: any Store
    private let cleanup: SyncCleanupRunner
    private let lookups: PlaceLookups
    private let noConnection: NoConnectionModel
    @Environment(\.scenePhase) private var scenePhase
    #if DEBUG
    private let debugModel: DebugModel
    #endif

    init() {
        do {
            #if DEBUG
            let store = try Self.openStore()
            let phone = Self.phoneOnlyValues()
            var checkICloud: (() async -> String)?
            if !Self.usesInMemoryStore {
                checkICloud = { await DebugICloudCheck.run() }
            }
            let log = DebugEventLog(checkICloud: checkICloud)
            log.record("Launched")
            // Watching starts before the first cleanup, so the launch run is listed.
            let lookups = Self.placeLookups(store: store)
            cleanup = Self.start(store: store, phone: phone, lookups: lookups) {
                log.watch(store: store, cleanup: $0)
            }
            lookups.onNoConnectionShown = { log.record("No-connection message shown") }
            debugModel = DebugModel(store: store, phone: phone, log: log, lookups: lookups)
            self.lookups = lookups
            self.store = store
            log.checkICloudNow()
            #else
            (store, cleanup, lookups) = try Self.launch()
            #endif
            noConnection = NoConnectionModel(lookups: lookups)
        } catch {
            fatalError("Could not open the store: \(error)")
        }
    }

    /// Opens the store and starts the app on it.
    static func launch() throws -> (store: SwiftDataStore, cleanup: SyncCleanupRunner, lookups: PlaceLookups) {
        let store = try openStore()
        let lookups = placeLookups(store: store)
        return (store, start(store: store, phone: phoneOnlyValues(), lookups: lookups), lookups)
    }

    /// Creates the starting bowls on this device's first launch, then runs the sync cleanup once
    /// and queues a lookup for every saved restaurant. The returned runner runs the cleanup again
    /// for as long as it is kept, and each run looks up any restaurant that has arrived since.
    static func start(
        store: any Store, phone: PhoneOnlyValues, lookups: PlaceLookups? = nil,
        beforeCleanup: (SyncCleanupRunner) -> Void = { _ in }
    ) -> SyncCleanupRunner {
        // If saving fails, the app goes on and tries again next launch (bowls spec, Open questions).
        try? StartingBowlSetup.run(store: store, phone: phone)
        let cleanup = SyncCleanupRunner(store: store)
        cleanup.afterRun = { lookups?.lookUpNew() }
        beforeCleanup(cleanup)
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

    private static func placeLookups(store: any Store) -> PlaceLookups {
        PlaceLookups(store: store, queue: LookupQueue(places: placeService()))
    }

    /// A test run never calls Apple Maps. A debug build can make chosen places "not found".
    private static func placeService() -> any PlaceService {
        #if DEBUG
        if usesInMemoryStore {
            let standIn = StandInPlaceService()
            // For the UI test of the no-connection message.
            if ProcessInfo.processInfo.arguments.contains("-noConnection") {
                standIn.unsetLookup = .noConnection
            }
            return standIn
        }
        return DebugNotFoundPlaceService(base: MapKitPlaceService())
        #else
        return MapKitPlaceService()
        #endif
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
            Group {
                #if DEBUG
                PlaceholderScreen(debugModel: debugModel)
                #else
                PlaceholderScreen()
                #endif
            }
            .noConnectionAlert(noConnection)
        }
        .onChange(of: scenePhase) { _, phase in
            cleanup.scenePhaseChanged(to: phase)
            lookups.scenePhaseChanged(to: phase)
        }
    }
}
