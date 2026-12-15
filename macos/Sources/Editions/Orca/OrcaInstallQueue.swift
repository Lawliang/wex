#if os(macOS)
import AppKit
import Combine
import SwiftUI

/// Orca: an Installer terminal's card (`wex +job Installer`) gives its right quarter to the install queue:
/// what its branch will put into the next install, and what's in the installed app but not yet in main.
/// Read from git in the terminal's folder and from the installed app's build commit, every few seconds.
@MainActor
final class OrcaInstallQueuePanel: NSHostingView<OrcaInstallQueueList> {
    static let job = "Installer"

    private let model: OrcaInstallQueueModel

    init(card: CardController) {
        model = OrcaInstallQueueModel(card: card)
        super.init(rootView: OrcaInstallQueueList(model: model))
    }

    @available(*, unavailable)
    required init(rootView: OrcaInstallQueueList) { fatalError() }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    /// The card's terminal pane whose job names the card: its first row, or its only pane.
    static func main(of card: CardController) -> Ghostty.SurfaceView? {
        OrcaStack.rows(of: card).first ?? card.surfaceTree.first { _ in true }
    }

    static func isInstaller(_ card: CardController, rows: [String: OrcaRowTitles.Row]? = nil) -> Bool {
        guard let pane = main(of: card) else { return false }
        return (rows ?? OrcaRowTitles.shared.rows)[pane.id.uuidString]?.job == job
    }

    /// Lays out `card`'s queue in `area` (the space under its header), adding or removing `panel`; returns
    /// what's left for the terminal.
    static func layOut(_ panel: inout OrcaInstallQueuePanel?, card: CardController, in content: NSView, area: NSRect) -> NSRect {
        guard isInstaller(card), area.width > 360 else {
            panel?.removeFromSuperview()
            panel = nil
            return area
        }
        let queue = panel ?? OrcaInstallQueuePanel(card: card)
        if queue.superview !== content { content.addSubview(queue) }
        panel = queue
        let width = (area.width / 4).rounded()
        queue.frame = NSRect(x: area.maxX - width, y: area.minY, width: width, height: area.height)
        return NSRect(x: area.minX, y: area.minY, width: area.width - width, height: area.height)
    }
}

/// One change on its way: its commit title in plain words and the branch that brought it.
struct OrcaInstallQueueItem: Equatable, Identifiable {
    let id: String
    let title: String
    let from: String?
}

@MainActor
final class OrcaInstallQueueModel: ObservableObject {
    @Published private(set) var next: [OrcaInstallQueueItem] = []
    @Published private(set) var inApp: [OrcaInstallQueueItem] = []
    @Published private(set) var installed: Date?
    @Published private(set) var problem: String?
    @Published private(set) var merged: OrcaInstallQueueGit.Merge?

    private weak var card: CardController?
    private var timer: AnyCancellable?
    private var reading = false

    init(card: CardController) {
        self.card = card
        read()
        timer = Timer.publish(every: 5, on: .main, in: .common).autoconnect().sink { [weak self] _ in self?.read() }
    }

    private func read() {
        guard !reading, let pane = card.flatMap(OrcaInstallQueuePanel.main(of:)) else { return }
        reading = true
        let surface = pane.id.uuidString, reported = pane.pwd
        DispatchQueue.global(qos: .utility).async {
            let listing = TmuxClient().run(["list-panes", "-a", "-F", "#{@lostty_surface}\t#{pane_current_path}"])
            let read = OrcaInstallQueueGit.folder(of: surface, in: listing ?? "", reported: reported).map {
                OrcaInstallQueueGit.read(folder: $0, app: URL(fileURLWithPath: "/Applications/Wex.app"))
            } ?? OrcaInstallQueueGit.Read(problem: "Can't tell this terminal's folder yet.")
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                reading = false
                if next != read.next { next = read.next }
                if inApp != read.inApp { inApp = read.inApp }
                if installed != read.installed { installed = read.installed }
                if problem != read.problem { problem = read.problem }
                if merged != read.merged { merged = read.merged }
            }
        }
    }
}

/// The queue from git: the commits on the folder's branch past the installed build (the next install), and
/// those in the installed build that `main` doesn't have yet.
enum OrcaInstallQueueGit {
    struct Read {
        var next: [OrcaInstallQueueItem] = []
        var inApp: [OrcaInstallQueueItem] = []
        var installed: Date?
        var problem: String?
        var merged: Merge?
    }

    /// The last pull request merged into `main`, as GitHub's merge commit names it.
    struct Merge: Equatable {
        let number: Int
        let url: URL?
        let date: Date
    }

    /// The pane's folder: where tmux says its program runs (an agent may never report it), else the one its
    /// shell reported.
    static func folder(of surface: String, in listing: String, reported: String?) -> String? {
        for line in listing.split(whereSeparator: \.isNewline) {
            let fields = line.split(separator: "\t", maxSplits: 1).map(String.init)
            if fields.count == 2, fields[0] == surface, fields[1].hasPrefix("/") { return fields[1] }
        }
        return reported.flatMap { $0.hasPrefix("/") ? $0 : nil }
    }

    static func read(folder: String, app: URL) -> Read {
        var read = Read()
        read.merged = lastMerge(folder)
        let plist = app.appendingPathComponent("Contents/Info.plist")
        read.installed = (try? FileManager.default.attributesOfItem(atPath: plist.path))?[.modificationDate] as? Date
        guard let built = NSDictionary(contentsOf: plist)?["LosttyBuildCommit"] as? String, !built.isEmpty,
              git(folder, ["cat-file", "-e", "\(built)^{commit}"]) != nil else {
            read.problem = "The installed build isn't in this folder's history."
            return read
        }
        read.next = items(folder, "\(built)..HEAD")
        read.inApp = items(folder, "main..\(built)")
        return read
    }

    /// The commits in `range`, newest first, each with the branch whose merge brought it.
    static func items(_ folder: String, _ range: String) -> [OrcaInstallQueueItem] {
        guard let log = git(folder, ["log", "--first-parent", "--format=%H%x09%P%x09%s", range]) else { return [] }
        var items: [OrcaInstallQueueItem] = []
        for line in log.split(separator: "\n") {
            let fields = line.split(separator: "\t", maxSplits: 2).map(String.init)
            guard fields.count == 3 else { continue }
            let parents = fields[1].split(separator: " ").map(String.init)
            if parents.count > 1, let merged = git(folder, ["log", "--no-merges", "--format=%H%x09%s", "\(parents[0])..\(fields[0])"]) {
                let from = branch(ofMerge: fields[2])
                for change in merged.split(separator: "\n") {
                    let parts = change.split(separator: "\t", maxSplits: 1).map(String.init)
                    guard parts.count == 2 else { continue }
                    items.append(OrcaInstallQueueItem(id: parts[0], title: plain(parts[1]), from: from))
                }
            } else if parents.count == 1 {
                items.append(OrcaInstallQueueItem(id: fields[0], title: plain(fields[2]), from: nil))
            }
        }
        // A merge's side can reach past the range (a PR merge brings back what was installed): keep only
        // the range's own changes.
        let own = Set((git(folder, ["log", "--no-merges", "--format=%H", range]) ?? "").split(separator: "\n").map(String.init))
        var seen = Set<String>()
        return items.filter { own.contains($0.id) && seen.insert($0.id).inserted }
    }

    static func lastMerge(_ folder: String) -> Merge? {
        guard let line = git(folder, ["log", "-1", "--first-parent", "-E", "--grep=^Merge pull request #[0-9]+",
                                      "--format=%ct%x09%s", "main"]),
              let merge = merge(line, remote: git(folder, ["remote", "get-url", "origin"])) else { return nil }
        return merge
    }

    /// "1765800000\tMerge pull request #12 from Lawliang/wt-9" and origin's URL → PR 12 and its page.
    static func merge(_ line: String, remote: String?) -> Merge? {
        let fields = line.trimmingCharacters(in: .whitespacesAndNewlines).split(separator: "\t", maxSplits: 1)
        guard fields.count == 2, let seconds = TimeInterval(fields[0]),
              let hash = fields[1].range(of: "#") else { return nil }
        guard let number = Int(fields[1][hash.upperBound...].prefix { $0.isNumber }) else { return nil }
        return Merge(number: number, url: repoPage(remote).flatMap { URL(string: "\($0)/pull/\(number)") },
                     date: Date(timeIntervalSince1970: seconds))
    }

    /// "git@github.com:Lawliang/wex.git" or "https://github.com/Lawliang/wex.git" → "https://github.com/Lawliang/wex".
    static func repoPage(_ remote: String?) -> String? {
        guard var path = remote?.trimmingCharacters(in: .whitespacesAndNewlines) else { return nil }
        if path.hasSuffix(".git") { path.removeLast(4) }
        if path.hasPrefix("git@github.com:") { return "https://github.com/" + path.dropFirst("git@github.com:".count) }
        return path.hasPrefix("https://github.com/") ? path : nil
    }

    /// "Merge branch 'wex-card' into wt-9" → "wex-card".
    static func branch(ofMerge subject: String) -> String? {
        guard let open = subject.firstIndex(of: "'"),
              let close = subject[subject.index(after: open)...].firstIndex(of: "'") else { return nil }
        return String(subject[subject.index(after: open)..<close])
    }

    /// "lostty: canvas: the pill matches its card" → "The pill matches its card".
    static func plain(_ subject: String) -> String {
        var rest = Substring(subject)
        for _ in 0..<2 {
            guard let colon = rest.range(of: ": "), !rest[..<colon.lowerBound].contains(" ") else { break }
            rest = rest[colon.upperBound...]
        }
        return rest.prefix(1).uppercased() + rest.dropFirst()
    }

    private static func git(_ folder: String, _ args: [String]) -> String? {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/git")
        process.arguments = ["-C", folder] + args
        let out = Pipe()
        process.standardOutput = out
        process.standardError = FileHandle.nullDevice
        do { try process.run() } catch { return nil }
        let data = out.fileHandleForReading.readDataToEndOfFile()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { return nil }
        return String(bytes: data, encoding: .utf8)
    }
}

/// The merged PR's link: a soft tile on hover, a deeper one while pressed (no fade with Reduce Motion),
/// and the focus ring from the keyboard.
struct OrcaInstallQueueLinkStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        LinkBody(configuration: configuration)
    }

    private struct LinkBody: View {
        let configuration: Configuration
        @State private var hovered = false
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            configuration.label
                .padding(.horizontal, 6)
                .padding(.vertical, 4)
                .frame(maxWidth: .infinity, alignment: .leading)
                .brightness(hovered ? 0.12 : 0)
                .background(RoundedRectangle(cornerRadius: 6).fill(
                    configuration.isPressed ? WexTheme.rowSelected : hovered ? WexTheme.rowHover : .clear))
                .contentShape(RoundedRectangle(cornerRadius: 6))
                .onHover { hovered = $0 }
                .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: hovered)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.08), value: configuration.isPressed)
        }
    }
}

struct OrcaInstallQueueList: View {
    @ObservedObject var model: OrcaInstallQueueModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                if let merged = model.merged {
                    mergedLine(merged)
                }
                if let installed = model.installed {
                    Text("Installed \(installed.formatted(.relative(presentation: .named)))")
                        .font(.system(size: 11))
                        .foregroundStyle(WexTheme.success)
                }
                if let problem = model.problem {
                    Text(problem).font(.system(size: 11.5)).foregroundStyle(WexTheme.textSecondary)
                } else {
                    section("NEXT INSTALL", model.next, tint: WexTheme.accent, empty: "Nothing new since the last install.")
                    section("INSTALLED, NOT IN MAIN", model.inApp, tint: WexTheme.success, empty: "Main has everything installed.")
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(WexTheme.terminalBackground)
        .overlay(alignment: .leading) { Rectangle().fill(WexTheme.rowRule).frame(width: 1) }
    }

    private func mergedLine(_ merged: OrcaInstallQueueGit.Merge) -> some View {
        Button {
            guard let url = merged.url else { return }
            NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
            NSWorkspace.shared.open(url)
        } label: {
            VStack(alignment: .leading, spacing: 2) {
                (Text("✓ Merged into main · ").foregroundColor(WexTheme.textSecondary)
                    + Text("PR #\(merged.number)").foregroundColor(WexTheme.accent).underline())
                    .font(.system(size: 11.5, weight: .medium))
                Text(merged.date.formatted(.relative(presentation: .named)))
                    .font(.system(size: 10.5))
                    .foregroundStyle(WexTheme.textSecondary)
            }
        }
        .buttonStyle(OrcaInstallQueueLinkStyle())
        .disabled(merged.url == nil)
        .backport.pointerStyle(.link)
        .help(merged.url?.absoluteString ?? "")
        .accessibilityLabel("Open pull request \(merged.number) on GitHub")
        .padding(.horizontal, -6)
    }

    @ViewBuilder
    private func section(_ title: String, _ items: [OrcaInstallQueueItem], tint: Color, empty: String) -> some View {
        HStack(spacing: 5) {
            Circle().fill(tint).frame(width: 6, height: 6)
            Text("\(title) · \(items.count)")
                .font(.system(size: 10.5, weight: .semibold))
                .foregroundStyle(WexTheme.textSecondary)
        }
        .padding(.top, 4)
        if items.isEmpty {
            Text(empty).font(.system(size: 11.5)).foregroundStyle(WexTheme.textSecondary.opacity(0.8))
        }
        ForEach(items) { item in
            VStack(alignment: .leading, spacing: 3) {
                Text(item.title)
                    .font(.system(size: 12))
                    .foregroundStyle(WexTheme.textPrimary)
                    .lineLimit(3)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .help(item.title)
                if let from = item.from {
                    Text("from \(from)").font(.system(size: 10.5)).foregroundStyle(WexTheme.textSecondary)
                }
            }
            .padding(8)
            .background(RoundedRectangle(cornerRadius: 8).fill(WexTheme.rowHover))
            .overlay(alignment: .leading) { RoundedRectangle(cornerRadius: 1).fill(tint).frame(width: 2).padding(.vertical, 6) }
        }
    }
}
#endif
