#if os(macOS)
import Foundation
import Testing
@testable import Lostty

struct OrcaInstallQueueTests {
    @Test func aCommitTitleReadsAsPlainWords() {
        #expect(OrcaInstallQueueGit.plain("lostty: canvas: the pill matches its card") == "The pill matches its card")
        #expect(OrcaInstallQueueGit.plain("lostty: side menu: no page count") == "Side menu: no page count")
        #expect(OrcaInstallQueueGit.plain("Fix the build") == "Fix the build")
    }

    @Test func aMergeNamesTheBranchItBrought() {
        #expect(OrcaInstallQueueGit.branch(ofMerge: "Merge branch 'wex-card' into wt-9") == "wex-card")
        #expect(OrcaInstallQueueGit.branch(ofMerge: "Merge main into wex-artifact-port") == nil)
    }

    @Test func theQueueListsWhatABranchAddsPastTheInstalledBuild() throws {
        let repo = FileManager.default.temporaryDirectory.appendingPathComponent("queue-\(UUID().uuidString)").path
        func git(_ args: String...) throws {
            let process = Process()
            process.executableURL = URL(fileURLWithPath: "/usr/bin/git")
            process.arguments = ["-C", repo, "-c", "user.name=t", "-c", "user.email=t@t"] + args
            process.standardOutput = FileHandle.nullDevice
            process.standardError = FileHandle.nullDevice
            try process.run()
            process.waitUntilExit()
        }
        try FileManager.default.createDirectory(atPath: repo, withIntermediateDirectories: true)
        try git("init", "-q", "-b", "main")
        try git("commit", "-q", "--allow-empty", "-m", "start")
        try git("checkout", "-q", "-b", "side")
        try git("commit", "-q", "--allow-empty", "-m", "lostty: canvas: pills stack")
        try git("checkout", "-q", "-b", "wt", "main")
        try git("merge", "-q", "--no-ff", "side", "-m", "Merge branch 'side' into wt")
        try git("commit", "-q", "--allow-empty", "-m", "lostty: queue: the panel shows")
        let items = OrcaInstallQueueGit.items(repo, "main..HEAD")
        #expect(items.map(\.title) == ["The panel shows", "Pills stack"])
        #expect(items.map(\.from) == [nil, "side"])
    }
}
#endif
