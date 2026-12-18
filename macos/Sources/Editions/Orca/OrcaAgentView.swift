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
            for kind in kinds(object) { append(kind, to: &items, first: first) }
        }
        return (items, consumed)
    }

    /// Adds `kind`, joining Claude's text that follows its own text.
    static func append(_ kind: OrcaAgentItem.Kind, to items: inout [OrcaAgentItem], first: Int) {
        if case .reply(let text) = kind, let last = items.last, case .reply(let before) = last.kind {
            items[items.count - 1].kind = .reply(before + "\n\n" + text)
            return
        }
        items.append(OrcaAgentItem(id: first + items.count, kind: kind))
    }

    static func kinds(_ object: [String: Any]) -> [OrcaAgentItem.Kind] {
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
            return [.you(text)]
        case "assistant":
            guard let items = message["content"] as? [[String: Any]] else { return [] }
            return items.compactMap { item in
                switch item["type"] as? String {
                case "text":
                    let text = (item["text"] as? String ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
                    return text.isEmpty ? nil : .reply(text)
                case "tool_use":
                    return .step(step(item["name"] as? String ?? "", item["input"] as? [String: Any] ?? [:]))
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
        poll()
    }

    private func poll() {
        guard showing, !reading, let id = paneID else { return }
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
        for item in read.items { OrcaAgentTranscript.append(item.kind, to: &all, first: (all.last?.id ?? -1) + 1) }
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
    @FocusState private var focused: Bool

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
                top
                Rectangle().fill(WexTheme.rowRule).frame(height: 1)
                conversation
                Rectangle().fill(WexTheme.rowRule).frame(height: 1)
                bottom
            }
        }
        .background(isCaptain ? OrcaCaptainMetrics.pane : WexTheme.terminalBackground)
        .onChange(of: model.focusTick) { _, _ in focused = true }
        .onAppear { focused = true }
    }

    private var top: some View {
        HStack(spacing: 8) {
            Text("Claude").font(.system(size: 12.5, weight: .semibold)).foregroundStyle(WexTheme.textPrimary)
            Text("Wex view · trial").font(.system(size: 10.5, weight: .medium)).foregroundStyle(WexTheme.textSecondary)
                .padding(.horizontal, 6).padding(.vertical, 2)
                .background(Capsule().fill(WexTheme.surfaceRaised))
            Spacer()
            Button { model.showTerminal() } label: {
                Label("Terminal", systemImage: "terminal").font(.system(size: 11.5))
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background(RoundedRectangle(cornerRadius: 6).fill(WexTheme.surfaceRaised.opacity(0.7)))
            }
            .buttonStyle(OrcaMonitorPressStyle())
            .help("Show the real terminal. Every Claude menu and command works there.")
        }
        .padding(.horizontal, 12)
        .frame(height: 34)
    }

    @ViewBuilder
    private var conversation: some View {
        if !model.runsClaude {
            if isCaptain {
                OrcaCaptainEmptyView(ready: false)
            } else {
                empty("Start Claude in this terminal to see it here.")
            }
        } else if model.file == nil && model.held == nil {
            if isCaptain {
                OrcaCaptainEmptyView(ready: true, zone: zone)
            } else {
                empty("The conversation shows after Claude's next message or turn end. Send one below to start.")
            }
        } else if isCaptain && model.items.isEmpty && model.held == nil {
            OrcaCaptainEmptyView(ready: true, zone: zone)
        } else {
            ScrollViewReader { reader in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: isCaptain ? 18 : 10) {
                        ForEach(groups, id: \.id) { group($0) }
                        if let held = model.held { heldRow(held) }
                        Color.clear.frame(height: 1).id("end")
                    }
                    .padding(isCaptain ? EdgeInsets(top: 22, leading: 28, bottom: 12, trailing: 28) : EdgeInsets(top: 14, leading: 14, bottom: 14, trailing: 14))
                    .frame(maxWidth: 760, alignment: .leading)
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

    private func empty(_ text: String) -> some View {
        Text(text).font(.system(size: 12.5)).foregroundStyle(WexTheme.textSecondary)
            .multilineTextAlignment(.center).padding(24)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    /// Steps in a row fold into one line.
    private struct Group: Identifiable {
        let id: Int
        var item: OrcaAgentItem?
        var steps: [String] = []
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
                } else {
                    groups.append(Group(id: item.id, steps: [words]))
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
            case .you(let text): you(text)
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
            } else {
                Text(text).font(.system(size: 13)).foregroundStyle(WexTheme.textPrimary)
                    .textSelection(.enabled)
                    .lineLimit(12)
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 12).fill(WexTheme.surfaceRaised))
            }
        }
    }

    private func reply(_ text: String) -> some View {
        Text(Self.markdown(text)).font(.system(size: 13)).foregroundStyle(WexTheme.textPrimary)
            .lineSpacing(2.5)
            .textSelection(.enabled)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    static func markdown(_ text: String) -> AttributedString {
        (try? AttributedString(markdown: text, options: .init(interpretedSyntax: .inlineOnlyPreservingWhitespace)))
            ?? AttributedString(text)
    }

    private func steps(_ group: Group) -> some View {
        let open = opened.contains(group.id) || group.steps.count <= 2
        return VStack(alignment: .leading, spacing: 3) {
            if open {
                ForEach(Array(group.steps.enumerated()), id: \.offset) { stepLine($0.element) }
            } else {
                Button {
                    opened.insert(group.id)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "chevron.right").font(.system(size: 9, weight: .semibold))
                        Text("\(group.steps.count) steps · \(group.steps.last ?? "")").lineLimit(1)
                    }
                    .font(.system(size: 11.5)).foregroundStyle(WexTheme.textSecondary)
                    .contentShape(Rectangle())
                }
                .buttonStyle(OrcaMonitorPressStyle())
                .help("Show each step")
            }
        }
    }

    private func stepLine(_ words: String) -> some View {
        HStack(spacing: 6) {
            Circle().fill(WexTheme.textSecondary.opacity(0.5)).frame(width: 4, height: 4)
            Text(words).font(.system(size: 11.5)).foregroundStyle(WexTheme.textSecondary).lineLimit(1)
        }
    }

    private func heldRow(_ text: String) -> some View {
        HStack {
            Spacer(minLength: 60)
            VStack(alignment: .trailing, spacing: 4) {
                Text(text).font(.system(size: 13)).foregroundStyle(WexTheme.textSecondary).lineLimit(6)
                    .padding(.horizontal, 12).padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 12).stroke(WexTheme.rowRule, style: StrokeStyle(lineWidth: 1, dash: [4, 3])))
                HStack(spacing: 6) {
                    Text("Sends when Claude is done").font(.system(size: 10.5)).foregroundStyle(WexTheme.textSecondary)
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
                let sendColor = isCaptain ? OrcaCaptainPalette.amber : WexTheme.accent
                let sendInk = isCaptain ? OrcaCaptainPalette.amberInk : WexTheme.textPrimary
                let emptyDraft = draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                TextField(isCaptain ? "Ask Captain or give a direction…" : "Message Claude", text: $draft, axis: .vertical)
                    .textFieldStyle(.plain)
                    .font(.system(size: 13))
                    .lineLimit(1...8)
                    .focused($focused)
                    .onSubmit(send)
                    .padding(.horizontal, 10).padding(.vertical, 8)
                    .background(RoundedRectangle(cornerRadius: 10).fill(WexTheme.surfaceRaised))
                    .overlay(RoundedRectangle(cornerRadius: 10).stroke(focused ? sendColor.opacity(0.6) : WexTheme.rowRule))
                Button(action: send) {
                    Image(systemName: "arrow.up").font(.system(size: 12, weight: .bold))
                        .foregroundStyle(emptyDraft ? WexTheme.textSecondary : sendInk)
                        .frame(width: 30, height: 30)
                        .background(Circle().fill(emptyDraft ? WexTheme.surfaceRaised : sendColor))
                }
                .buttonStyle(OrcaMonitorPressStyle())
                .disabled(emptyDraft)
                .help("Send (Return)")
                .accessibilityLabel("Send message")
            }
            if let note = model.note {
                Text(note).font(.system(size: 11)).foregroundStyle(WexTheme.textSecondary)
            }
        }
        .padding(12)
        .disabled(!model.runsClaude)
    }

    @ViewBuilder
    private var status: some View {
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
