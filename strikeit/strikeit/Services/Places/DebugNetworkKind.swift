#if DEBUG
import Network

/// How the phone is connected right now, for the tuning results.
enum DebugNetworkKind {
    static func current() async -> String {
        // The monitor's first value is the current path.
        for await path in NWPathMonitor() {
            if path.status != .satisfied { return "no connection" }
            if path.usesInterfaceType(.wifi) { return "Wi-Fi" }
            if path.usesInterfaceType(.cellular) { return "cellular" }
            return "other network"
        }
        return "unknown network"
    }
}
#endif
