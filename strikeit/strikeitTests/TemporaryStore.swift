import Foundation
import Testing

/// Gives `body` the URL for a store file in a new folder, then removes the folder.
///
/// A released store can close its files a little later, on SQLite's own threads, and deleting a
/// file SQLite still has open logs "vnode unlinked while in use". So this waits for them to close.
/// `body` must not keep a store alive after it returns.
@MainActor
func withTemporaryStore(_ body: (URL) throws -> Void) async throws {
    let folder = FileManager.default.temporaryDirectory.appending(path: UUID().uuidString)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    let result = Result { try body(folder.appending(path: "local.store")) }

    let deadline = ContinuousClock.now + .seconds(5)
    while hasOpenFile(in: folder) {
        try #require(ContinuousClock.now < deadline, "A store's files are still open")
        try await Task.sleep(for: .milliseconds(10))
    }
    try? FileManager.default.removeItem(at: folder)
    try result.get()
}

/// Whether this process has any file in `folder` open.
private func hasOpenFile(in folder: URL) -> Bool {
    (0..<getdtablesize()).contains { descriptor in
        var path = [CChar](repeating: 0, count: Int(MAXPATHLEN))
        guard fcntl(descriptor, F_GETPATH, &path) == 0 else { return false }
        // The folder's name is a UUID, so this holds however the path to it is spelled.
        return path.withUnsafeBufferPointer { String(cString: $0.baseAddress!) }.contains(folder.lastPathComponent)
    }
}
