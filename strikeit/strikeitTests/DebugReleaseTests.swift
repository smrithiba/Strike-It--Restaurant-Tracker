import Foundation
import Testing

/// A Release build doesn't include the debug screen (tasks.md 1.10). This reads the app's source:
/// everything belonging to the screen must sit inside `#if DEBUG`, which Release builds leave out.
struct DebugReleaseTests {
    @Test func everythingForTheDebugScreenIsLeftOutOfRelease() throws {
        let sources = URL(filePath: #filePath)
            .deletingLastPathComponent().deletingLastPathComponent().appending(path: "strikeit")
        let files = try #require(FileManager.default.enumerator(at: sources, includingPropertiesForKeys: nil))
            .compactMap { $0 as? URL }
            .filter { $0.pathExtension == "swift" }

        var debugFiles: Set<String> = []
        for file in files {
            let name = file.lastPathComponent
            let releaseLines = Self.releaseLines(of: try String(contentsOf: file, encoding: .utf8))
            if name.hasPrefix("Debug") {
                debugFiles.insert(name)
                #expect(releaseLines.isEmpty, "\(name) has code a Release build would include")
            } else {
                for line in releaseLines {
                    #expect(!Self.namesDebugCode(line), "\(name), outside #if DEBUG: \(line)")
                }
            }
        }
        #expect(debugFiles.isSuperset(of: [
            "DebugScreen.swift", "DebugModel.swift", "DebugEventLog.swift",
            "DebugCheckLinks.swift", "DebugTuningScreen.swift", "DebugTuningModel.swift",
            "DebugNotFoundScreen.swift", "DebugNotFoundModel.swift", "DebugNotFoundPlaceService.swift",
            "DebugLookupRecorder.swift",
        ]))
    }

    @Test func theCheckCatchesDebugCodeAReleaseBuildWouldInclude() {
        let source = """
            #if DEBUG
            DebugScreen()
            #else
            DebugModel()
            #endif
            let debugModel = 1 // DebugEventLog
            """
        #expect(Self.releaseLines(of: source).filter(Self.namesDebugCode) == ["DebugModel()", "let debugModel = 1"])
    }

    private static func namesDebugCode(_ line: String) -> Bool {
        line.contains(/[Dd]ebug[A-Z]/) || line.contains("\"Debug")
    }

    /// The code lines a Release build compiles, without comments or blank lines.
    private static func releaseLines(of source: String) -> [String] {
        // One entry per open #if: whether its current branch is left out of Release.
        var leftOut: [Bool] = []
        var lines: [String] = []
        for rawLine in source.split(separator: "\n") {
            let line = String(rawLine.prefix(upTo: rawLine.firstRange(of: "//")?.lowerBound ?? rawLine.endIndex))
                .trimmingCharacters(in: .whitespaces)
            if line.hasPrefix("#if ") {
                leftOut.append(line == "#if DEBUG")
            } else if line.hasPrefix("#else") || line.hasPrefix("#elseif") {
                leftOut[leftOut.count - 1] = false
            } else if line.hasPrefix("#endif") {
                leftOut.removeLast()
            } else if !line.isEmpty, !leftOut.contains(true) {
                lines.append(line)
            }
        }
        return lines
    }
}
