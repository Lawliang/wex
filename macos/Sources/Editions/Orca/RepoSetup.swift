#if os(macOS)
import Foundation

/// Orca: a repo can say how a new worktree gets ready (install packages,
/// generate code) in an executable `.wex/setup` (or `.lostty/setup`, its
/// name before the Wex rename). A new card runs it where you can see it, as
/// its first line, and starts its agent only if it worked.
enum RepoSetup {
    static let script = ".wex/setup"
    static let legacyScript = ".lostty/setup"

    /// What a new card in `folder` types first: the setup (when `folder`
    /// has one) then `command`; nil when there's neither.
    static func firstLine(in folder: String, command: String?) -> String? {
        let found = [script, legacyScript].first {
            FileManager.default.isExecutableFile(atPath: (folder as NSString).appendingPathComponent($0))
        }
        guard let found else { return command }
        return ["./" + found, command].compactMap { $0 }.joined(separator: " && ")
    }
}
#endif
