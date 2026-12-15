#if DEBUG
import CloudKit

/// Asks iCloud whether the account can be used, for the debug screen only. Nothing is stored: the
/// phone-only "available at the last check" value belongs to the iCloud notice (tasks.md 3.7).
enum DebugICloudCheck {
    @concurrent
    static func run() async -> String {
        do {
            let container = CKContainer(identifier: await SwiftDataStore.cloudContainerIdentifier)
            return switch try await container.accountStatus() {
            case .available: "available"
            case .noAccount: "not available (no account)"
            case .restricted: "not available (restricted)"
            case .temporarilyUnavailable: "not available (temporarily)"
            case .couldNotDetermine: "could not tell"
            @unknown default: "could not tell (new status)"
            }
        } catch {
            return "check failed: \(error.localizedDescription)"
        }
    }
}
#endif
