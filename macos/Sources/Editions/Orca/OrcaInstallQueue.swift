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

    private weak var card: CardController?
    private var timer: AnyCancellable?
    private var reading = false

    init(card: CardController) {
        self.card = card
        read()
        timer = Timer.publish(every: 5, on: .main, in: .common).autoconnect().sink { [weak self] _ in self?.read() }
    }

    private func read() {
        guard !reading, let folder = card.flatMap(OrcaInstallQueuePanel.main(of:))?.pwd else { return }
        reading = true
        DispatchQueue.global(qos: .utility).async {
            let read = OrcaInstallQueueGit.read(folder: folder, app: URL(fileURLWithPath: "/Applications/Wex.app"))
            DispatchQueue.main.async { [weak self] in
                guard let self else { return }
                reading = false
                if next != read.next { next = read.next }
                if inApp != read.inApp { inApp = read.inApp }
                if installed != read.installed { installed = read.installed }
                if problem != read.problem { problem = read.problem }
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
    }

    static func read(folder: String, app: URL) -> Read {
        var read = Read()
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
        var seen = Set<String>()
        return items.filter { seen.insert($0.id).inserted }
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

struct OrcaInstallQueueList: View {
    @ObservedObject var model: OrcaInstallQueueModel

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                if let problem = model.problem {
                    Text(problem).font(.system(size: 11.5)).foregroundStyle(WexTheme.textSecondary)
                } else {
                    section("NEXT INSTALL", model.next, tint: WexTheme.accent, empty: "Nothing new since the last install.")
                    section("INSTALLED, NOT IN MAIN", model.inApp, tint: WexTheme.success, empty: "Main has everything installed.")
                }
                if let installed = model.installed {
                    Text("Installed \(installed.formatted(.relative(presentation: .named)))")
                        .font(.system(size: 11))
                        .foregroundStyle(WexTheme.success)
                        .padding(.top, 4)
                }
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(WexTheme.terminalBackground)
        .overlay(alignment: .leading) { Rectangle().fill(WexTheme.rowRule).frame(width: 1) }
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
