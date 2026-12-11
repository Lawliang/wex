#if os(macOS)
import AppKit
import SwiftUI

/// A project the new-window question's 3 offers: a folder beside the
/// terminal's repo, or the home folder.
struct NewWindowProject: Equatable {
    let name: String
    let path: String
    /// When it was last used, for the list's "2 hr. ago".
    var used: Date = .distantPast

    var isHome: Bool { path == NSHomeDirectory() }

    /// The folders in the folder holding `root` (`~/projectrepos` for
    /// `~/projectrepos/lostty`), `root` left out, the one used last first;
    /// then the home folder.
    static func list(near root: String) -> [NewWindowProject] {
        list(in: (root as NSString).deletingLastPathComponent, leaving: root)
    }

    /// Where a terminal outside any repo looks for projects: the folder
    /// holding the first of `folders` (the canvas's zones') that exists,
    /// else `~/projectrepos`, else home.
    static func folder(near folders: [String]) -> String {
        let files = FileManager.default
        if let first = folders.first(where: { files.fileExists(atPath: $0) }) {
            return (first as NSString).deletingLastPathComponent
        }
        let repos = (NSHomeDirectory() as NSString).appendingPathComponent("projectrepos")
        return files.fileExists(atPath: repos) ? repos : NSHomeDirectory()
    }

    /// The folders in `parent` (a new project's may not be a repo yet),
    /// `root` left out, the one used last first; then the home folder.
    static func list(in parent: String, leaving root: String?) -> [NewWindowProject] {
        let folders = ((try? FileManager.default.contentsOfDirectory(atPath: parent)) ?? [])
            .filter { !$0.hasPrefix(".") }
            .map { (parent as NSString).appendingPathComponent($0) }
            .filter { $0 != root && isFolder($0) }
            .map { (path: $0, used: lastUsed($0)) }
            .sorted { $0.used > $1.used }
            .map { NewWindowProject(name: ($0.path as NSString).lastPathComponent, path: $0.path, used: $0.used) }
        return folders + [NewWindowProject(name: "Home folder", path: NSHomeDirectory())]
    }

    struct Failure: Error, Equatable { let message: String }

    /// Makes the folder `name` in `parent`.
    static func make(_ name: String, in parent: String) -> Result<NewWindowProject, Failure> {
        let name = name.trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty { return .failure(Failure(message: "Type a name.")) }
        // A hidden folder would never be listed, and "..", "a/b" go elsewhere.
        if name.hasPrefix(".") || name.contains("/") {
            return .failure(Failure(message: "A name can't start with a dot or have a slash."))
        }
        let path = (parent as NSString).appendingPathComponent(name)
        if FileManager.default.fileExists(atPath: path) {
            return .failure(Failure(message: "There's already a \u{201C}\(name)\u{201D} here."))
        }
        do {
            try FileManager.default.createDirectory(atPath: path, withIntermediateDirectories: false)
        } catch {
            return .failure(Failure(message: error.localizedDescription))
        }
        return .success(NewWindowProject(name: name, path: path))
    }

    private static func isFolder(_ path: String) -> Bool {
        var isDirectory: ObjCBool = false
        return FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory) && isDirectory.boolValue
    }

    /// When git last touched a repo's index (a status, checkout or commit);
    /// when another folder last changed.
    private static func lastUsed(_ folder: String) -> Date {
        let files = FileManager.default
        for path in [folder + "/.git/index", folder + "/.git", folder] {
            if let date = (try? files.attributesOfItem(atPath: path))?[.modificationDate] as? Date { return date }
        }
        return .distantPast
    }
}

/// Where, which agent and which job, in one popup: a search field over
/// three columns, read left to right (folders, agents, jobs), the ones lit
/// starting with Return, the Start button or a double-click on a folder.
/// The folders get a little more room than the others at rest, and half
/// while typing, to show what it found.
struct NewWindowProjectList: View {
    @ObservedObject var prompt: NewWindowPrompt
    @FocusState private var fieldFocused: Bool

    static let width: CGFloat = 640
    private static let rowHeight: CGFloat = 30
    private static let rowSpacing: CGFloat = 2
    private static let columnGap: CGFloat = 10
    /// The text an agent or folder name shares with what's typed.
    private static let match = Color(red: 0.95, green: 0.82, blue: 0.54)

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            NewWindowField(symbol: "magnifyingglass", placeholder: "Type an agent and a folder, like \u{201C}co hu\u{201D}",
                           text: $prompt.query) {
                Button(action: prompt.chooseSelected) {
                    Text("Start \u{21A9}")
                        .font(.system(size: 12, weight: .medium))
                        .padding(.horizontal, 9)
                        .frame(height: 22)
                        .background(RoundedRectangle(cornerRadius: 6, style: .continuous).fill(Color.primary.opacity(0.1)))
                }
                .buttonStyle(.plain)
            }
                .focused($fieldFocused)
                .onSubmit { prompt.chooseSelected() }
                .onAppear { DispatchQueue.main.async { fieldFocused = true } }
            HStack(alignment: .top, spacing: Self.columnGap) {
                column(prompt.searching ? "Search results" : "Recent folders", actions: {
                    action("Browse\u{2026}", prompt.browse)
                    action("New +", prompt.nameFolder)
                }) { folders }
                    .frame(maxWidth: .infinity)
                column("Agent") { agents }.frame(width: sideWidth)
                column("Job") { jobs }.frame(width: sideWidth)
            }
            .frame(height: 18 + CGFloat(NewWindowPrompt.jobs.count) * (Self.rowHeight + Self.rowSpacing), alignment: .top)
            .animation(.easeOut(duration: 0.16), value: prompt.searching)
        }
    }

    /// The agent and job columns: 28% of the popup's inside while nothing's
    /// typed, a quarter while typing.
    private var sideWidth: CGFloat {
        let inside = Self.width - 40 - 2 * Self.columnGap
        return (inside * (prompt.searching ? 0.25 : 0.28)).rounded()
    }

    private func column<Content: View, Actions: View>(
        _ title: String, @ViewBuilder actions: () -> Actions = { EmptyView() }, @ViewBuilder _ content: () -> Content
    ) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 10) {
                Text(title)
                Spacer(minLength: 0)
                actions()
            }
            .font(.system(size: 11))
            .foregroundStyle(.secondary)
            .padding(.horizontal, 9)
            .frame(height: 14)
            content()
        }
    }

    /// A small button in a column's header.
    private func action(_ title: String, _ perform: @escaping () -> Void) -> some View {
        Button(title, action: perform).buttonStyle(.plain).foregroundStyle(.secondary)
    }

    private var jobs: some View {
        VStack(spacing: Self.rowSpacing) {
            ForEach(Array(NewWindowPrompt.jobs.enumerated()), id: \.offset) { index, job in
                row(lit: index == prompt.jobChoice, { prompt.pickJob(index) }) {
                    let typed = NewWindowPrompt.split(prompt.query)
                    Text(highlight(job, typed.job == index ? typed.jobWord : ""))
                } detail: {
                    EmptyView()
                }
            }
        }
    }

    private var agents: some View {
        VStack(spacing: Self.rowSpacing) {
            let typed = NewWindowPrompt.split(prompt.query).agent
            let typedWord = NewWindowPrompt.split(prompt.query).agentWord
            ForEach(Array(NewWindowPrompt.choices.enumerated()), id: \.offset) { index, agent in
                let name = NewWindowPrompt.name(agent)
                row(lit: agent == prompt.agentChoice, { prompt.click(agent) }) {
                    Group {
                        if let agent {
                            NewWindowAgentMark(agent: agent)
                        } else {
                            PaneTaskIcon(kind: .shell)
                                .stroke(Color.primary, style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))
                        }
                    }
                    .frame(width: 14, height: 14)
                    Text(highlight(name, typed == .some(agent) ? typedWord : ""))
                } detail: {
                    Text("\(index + 1)")
                }
            }
        }
    }

    private var folders: some View {
        let shown = prompt.shown
        let typed = prompt.folderQuery
        return ScrollViewReader { proxy in
            ScrollView {
                VStack(spacing: Self.rowSpacing) {
                    if shown.isEmpty {
                        Text("No folders match \u{201C}\(typed)\u{201D}.")
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.horizontal, 9)
                            .frame(height: Self.rowHeight)
                        row(lit: true, prompt.nameFolder) {
                            Image(systemName: "folder.badge.plus").frame(width: 16).foregroundStyle(.secondary)
                            Text("Create \u{201C}\(typed)\u{201D}\u{2026}")
                        } detail: {
                            Text(prompt.projectsFolderName)
                        }
                        row(lit: false, prompt.browse) {
                            Image(systemName: "folder").frame(width: 16).foregroundStyle(.secondary)
                            Text("Browse in Finder\u{2026}")
                        } detail: {
                            EmptyView()
                        }
                    }
                    ForEach(Array(shown.enumerated()), id: \.element.path) { index, project in
                        folderRow(project, lit: index == prompt.selected)
                            // One click lights it; two start it.
                            .onTapGesture(count: 2) { prompt.choose(project) }
                            .onTapGesture { prompt.select(index) }
                            .id(project.path)
                    }
                }
            }
            .scrollIndicators(.never)
            .onChange(of: prompt.selected) { _, selected in
                if shown.indices.contains(selected) { proxy.scrollTo(shown[selected].path) }
            }
        }
    }

    private func folderRow(_ project: NewWindowProject, lit: Bool) -> some View {
        HStack(spacing: 8) {
            Image(systemName: project.isHome ? "house" : "folder")
                .frame(width: 16)
                .foregroundStyle(.secondary)
            Text(highlight(project.name, prompt.folderQuery)).truncationMode(.middle)
            Spacer(minLength: 6)
            Text(detail(project))
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        }
        .font(.system(size: 13))
        .lineLimit(1)
        .padding(.horizontal, 9)
        .frame(height: Self.rowHeight)
        .background(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(Color.primary.opacity(lit ? 0.12 : 0)))
        .contentShape(Rectangle())
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { prompt.choose(project) }
    }

    /// Where a found folder is while typing; how long since it was used before.
    private func detail(_ project: NewWindowProject) -> String {
        if project.isHome { return "~" }
        if prompt.searching {
            return ((project.path as NSString).deletingLastPathComponent as NSString).abbreviatingWithTildeInPath
        }
        guard project.used > .distantPast else { return "" }
        let format = RelativeDateTimeFormatter()
        format.unitsStyle = .short
        return format.localizedString(for: project.used, relativeTo: Date())
    }

    /// `text` with the first run matching `typed` in the match color.
    private func highlight(_ text: String, _ typed: String) -> AttributedString {
        var out = AttributedString(text)
        guard !typed.isEmpty, let range = out.range(of: typed, options: .caseInsensitive) else { return out }
        out[range].foregroundColor = Self.match
        out[range].font = .system(size: 13, weight: .semibold)
        return out
    }

    private func row<Label: View, Detail: View>(
        lit: Bool, _ action: @escaping () -> Void, @ViewBuilder label: () -> Label, @ViewBuilder detail: () -> Detail
    ) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                label()
                Spacer(minLength: 6)
                detail()
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
            }
            .font(.system(size: 13))
            .lineLimit(1)
            .padding(.horizontal, 9)
            .frame(height: Self.rowHeight)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(Color.primary.opacity(lit ? 0.12 : 0)))
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

/// A new folder's name, typed, and whether it gets a GitHub repo; Return
/// makes it and starts the terminal there.
struct NewWindowFolderName: View {
    @ObservedObject var prompt: NewWindowPrompt
    @FocusState private var fieldFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            VStack(alignment: .leading, spacing: 4) {
                Text("New folder").font(.system(size: 15, weight: .semibold))
                Text("In \(prompt.projectsFolderName)."
                    + (prompt.madeFolder == nil ? " Return to make it, Esc to go back." : ""))
                    .font(.system(size: 12))
                    .foregroundStyle(.secondary)
            }
            NewWindowField(symbol: "folder.badge.plus", placeholder: "Folder name", text: $prompt.folderName)
                .focused($fieldFocused)
                .onSubmit { prompt.makeFolder() }
                .onAppear { DispatchQueue.main.async { fieldFocused = true } }
                .disabled(prompt.madeFolder != nil)
            Toggle(isOn: $prompt.wantsGitHub) {
                VStack(alignment: .leading, spacing: 1) {
                    Text("Create a private GitHub repo").font(.system(size: 13))
                    Text("Sets up git in the folder too.").font(.system(size: 11)).foregroundStyle(.secondary)
                }
            }
            .toggleStyle(.checkbox)
            .disabled(prompt.madeFolder != nil)
            if let error = prompt.error {
                Text(error)
                    .font(.system(size: 11))
                    .foregroundStyle(Color(red: 0.95, green: 0.33, blue: 0.30))
                    .fixedSize(horizontal: false, vertical: true)
            }
            HStack(spacing: 8) {
                if busy {
                    ProgressView().controlSize(.small)
                    Text("Making the GitHub repo…").font(.system(size: 11)).foregroundStyle(.secondary)
                }
                Spacer()
                if prompt.madeFolder == nil {
                    Button("Back") { prompt.back() }
                    Button("Create") { prompt.makeFolder() }
                } else if !busy {
                    Button("Open Without It") { prompt.openMadeFolder() }
                    Button("Try Again") { prompt.makeFolder() }
                }
            }
        }
    }

    private var busy: Bool { prompt.stage == .creating }
}

/// The question's text field, its symbol inside it.
private struct NewWindowField<Accessory: View>: View {
    let symbol: String
    let placeholder: String
    @Binding var text: String
    /// At the field's right end, inside it.
    @ViewBuilder var accessory: () -> Accessory

    init(symbol: String, placeholder: String, text: Binding<String>,
         @ViewBuilder accessory: @escaping () -> Accessory = { EmptyView() }) {
        self.symbol = symbol
        self.placeholder = placeholder
        _text = text
        self.accessory = accessory
    }

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: symbol).foregroundStyle(.secondary)
            TextField(placeholder, text: $text).textFieldStyle(.plain)
            accessory()
        }
        .font(.system(size: 13))
        .padding(.leading, 10)
        .padding(.trailing, 6)
        .frame(height: 32)
        .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(Color.primary.opacity(0.07)))
        .overlay(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.18), lineWidth: 1))
    }
}
#endif
