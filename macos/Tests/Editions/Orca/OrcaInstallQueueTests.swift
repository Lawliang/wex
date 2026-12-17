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

    @Test func theFolderIsTmuxsAndElseTheReportedOne() {
        let listing = "AAA\t/repo/wt-9\nBBB\t/elsewhere\n\t/no-surface\n"
        #expect(OrcaInstallQueueGit.folder(of: "AAA", in: listing, reported: "/stale") == "/repo/wt-9")
        #expect(OrcaInstallQueueGit.folder(of: "CCC", in: listing, reported: "/reported") == "/reported")
        #expect(OrcaInstallQueueGit.folder(of: "CCC", in: listing, reported: nil) == nil)
    }

    @Test func theLastMergedPRLinksToItsPage() throws {
        let merge = try #require(OrcaInstallQueueGit.merge("1765800000\tMerge pull request #12 from Lawliang/wt-9\n",
                                                           remote: "git@github.com:Lawliang/wex.git\n"))
        #expect(merge.number == 12)
        #expect(merge.url?.absoluteString == "https://github.com/Lawliang/wex/pull/12")
        #expect(OrcaInstallQueueGit.repoPage("https://github.com/Lawliang/wex.git") == "https://github.com/Lawliang/wex")
        #expect(OrcaInstallQueueGit.merge("1765800000\tMerge main into wt-9", remote: nil) == nil)
    }

    @Test func anInstallShowsOnlyWhileItsScriptRuns() throws {
        let note = "pid=42\ncommit=abc\nat=1765800000\n"
        let running = try #require(OrcaInstallQueueGit.Running(note: note, isAlive: { $0 == 42 }))
        #expect(running.commit == "abc")
        #expect(running.started == Date(timeIntervalSince1970: 1_765_800_000))
        #expect(OrcaInstallQueueGit.Running(note: note, isAlive: { _ in false }) == nil)
        #expect(OrcaInstallQueueGit.Running(note: "pid=42\n", isAlive: { _ in true }) == nil)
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
        // A PR merge into main past what was installed lists only what's new.
        try git("tag", "installed")
        try git("checkout", "-q", "main")
        try git("merge", "-q", "--no-ff", "wt", "-m", "Merge pull request #3 from o/wt")
        try git("checkout", "-q", "wt")
        try git("merge", "-q", "--ff-only", "main")
        try git("commit", "-q", "--allow-empty", "-m", "lostty: queue: a new change")
        #expect(OrcaInstallQueueGit.items(repo, "installed..HEAD").map(\.title) == ["A new change"])
    }
}
#endif
