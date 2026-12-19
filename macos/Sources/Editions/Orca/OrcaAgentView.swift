#if os(macOS)
import AppKit
import Combine
import LosttyRemote
import SwiftUI

/// Orca, a trial: a card can show its Claude as Wex draws it instead of the terminal: your messages, Claude's
/// replies, one line per step, Allow and Deny, and a box to type in. The real Claude keeps running in the
/// terminal underneath, one click away. On for a card from its header's right-click menu.
@MainActor
final class OrcaAgentViews: ObservableObject {
    static let shared = OrcaAgentViews()
    static let key = "WexAgentViewCards"

    /// Cards with the trial on.
    @Published private(set) var on: Set<UUID>
    /// Cards with the trial on that show their terminal for now.
    @Published private(set) var terminal: Set<UUID> = []

    init() {
        on = Set((UserDefaults.standard.stringArray(forKey: Self.key) ?? []).compactMap(UUID.init(uuidString:)))
    }

    func toggle(_ card: UUID) {
        if on.remove(card) == nil { on.insert(card) }
        terminal.remove(card)
        UserDefaults.standard.set(on.map(\.uuidString).sorted(), forKey: Self.key)
    }

    func showTerminal(_ card: UUID, _ show: Bool) {
        if show { terminal.insert(card) } else { terminal.remove(card) }
    }

    /// Whether `card` shows the Wex view now.
    func shows(_ card: UUID) -> Bool { on.contains(card) && !terminal.contains(card) }
}

/// The Wex view over a card's terminal, or, when the card shows its terminal, the small button back to it.
@MainActor
final class OrcaAgentViewPanel: NSHostingView<OrcaAgentViewRoot> {
    let model: OrcaAgentFeed

    init(card: CardController) {
        model = OrcaAgentFeed(card: card)
        super.init(rootView: OrcaAgentViewRoot(model: model))
    }

    /// The top strip whose clicks go to the card's header underneath, all but its right end ("Show terminal").
    var passThroughTop: CGFloat = 0

    override func hitTest(_ point: NSPoint) -> NSView? {
        if passThroughTop > 0, let superview {
            let local = convert(point, from: superview)
            let fromTop = isFlipped ? local.y : bounds.height - local.y
            if fromTop >= 0, fromTop < passThroughTop, local.x >= 0, local.x < bounds.width - 140 { return nil }
        }
        return super.hitTest(point)
    }

    @available(*, unavailable)
    required init(rootView: OrcaAgentViewRoot) { fatalError() }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError() }

    /// Lays out `card`'s view over `area`, the terminal's frame, adding or removing `panel`.
    static func layOut(_ panel: inout OrcaAgentViewPanel?, card: CardController, in content: NSView, area: NSRect) {
        let views = OrcaAgentViews.shared
        let mainPane = OrcaInstallQueuePanel.main(of: card)?.id
        let isCaptain = mainPane.map { OrcaCaptain.shared.isCaptain($0) } ?? false
        guard views.on.contains(card.id) || isCaptain, area.width > 200, area.height > 120 else {
            panel?.removeFromSuperview()
            panel = nil
            return
        }
        let view = panel ?? OrcaAgentViewPanel(card: card)
        if view.superview !== content { content.addSubview(view, positioned: .above, relativeTo: nil) }
        panel = view
        view.model.pane = OrcaStack.shown(in: card) ?? card.surfaceTree.first { _ in true }
        if !views.terminal.contains(card.id) {
            view.frame = area
            view.model.showing = true
        } else {
            let size = NSSize(width: isCaptain ? 116 : 112, height: 26)
            view.frame = NSRect(x: area.maxX - size.width - 10, y: area.minY + 8, width: size.width, height: size.height)
            view.model.showing = false
        }
    }

    /// The card's keyboard goes to the view's box while it shows, not to the terminal hidden under it.
    func takeFocus() {
        guard model.showing, let window else { return }
        window.makeFirstResponder(self)
        model.focusTick += 1
    }
}

/// One thing in the conversation, as the view draws it.
struct OrcaAgentItem: Equatable, Identifiable {
    enum Kind: Equatable {
        case you(String)
        case reply(String)
        case step(String)
    }

    let id: Int
    var kind: Kind
    /// A step's tool, the command it runs or the file it changes, why, and an edit's lines.
    var tool: String?
    var command: String?
    var why: String?
    var diff: OrcaAgentDiff?
}

/// Claude's conversation file as the view's items: your prompts, its text, and a line for each tool call.
/// Its subagents, tool output, thinking and Claude's own notes are left out.
enum OrcaAgentTranscript {
    /// The items in `data`'s whole lines, numbered from `first`, and how many bytes those lines take.
    static func parse(_ data: Data, first: Int = 0) -> (items: [OrcaAgentItem], consumed: Int) {
        var items: [OrcaAgentItem] = []
        var start = data.startIndex
        var consumed = 0
        while let newline = data[start...].firstIndex(of: 0x0A) {
            let line = data[start..<newline]
            start = data.index(after: newline)
            consumed = start - data.startIndex
            guard !line.isEmpty, let object = (try? JSONSerialization.jsonObject(with: line)) as? [String: Any] else { continue }
            for item in entries(object) { append(item, to: &items, first: first) }
        }
        return (items, consumed)
    }

    /// Adds `item`, numbered next, joining Claude's text that follows its own text.
    static func append(_ item: OrcaAgentItem, to items: inout [OrcaAgentItem], first: Int) {
        if case .reply(let text) = item.kind, let last = items.last, case .reply(let before) = last.kind {
            items[items.count - 1].kind = .reply(before + "\n\n" + text)
            return
        }
        items.append(OrcaAgentItem(id: first + items.count, kind: item.kind, tool: item.tool, command: item.command, why: item.why, diff: item.diff))
    }

    static func kinds(_ object: [String: Any]) -> [OrcaAgentItem.Kind] { entries(object).map(\.kind) }

    /// `object`'s items, unnumbered.
    static func entries(_ object: [String: Any]) -> [OrcaAgentItem] {
        guard object["isSidechain"] as? Bool != true, object["isMeta"] as? Bool != true,
              object["isCompactSummary"] as? Bool != true,
              let message = object["message"] as? [String: Any] else { return [] }
        switch object["type"] as? String {
        case "user":
            var raw: String
            if let text = message["content"] as? String {
                raw = text
            } else if let items = message["content"] as? [[String: Any]],
                      !items.contains(where: { $0["type"] as? String == "tool_result" }) {
                raw = items.compactMap { $0["type"] as? String == "text" ? $0["text"] as? String : nil }.joined(separator: "\n")
            } else {
                return []
            }
            while let open = raw.range(of: "<system-reminder>"),
                  let close = raw.range(of: "</system-reminder>", range: open.upperBound..<raw.endIndex) {
                raw.removeSubrange(open.lowerBound..<close.upperBound)
            }
            let text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !text.isEmpty, !ConversationReader.isWrapper(text), !text.hasPrefix("[Request interrupted") else { return [] }
            return [OrcaAgentItem(id: 0, kind: .you(text))]
        case "assistant":
            guard let items = message["content"] as? [[String: Any]] else { return [] }
            return items.compactMap { item in
                switch item["type"] as? String {
                case "text":
                    let text = (item["text"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                    return text.isEmpty ? nil : OrcaAgentItem(id: 0, kind: .reply(text))
                case "tool_use":
                    let name = item["name"] as? String ?? "", input = item["input"] as? [String: Any] ?? [:]
                    let command = (input["command"] as? String) ?? (input["file_path"] as? String) ?? (input["url"] as? String)
                    return OrcaAgentItem(id: 0, kind: .step(step(name, input)), tool: name, command: command,
                                         why: name == "Bash" ? input["description"] as? String : nil, diff: OrcaAgentDiff.of(name, input))
                default:
                    return nil
                }
            }
        default:
            return []
        }
    }

    /// A tool call in a few plain words: "Edit Foo.swift", "Run the tests".
    static func step(_ name: String, _ input: [String: Any]) -> String {
        func file(_ key: String) -> String {
            ((input[key] as? String).map { ($0 as NSString).lastPathComponent }) ?? ""
        }
        func short(_ text: String) -> String {
            let line = text.split(whereSeparator: \.isNewline).first.map(String.init) ?? text
            return line.count > 70 ? String(line.prefix(69)) + "…" : line
        }
        let words: String
        switch name {
        case "Bash": words = (input["description"] as? String).map(short) ?? "Run " + short(input["command"] as? String ?? "")
        case "Read": words = "Read " + file("file_path")
        case "Edit", "MultiEdit": words = "Edit " + file("file_path")
        case "Write": words = "Write " + file("file_path")
        case "NotebookEdit": words = "Edit " + file("notebook_path")
        case "Grep", "Glob": words = "Search for " + short(input["pattern"] as? String ?? "")
        case "WebSearch": words = "Search the web for " + short(input["query"] as? String ?? "")
        case "WebFetch": words = "Read " + (URL(string: input["url"] as? String ?? "")?.host ?? "a web page")
        case "Task", "Agent": words = "Agent: " + short(input["description"] as? String ?? "")
        case "TodoWrite": words = "Update the to-do list"
        case "AskUserQuestion": words = "Ask you a question"
        default: words = name.hasPrefix("mcp__") ? String(name.split(separator: "_").last ?? "") : name
        }
        return words.trimmingCharacters(in: .whitespaces).isEmpty ? name : words
    }
}

/// What a card's view shows: its pane's conversation, read as Claude writes it, and the pane's state.
@MainActor
final class OrcaAgentFeed: ObservableObject {
    /// How much of a long conversation file the first read takes, from its end.
    static let firstRead: UInt64 = 2 << 20
    static let keep = 400

    @Published private(set) var items: [OrcaAgentItem] = []
    @Published var showing = false { didSet { if showing != oldValue { poll() } } }
    @Published var focusTick = 0
    /// A message held until Claude is done.
    @Published private(set) var held: String?
    /// Why the last send didn't go, in a few words.
    @Published private(set) var note: String?
    @Published private(set) var file: String?
    /// Read from Claude's screen: its mode, and the menu it waits on.
    @Published private(set) var mode: OrcaAgentMode?
    @Published private(set) var options: [OrcaAgentScreen.Option] = []
    @Published private(set) var question: String?
    private var screenRead = Date.distantPast
    private var switchingMode = false

    weak var pane: Ghostty.SurfaceView? {
        didSet { if pane?.id != oldValue?.id { paneChanged() } }
    }
    let card: UUID
    private weak var cardController: CardController?
    private var offset: UInt64 = 0
    private var reading = false
    private var timer: AnyCancellable?
    private var watch: AnyCancellable?
    private var sending = false

    convenience init(card: CardController) {
        self.init(card: card.id)
        cardController = card
    }

    init(card: UUID) {
        self.card = card
        timer = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect().sink { [weak self] _ in self?.poll() }
        watch = ClaudeRuntime.shared.$phases.combineLatest(ClaudeRuntime.shared.$waits)
            .receive(on: RunLoop.main).sink { [weak self] _, _ in self?.sendHeld() }
    }

    var paneID: UUID? { pane?.id }

    private func paneChanged() {
        items = []
        offset = 0
        file = nil
        held = nil
        note = nil
        mode = nil
        options = []
        question = nil
        poll()
    }

    private func poll() {
        guard showing, let id = paneID else { return }
        readScreen()
        guard !reading else { return }
        let path = ClaudeRuntime.shared.conversations[id]
        if path != file {
            file = path
            items = []
            offset = 0
        }
        guard let path else { return }
        reading = true
        let start = offset, first = (items.last?.id ?? -1) + 1
        DispatchQueue.global(qos: .utility).async {
            let read = Self.read(path, from: start, first: first)
            DispatchQueue.main.async { [weak self] in
                MainActor.assumeIsolated {
                    self?.reading = false
                    if let read { self?.received(read, from: path) }
                }
            }
        }
    }

    /// What a read of `path` found, unless the pane has moved on to another file.
    func received(_ read: (items: [OrcaAgentItem], offset: UInt64, restarted: Bool), from path: String) {
        if file == nil { file = path }
        guard file == path else { return }
        if read.restarted { items = [] }
        offset = read.offset
        guard !read.items.isEmpty else { return }
        var all = items
        for item in read.items { OrcaAgentTranscript.append(item, to: &all, first: (all.last?.id ?? -1) + 1) }
        items = Array(all.suffix(Self.keep))
    }

    /// The items past `offset`; a first read starts near the end of a long file, at a whole line.
    nonisolated static func read(_ path: String, from offset: UInt64, first: Int) -> (items: [OrcaAgentItem], offset: UInt64, restarted: Bool)? {
        guard let handle = FileHandle(forReadingAtPath: path) else { return nil }
        defer { try? handle.close() }
        guard let end = try? handle.seekToEnd() else { return nil }
        if end == offset { return ([], offset, false) }
        let restarted = end < offset
        var start = restarted ? 0 : offset
        var skipFirstLine = false
        if start == 0, end > firstRead {
            start = end - firstRead
            skipFirstLine = true
        }
        guard (try? handle.seek(toOffset: start)) != nil, var data = try? handle.readToEnd() else { return nil }
        if skipFirstLine, let newline = data.firstIndex(of: 0x0A) {
            start += UInt64(newline - data.startIndex + 1)
            data = data[data.index(after: newline)...]
        }
        let parsed = OrcaAgentTranscript.parse(Data(data), first: first)
        return (parsed.items, start + UInt64(parsed.consumed), restarted)
    }

    // MARK: - What Claude does now

    var working: Bool { paneID.map { !ClaudeRuntime.shared.phase($0).isOff } ?? false }
    var wait: PaneWait? { paneID.flatMap { ClaudeRuntime.shared.waits[$0] } }
    var step: String? { paneID.flatMap { ClaudeRuntime.shared.steps[$0]?.words } }
    var asking: String? { paneID.flatMap { ClaudeRuntime.shared.actions[$0] } }
    var runsClaude: Bool { pane.map { OrcaStack.agent(in: $0) == .claude } ?? (file != nil) }

    /// The step Claude asks permission for: the last one it started.
    var pending: OrcaAgentItem? {
        guard case .permission? = wait, let last = items.last, case .step = last.kind else { return nil }
        return last
    }

    /// Claude's mode every second, and its menu at once while it waits on you.
    private func readScreen(now: Bool = false) {
        let asks = wait?.asksOwner == true
        guard let pane, runsClaude, now || asks || Date().timeIntervalSince(screenRead) >= 1 else {
            if !runsClaude, mode != nil { mode = nil }
            return
        }
        screenRead = Date()
        let screen = TicketDelivery.screen(of: pane)
        let found = OrcaAgentScreen.mode(screen)
        if mode != found { mode = found }
        let menu = asks ? OrcaAgentScreen.options(screen) : []
        if options != menu { options = menu }
        let asked = asks ? OrcaAgentScreen.question(screen) : nil
        if question != asked { question = asked }
    }

    private func key(_ key: Ghostty.Input.Key, mods: Ghostty.Input.Mods = []) {
        guard let model = pane?.surfaceModel else { return }
        model.sendKeyEvent(Ghostty.Input.KeyEvent(key: key, action: .press, mods: mods))
        model.sendKeyEvent(Ghostty.Input.KeyEvent(key: key, action: .release, mods: mods))
    }

    /// Picks option `number` of the menu Claude shows now; false when it shows none with that number.
    @discardableResult
    func pick(_ number: Int) -> Bool {
        guard let pane, let model = pane.surfaceModel,
              OrcaAgentScreen.options(TicketDelivery.screen(of: pane)).contains(where: { $0.number == number }) else {
            note = "Claude's question isn't on screen. Open the terminal to answer it."
            return false
        }
        NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
        _ = model.perform(action: TicketDelivery.textAction("\(number)"))
        return true
    }

    func cancelMenu() {
        switch wait {
        case .permission?: answer(false)
        case .question?:
            guard let pane, !OrcaAgentScreen.options(TicketDelivery.screen(of: pane)).isEmpty else { return }
            key(.escape)
        default: break
        }
    }

    func stop() {
        guard working, wait?.asksOwner != true else { return }
        NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
        key(.escape)
    }

    /// Presses Shift-Tab until Claude's footer shows `target`, at most once round its modes.
    func switchMode(to target: OrcaAgentMode) {
        guard !switchingMode, pane != nil, mode != target else { return }
        switchingMode = true
        NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
        Task { @MainActor in
            defer { switchingMode = false }
            for _ in 0..<OrcaAgentMode.allCases.count {
                key(.tab, mods: .shift)
                try? await Task.sleep(for: .milliseconds(250))
                readScreen(now: true)
                if mode == target { return }
            }
            note = "Claude didn't offer \(target.name) here. Switch it in the terminal."
        }
    }

    #if DEBUG
    /// Sets what the screen would show, for pictures in tests.
    func preview(mode: OrcaAgentMode?, options: [OrcaAgentScreen.Option] = [], question: String? = nil, held: String? = nil) {
        self.mode = mode
        self.options = options
        self.question = question
        self.held = held
    }
    #endif

    /// The held message, taken back to edit.
    func takeHeld() -> String? {
        defer { held = nil }
        return held
    }

    // MARK: - Sending

    /// Sends `text` into the terminal's Claude, or holds it until Claude is done.
    func send(_ text: String) {
        let text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        note = nil
        if working || wait?.asksOwner == true || sending {
            held = text
            return
        }
        type(text)
    }

    func dropHeld() { held = nil }

    private func sendHeld() {
        guard let text = held, !working, wait?.asksOwner != true, !sending else { return }
        held = nil
        type(text)
    }

    private func type(_ text: String) {
        guard let pane, let canvas = cardController?.canvas else {
            note = "The terminal isn't ready."
            return
        }
        sending = true
        let target = canvas.orcaPane(pane)
        Task { @MainActor in
            let outcome = await OrcaTypist.shared.type(text, into: target)
            sending = false
            switch outcome {
            case .sent: note = nil
            case .refused:
                held = text
                note = "The terminal's box has text in it. Open the terminal to clear it."
            case .typedNotSubmitted, .requeued:
                note = "Typed into the terminal but not sent. Open the terminal to check it."
            }
        }
    }

    // MARK: - Answering

    /// Answers Claude's permission question as its menu shows it now; false when no menu shows.
    @discardableResult
    func answer(_ allow: Bool) -> Bool {
        guard let pane, let canvas = cardController?.canvas else { return false }
        let session = canvas.orcaPane(pane).session
        guard PermissionMenu.parse(screen: TicketDelivery.screen(of: pane, session: session)) != nil,
              let model = pane.surfaceModel else {
            note = "Claude's question isn't on screen. Open the terminal to answer it."
            return false
        }
        NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
        if allow {
            _ = model.perform(action: TicketDelivery.textAction("1"))
        } else {
            model.sendKeyEvent(Ghostty.Input.KeyEvent(key: .escape, action: .press, mods: []))
            model.sendKeyEvent(Ghostty.Input.KeyEvent(key: .escape, action: .release, mods: []))
        }
        return true
    }

    func showTerminal() {
        OrcaAgentViews.shared.showTerminal(card, true)
        if let pane { cardController?.focusSurface(pane) }
    }

    func showView() {
        OrcaAgentViews.shared.showTerminal(card, false)
    }
}

// MARK: - The view

struct OrcaAgentViewRoot: View {
    @ObservedObject var model: OrcaAgentFeed
    @ObservedObject var captain = OrcaCaptain.shared

    private var isCaptain: Bool { model.paneID.map { captain.isCaptain($0) } ?? false }

    var body: some View {
        if model.showing {
            OrcaAgentConversation(model: model)
        } else {
            Button { model.showView() } label: {
                HStack(spacing: 6) {
                    if isCaptain {
                        OrcaCaptainCompass(size: 12)
                        Text("Show chat")
                    } else {
                        Label("Wex view", systemImage: "text.bubble")
                    }
                }
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(isCaptain ? OrcaCaptainPalette.amberBright : WexTheme.textPrimary)
                .padding(.horizontal, 10)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .background(Capsule().fill(WexTheme.surfaceRaised))
                .overlay(Capsule().stroke(isCaptain ? OrcaCaptainPalette.amberBorder : WexTheme.rowRule))
            }
            .buttonStyle(OrcaMonitorPressStyle())
            .help(isCaptain ? "Return to Captain chat" : "Show this card's Claude in the Wex view")
            .accessibilityLabel(isCaptain ? "Show Captain chat" : "Show Wex view")
        }
    }
}

struct OrcaAgentConversation: View {
    @ObservedObject var model: OrcaAgentFeed
    @ObservedObject var runtime = ClaudeRuntime.shared
    @ObservedObject var captain = OrcaCaptain.shared
    @State private var draft = ""
    @State private var opened: Set<Int> = []
    @State private var diffs: Set<Int> = []
    @FocusState private var focused: Bool
    @State private var width: CGFloat = 800

    /// Below this width the header merges its pills and the cards stack their buttons.
    static let compactWidth: CGFloat = 460
    private var compact: Bool { width < Self.compactWidth }

    private var isCaptain: Bool { model.paneID.map { captain.isCaptain($0) } ?? false }
    private var zone: String? { model.paneID.flatMap { captain.zones[$0]?.name } }
    private var zoneTerminals: [String] { model.paneID.flatMap { captain.zones[$0]?.terminals } ?? [] }

    var body: some View {
        VStack(spacing: 0) {
            if isCaptain {
                OrcaCaptainHeaderView(zone: zone) { model.showTerminal() }
                Rectangle().fill(OrcaCaptainMetrics.barRule).frame(height: 1)
                conversation
                bottom
            } else {
                OrcaAgentHeader(model: model, compact: compact)
                conversation
                Rectangle().fill(WexTheme.rowRule).frame(height: 1)
                bottom
                OrcaAgentFooter(model: model, compact: compact)
            }
        }
        .background(isCaptain ? OrcaCaptainMetrics.pane : OrcaAgentLook.header)
        .background(GeometryReader { proxy in
            Color.clear.onAppear { width = proxy.size.width }.onChange(of: proxy.size.width) { _, new in width = new }
        })
        .onChange(of: model.focusTick) { _, _ in focused = true }
        .onAppear { focused = true }
    }

    @ViewBuilder
    private var conversation: some View {
        if !model.runsClaude {
            if isCaptain {
                OrcaCaptainEmptyView(ready: false)
            } else {
                notRunning
            }
        } else if model.file == nil && model.held == nil {
            if isCaptain {
                OrcaCaptainEmptyView(ready: true, zone: zone)
            } else {
                ready
            }
        } else if isCaptain && model.items.isEmpty && model.held == nil {
            OrcaCaptainEmptyView(ready: true, zone: zone)
        } else {
            ScrollViewReader { reader in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: isCaptain ? 18 : 10) {
                        ForEach(groups, id: \.id) { group($0) }
                        if let held = model.held {
                            if isCaptain { heldRow(held) } else { queuedPrompt(held) }
                        }
                        Color.clear.frame(height: 1).id("end")
                    }
                    .padding(isCaptain ? EdgeInsets(top: 22, leading: 28, bottom: 12, trailing: 28) : EdgeInsets(top: 14, leading: 14, bottom: 14, trailing: 14))
                    .frame(maxWidth: isCaptain ? 760 : .infinity, alignment: .leading)
                    .frame(maxWidth: .infinity)
                }
                .onAppear { reader.scrollTo("end", anchor: .bottom) }
                .onChange(of: model.items.last) { _, _ in reader.scrollTo("end", anchor: .bottom) }
                .onChange(of: model.held) { _, _ in reader.scrollTo("end", anchor: .bottom) }
                .onChange(of: captain.revision) { _, _ in
                    DispatchQueue.main.async { reader.scrollTo("end", anchor: .bottom) }
                }
            }
        }
    }

    static let suggestions = ["Summarize recent changes", "Run the changed tests", "Review the current diff"]

    /// A new card: Claude waits, with a few things to ask it.
    private var ready: some View {
        VStack(spacing: 10) {
            Circle().fill(Color(losttyHex: 0xD97757)).frame(width: 28, height: 28)
                .overlay(Text("C").font(OrcaAgentLook.mono).foregroundStyle(.white))
            Text("Claude is ready").font(OrcaAgentLook.mono).foregroundStyle(WexTheme.textPrimary)
            Text("Replies, edits and permission asks show here. The real terminal stays one click away.")
                .font(OrcaAgentLook.mono).foregroundStyle(WexTheme.textSecondary).multilineTextAlignment(.center)
                .frame(maxWidth: 320)
            if let folder = model.pane?.pwd.map({ ($0 as NSString).lastPathComponent }) {
                Label(folder, systemImage: "folder").font(OrcaAgentLook.mono).foregroundStyle(WexTheme.textSecondary)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(Capsule().fill(OrcaAgentLook.raised))
            }
            VStack(spacing: 6) {
                ForEach(Self.suggestions, id: \.self) { text in
                    Button { model.send(text) } label: {
                        Text(text).font(OrcaAgentLook.mono).foregroundStyle(WexTheme.textPrimary)
                            .padding(.horizontal, 12).frame(height: 28)
                            .background(RoundedRectangle(cornerRadius: 8).fill(OrcaAgentLook.raised))
                            .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(OrcaAgentLook.rule))
                    }
                    .buttonStyle(OrcaAgentHoverStyle())
                }
            }
            .padding(.top, 6)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// The terminal runs no Claude: it quit, crashed, or never started.
    private var notRunning: some View {
        VStack(spacing: 10) {
            Image(systemName: "exclamationmark.triangle.fill").font(OrcaAgentLook.mono).foregroundStyle(OrcaAgentLook.amber)
            Text("Claude isn't running here").font(OrcaAgentLook.mono).foregroundStyle(WexTheme.textPrimary)
            Text("It quit or hasn't started. Its conversation is saved; start it again in the terminal.")
                .font(OrcaAgentLook.mono).foregroundStyle(WexTheme.textSecondary).multilineTextAlignment(.center)
                .frame(maxWidth: 320)
            Button { model.showTerminal() } label: { Label("Open terminal", systemImage: "terminal") }
                .buttonStyle(OrcaAgentActionStyle(kind: .primary))
                .padding(.top, 4)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// Steps in a row fold into one line.
    private struct Group: Identifiable {
        let id: Int
        var item: OrcaAgentItem?
        var steps: [String] = []
        var stepItems: [OrcaAgentItem] = []
    }

    private var groups: [Group] {
        var groups: [Group] = []
        for item in model.items {
            if isCaptain, case .reply = item.kind, let last = groups.last, last.item == nil {
                groups[groups.count - 1] = Group(id: last.id, item: item, steps: last.steps)
                continue
            }
            if case .step(let words) = item.kind {
                if let last = groups.last, last.item == nil {
                    groups[groups.count - 1].steps.append(words)
                    groups[groups.count - 1].stepItems.append(item)
                } else {
                    groups.append(Group(id: item.id, steps: [words], stepItems: [item]))
                }
            } else {
                groups.append(Group(id: item.id, item: item))
            }
        }
        return groups
    }

    @ViewBuilder
    private func group(_ group: Group) -> some View {
        if let item = group.item {
            switch item.kind {
            case .you(let text):
                if isCaptain {
                    you(text)
                } else {
                    HStack(alignment: .top, spacing: 8) {
                        Text("❯").foregroundStyle(OrcaAgentLook.orange)
                        Text(text).foregroundStyle(WexTheme.textPrimary).textSelection(.enabled)
                    }
                    .font(OrcaAgentLook.mono)
                    .padding(.vertical, 5)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(OrcaAgentLook.raised.padding(.horizontal, -6))
                }
            case .reply(let text):
                if let pane = model.paneID, isCaptain {
                    captainReply(text, group: group, item: item, pane: pane)
                } else {
                    reply(text)
                }
            case .step: EmptyView()
            }
        } else if !isCaptain {
            steps(group)
        }
    }

    /// The mockup's reply: promises pinned on the right above it, the Captain's mark and name, the words
    /// indented under them with terminal chips, then cards and the folded steps as sources.
    private func captainReply(_ text: String, group: Group, item: OrcaAgentItem, pane: UUID) -> some View {
        let parts = captain.attachments(for: item.id, items: model.items, pane: pane)
        return VStack(alignment: .leading, spacing: 0) {
            ForEach(parts.filter { $0.promise != nil }) { part in
                HStack {
                    Spacer(minLength: 40)
                    OrcaCaptainAttachmentView(part: part, pane: pane, captain: captain, extras: false)
                }
                .padding(.bottom, 18)
            }
            OrcaCaptainSpeakerHeader().padding(.bottom, 6)
            VStack(alignment: .leading, spacing: 0) {
                OrcaCaptainWords(text: text, terminals: zoneTerminals) { captain.visit($0, from: pane) }
                let cards = parts.filter { $0.promise == nil && ($0.decision != nil || $0.rule != nil || $0.receipt != nil || $0.result != nil) }
                ForEach(cards) { part in
                    OrcaCaptainAttachmentView(part: part, pane: pane, captain: captain, extras: false).padding(.top, 12)
                }
                let named = parts.flatMap { $0.terminals ?? [] }.filter { !text.contains($0) }
                if !named.isEmpty {
                    HStack(spacing: 6) {
                        ForEach(named, id: \.self) { name in OrcaCaptainTerminalChip(name: name) { captain.visit(name, from: pane) } }
                    }
                    .padding(.top, 10)
                }
                let found = group.steps + parts.flatMap { $0.sources ?? [] }
                if !found.isEmpty { sources(group.id, found) }
            }
            .padding(.leading, 30)
        }
    }

    private func sources(_ id: Int, _ lines: [String]) -> some View {
        let open = opened.contains(id)
        let toggle = { if open { opened.remove(id) } else { opened.insert(id) } }
        return VStack(alignment: .leading, spacing: 6) {
            Button(action: toggle) {
                HStack(spacing: 5) {
                    Text("Show sources")
                    Image(systemName: "chevron.down").font(.system(size: 8.5, weight: .semibold))
                        .rotationEffect(.degrees(open ? 180 : 0))
                }
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(OrcaCaptainPalette.textTertiary)
                .padding(.vertical, 3)
                .contentShape(Rectangle())
            }
            .buttonStyle(OrcaMonitorPressStyle())
            .modifier(WexKeyFocus(radius: 6, action: toggle))
            .accessibilityLabel(open ? "Hide sources" : "Show sources")
            if open {
                VStack(alignment: .leading, spacing: 2) {
                    ForEach(Array(lines.enumerated()), id: \.offset) { _, step in
                        Text(step).frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .font(.system(size: 12.5))
                .foregroundStyle(WexTheme.textSecondary)
                .lineSpacing(4)
                .padding(.horizontal, 12).padding(.vertical, 9)
                .background(RoundedRectangle(cornerRadius: 8).fill(WexTheme.surface))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(WexTheme.rowRule))
            }
        }
        .padding(.top, 8)
    }

    private func you(_ text: String) -> some View {
        HStack {
            Spacer(minLength: 60)
            if isCaptain {
                let shape = UnevenRoundedRectangle(topLeadingRadius: 14, bottomLeadingRadius: 14,
                                                   bottomTrailingRadius: 4, topTrailingRadius: 14, style: .continuous)
                Text(text).font(.system(size: 13.5)).foregroundStyle(WexTheme.textPrimary)
                    .lineSpacing(3)
                    .textSelection(.enabled)
                    .lineLimit(12)
                    .padding(.horizontal, 14).padding(.vertical, 9)
                    .background(shape.fill(OrcaCaptainMetrics.raised))
                    .overlay(shape.strokeBorder(WexTheme.rowRule))
            }
        }
    }

    private func reply(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 8) {
            Text("⏺").font(OrcaAgentLook.mono).foregroundStyle(.white)
            OrcaAgentReply(text: text)
        }
    }

    static func markdown(_ text: String) -> AttributedString {
        (try? AttributedString(markdown: text, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)))
            ?? AttributedString(text)
    }

    private func steps(_ group: Group) -> some View {
        let folds = group.stepItems.count > 2
        let open = opened.contains(group.id) || !folds
        let toggle = { if opened.contains(group.id) { opened.remove(group.id) } else { opened.insert(group.id) } }
        return VStack(alignment: .leading, spacing: 4) {
            if folds {
                Button(action: toggle) {
                    HStack(spacing: 6) {
                        Text(open ? "⌄" : "›")
                        Text(open ? "\(group.stepItems.count) steps" : "\(group.stepItems.count) steps · \(TurnMask.masked(group.steps.last ?? ""))").lineLimit(1)
                    }
                    .font(OrcaAgentLook.mono).foregroundStyle(OrcaAgentLook.muted)
                    .contentShape(Rectangle())
                }
                .buttonStyle(OrcaAgentHoverStyle())
                .help(open ? "Fold the steps" : "Show each step")
            }
            if open {
                ForEach(group.stepItems) { stepLine($0) }
            }
        }
        .padding(.leading, 16)
    }

    private func stepLine(_ item: OrcaAgentItem) -> some View {
        let words: String = { if case .step(let words) = item.kind { return words }; return "" }()
        let shown = diffs.contains(item.id)
        return VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 6) {
                Text(TurnMask.masked(words)).font(OrcaAgentLook.mono).foregroundStyle(OrcaAgentLook.muted).lineLimit(1)
                if let diff = item.diff, !(diff.added.isEmpty && diff.removed.isEmpty) {
                    Button { if shown { diffs.remove(item.id) } else { diffs.insert(item.id) } } label: {
                        HStack(spacing: 4) {
                            Text("+\(diff.added.count)").foregroundStyle(OrcaAgentLook.green)
                            Text("−\(diff.removed.count)").foregroundStyle(OrcaAgentLook.red)
                            Image(systemName: "chevron.down").font(OrcaAgentLook.mono).foregroundStyle(WexTheme.textSecondary)
                                .rotationEffect(.degrees(shown ? 180 : 0))
                        }
                        .font(OrcaAgentLook.mono)
                        .padding(.horizontal, 6).padding(.vertical, 1)
                        .background(RoundedRectangle(cornerRadius: 5).fill(OrcaAgentLook.raised))
                    }
                    .buttonStyle(OrcaAgentHoverStyle())
                    .help(shown ? "Hide the change" : "Show the change")
                }
            }
            if shown, let diff = item.diff {
                HStack(alignment: .top) {
                    Text("⎿").font(OrcaAgentLook.mono).foregroundStyle(OrcaAgentLook.muted)
                    OrcaAgentDiffView(diff: diff)
                }
            }
        }
    }

    private func queuedPrompt(_ text: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("❯ " + text).lineLimit(6)
            HStack {
                Text("Queued until Claude finishes")
                Spacer(minLength: 4)
                Button("Edit") {
                    if let held = model.takeHeld() { draft = held }
                    focused = true
                }
                Button("Cancel") { model.dropHeld() }
            }
            .buttonStyle(OrcaMonitorPressStyle())
        }
        .font(OrcaAgentLook.mono)
        .foregroundStyle(OrcaAgentLook.muted)
    }

    private func heldRow(_ text: String) -> some View {
        HStack {
            Spacer(minLength: 60)
            VStack(alignment: .trailing, spacing: 4) {
                Text(text).font(.system(size: 13)).foregroundStyle(WexTheme.textSecondary).lineLimit(6)
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 12).stroke(isCaptain ? WexTheme.rowRule : OrcaAgentLook.ruleStrong, style: StrokeStyle(lineWidth: 1, dash: [4, 3])))
                HStack(spacing: 8) {
                    Text(isCaptain ? "Sends when Claude is done" : "Queued · sends when Claude finishes").font(.system(size: 10.5)).foregroundStyle(WexTheme.textSecondary)
                    if !isCaptain {
                        Button("Edit") {
                            if let held = model.takeHeld() { draft = held }
                            focused = true
                        }
                        .buttonStyle(OrcaAgentHoverStyle())
                        .font(.system(size: 10.5, weight: .medium)).foregroundStyle(WexTheme.textPrimary)
                    }
                    Button("Cancel") { model.dropHeld() }
                        .buttonStyle(OrcaMonitorPressStyle())
                        .font(.system(size: 10.5)).foregroundStyle(WexTheme.accent)
                }
            }
        }
    }

    // MARK: - Bottom

    @ViewBuilder
    private var bottom: some View {
        if isCaptain { captainBottom } else { plainBottom }
    }

    /// The mockup's dock: suggestions, then one box with the amber send inside it.
    private var captainBottom: some View {
        VStack(alignment: .leading, spacing: 9) {
            status
            if let pane = model.paneID, captain.pending(pane) == nil, !model.working, model.held == nil {
                OrcaCaptainSuggestionsView(quiet: model.items.isEmpty) { model.send($0) }
            }
            HStack(spacing: 8) {
                TextField("", text: $draft, prompt: Text("Ask Captain or give a direction…")
                    .foregroundStyle(OrcaCaptainPalette.textTertiary), axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13.5))
                    .lineLimit(1...8)
                    .focused($focused)
                    .onSubmit(send)
                Button(action: send) {
                    Image(systemName: "arrow.up").font(.system(size: 12, weight: .bold))
                        .foregroundStyle(OrcaCaptainPalette.amberInk)
                        .frame(width: 30, height: 30)
                        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(OrcaCaptainPalette.amber))
                        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(OrcaCaptainPalette.amberBright))
                }
                .buttonStyle(OrcaMonitorPressStyle())
                .help("Send (Return)")
                .accessibilityLabel("Send message")
            }
            .padding(.leading, 14).padding([.trailing, .vertical], 6)
            .background(RoundedRectangle(cornerRadius: 11, style: .continuous).fill(OrcaCaptainMetrics.inset))
            .overlay(RoundedRectangle(cornerRadius: 11, style: .continuous)
                .strokeBorder(focused ? OrcaCaptainPalette.amber : OrcaCaptainMetrics.hairline))
            .background(RoundedRectangle(cornerRadius: 12.5, style: .continuous)
                .stroke(OrcaCaptainPalette.amber.opacity(focused ? 0.2 : 0), lineWidth: 2.5).padding(-1.25))
            if let note = model.note {
                Text(note).font(.system(size: 11)).foregroundStyle(WexTheme.textSecondary)
            }
        }
        .padding(EdgeInsets(top: 8, leading: 24, bottom: 18, trailing: 24))
        .disabled(!model.runsClaude)
    }

    private var plainBottom: some View {
        VStack(alignment: .leading, spacing: 8) {
            status
            HStack(alignment: .bottom, spacing: 8) {
                let sendColor = isCaptain ? OrcaCaptainPalette.amber : OrcaAgentLook.orange
                let sendInk = isCaptain ? OrcaCaptainPalette.amberInk : WexTheme.textPrimary
                let emptyDraft = draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text("❯").foregroundStyle(sendColor)
                    TextField("Message Claude", text: $draft, axis: .vertical)
                        .textFieldStyle(.plain)
                        .lineLimit(1...8)
                        .focused($focused)
                        .onSubmit(send)
                        .onExitCommand {
                            if model.wait?.asksOwner == true { model.cancelMenu() } else { model.stop() }
                        }
                }
                .font(OrcaAgentLook.mono)
                .padding(.horizontal, 10).padding(.vertical, 8)
                .background(RoundedRectangle(cornerRadius: 10).fill(OrcaAgentLook.raised))
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(focused ? sendColor : OrcaAgentLook.rule))
                Button(action: send) {
                    Image(systemName: "arrow.up").font(OrcaAgentLook.mono)
                        .foregroundStyle(emptyDraft ? WexTheme.textSecondary : sendInk)
                        .frame(width: 30, height: 30)
                        .background(Circle().fill(emptyDraft ? OrcaAgentLook.raised : sendColor))
                }
                .buttonStyle(OrcaMonitorPressStyle())
                .disabled(emptyDraft)
                .help("Send (Return)")
                .accessibilityLabel("Send message")
            }
            if let note = model.note {
                Text(note).font(OrcaAgentLook.mono).foregroundStyle(WexTheme.textSecondary)
            }
        }
        .padding(.horizontal, 14).padding(.top, 8)
        .disabled(!model.runsClaude)
    }

    @ViewBuilder
    private var status: some View {
        if isCaptain {
            captainStatus
        } else {
            switch model.wait {
            case .permission?: OrcaAgentMenu(model: model, permission: true, pending: model.pending)
            case .question?: OrcaAgentMenu(model: model, permission: false)
            case .failed? where !model.working:
                HStack(spacing: 8) {
                    Image(systemName: "exclamationmark.octagon.fill").font(OrcaAgentLook.mono).foregroundStyle(OrcaAgentLook.red)
                    Text("Claude's turn ended with an error.").font(OrcaAgentLook.mono).foregroundStyle(WexTheme.textPrimary)
                    Spacer(minLength: 4)
                    Button("Show output") { model.showTerminal() }.buttonStyle(OrcaAgentActionStyle(kind: .quiet))
                }
                .padding(.horizontal, 12).padding(.vertical, 8)
                .background(RoundedRectangle(cornerRadius: 10).fill(OrcaAgentLook.red.opacity(0.08)))
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(OrcaAgentLook.red.opacity(0.3)))
            default:
                if model.working {
                    OrcaAgentWorkingBar(model: model, step: model.paneID.flatMap { runtime.steps[$0] })
                }
            }
        }
    }

    @ViewBuilder
    private var captainStatus: some View {
        switch model.wait {
        case .permission?:
            HStack(spacing: 8) {
                Circle().fill(Color.orange).frame(width: 7, height: 7)
                Text("Claude asks: \(model.asking ?? "may it go on?")").font(.system(size: 12)).foregroundStyle(WexTheme.textPrimary)
                    .lineLimit(2)
                Spacer()
                Button("Deny") { model.answer(false) }.buttonStyle(OrcaAgentChoiceStyle(primary: false))
                Button("Allow") { model.answer(true) }.buttonStyle(OrcaAgentChoiceStyle(primary: true))
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.orange.opacity(0.12)))
        case .question?:
            HStack(spacing: 8) {
                Circle().fill(Color.orange).frame(width: 7, height: 7)
                Text("Claude has a question for you.").font(.system(size: 12)).foregroundStyle(WexTheme.textPrimary)
                Spacer()
                Button("Answer in the terminal") { model.showTerminal() }.buttonStyle(OrcaAgentChoiceStyle(primary: true))
            }
            .padding(10)
            .background(RoundedRectangle(cornerRadius: 10).fill(Color.orange.opacity(0.12)))
        default:
            if model.working {
                HStack(spacing: 7) {
                    ProgressView().controlSize(.mini)
                    Text(model.step ?? "Thinking…").font(.system(size: 11.5)).foregroundStyle(WexTheme.textSecondary).lineLimit(1)
                }
            }
        }
    }

    private func send() {
        let text = draft
        guard !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else { return }
        draft = ""
        NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
        model.send(text)
    }
}

/// Allow and Deny: a filled button and a quiet one, lighter on hover and smaller pressed.
struct OrcaAgentChoiceStyle: ButtonStyle {
    let primary: Bool

    func makeBody(configuration: Configuration) -> some View {
        Choice(configuration: configuration, primary: primary)
    }

    private struct Choice: View {
        let configuration: Configuration
        let primary: Bool
        @State private var hovered = false

        var body: some View {
            configuration.label
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(primary ? Color.white : WexTheme.textPrimary)
                .padding(.horizontal, 12).padding(.vertical, 5)
                .background(RoundedRectangle(cornerRadius: 7).fill(primary ? WexTheme.accent : WexTheme.surfaceRaised))
                .brightness(hovered ? 0.1 : 0)
                .scaleEffect(configuration.isPressed ? 0.95 : 1)
                .onHover { hovered = $0 }
                .backport.pointerStyle(.link)
                .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
                .animation(.easeOut(duration: 0.12), value: hovered)
        }
    }
}
#endif
