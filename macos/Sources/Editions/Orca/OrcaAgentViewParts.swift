#if os(macOS)
import AppKit
import SwiftUI

/// Claude's permission mode, as its footer says it ("⏸ plan mode on").
enum OrcaAgentMode: String, CaseIterable, Equatable {
    case normal, acceptEdits, plan, auto, bypass

    var name: String {
        switch self {
        case .normal: "Ask first"
        case .acceptEdits: "Accept edits"
        case .plan: "Plan"
        case .auto: "Auto"
        case .bypass: "Bypass"
        }
    }

    var tone: Color {
        switch self {
        case .normal: WexTheme.textSecondary
        case .acceptEdits: OrcaAgentLook.green
        case .plan: OrcaAgentLook.blue
        case .auto: OrcaAgentLook.pink
        case .bypass: OrcaAgentLook.amber
        }
    }
}

/// The design's colors beside WexTheme's.
enum OrcaAgentLook {
    static let header = Color(losttyHex: 0x121212)
    static let raised = Color(losttyHex: 0x242227)
    static let hover = Color(losttyHex: 0x262230)
    static let rule = Color(losttyHex: 0x38333E)
    static let ruleStrong = Color(losttyHex: 0x51495A)
    static let card = Color(losttyHex: 0x19181A)
    static let well = Color(losttyHex: 0x161616)
    static let faint = Color(losttyHex: 0x99919F)
    static let amber = Color(losttyHex: 0xE0A93B)
    static let green = Color(losttyHex: 0x3DD68C)
    static let red = Color(losttyHex: 0xF25C69)
    static let blue = Color(losttyHex: 0x6EA8FE)
    static let pink = Color(losttyHex: 0xF472C4)
    static let orange = Color(losttyHex: 0xD97757)
    static let muted = Color(losttyHex: 0xA59EAE)
    @MainActor static var mono: Font { Font(TurnPin.font()) }
}

/// What Claude's screen shows that its files don't: its mode and the menu it waits on.
enum OrcaAgentScreen {
    struct Option: Equatable, Identifiable {
        let number: Int
        let label: String
        var id: Int { number }
    }

    /// The mode in the footer of `screen`; `.normal` when it names none.
    static func mode(_ screen: String) -> OrcaAgentMode {
        let footer = screen.split(separator: "\n").suffix(6).joined(separator: "\n").lowercased()
        if footer.contains("plan mode on") { return .plan }
        if footer.contains("accept edits on") { return .acceptEdits }
        if footer.contains("bypass permissions on") { return .bypass }
        if footer.contains("auto mode on") { return .auto }
        return .normal
    }

    /// The numbered menu at the bottom of `screen`: "1. Yes", "2. Yes, and don't ask again…", "3. No".
    static func options(_ screen: String) -> [Option] {
        let lines = screen.split(separator: "\n", omittingEmptySubsequences: false).suffix(40).map(option)
        guard let first = lines.lastIndex(where: { $0.number == 1 }) else { return [] }
        var options: [Option] = []
        for line in lines[first...] where line.number == options.count + 1 {
            options.append(Option(number: options.count + 1, label: line.label))
        }
        return options.count >= 2 ? options : []
    }

    /// The question above the menu: "Do you want to proceed?", or the line that asks.
    static func question(_ screen: String) -> String? {
        let lines = screen.split(separator: "\n", omittingEmptySubsequences: false).suffix(40).map(option)
        guard let first = lines.lastIndex(where: { $0.number == 1 }) else { return nil }
        return lines[..<first].last { $0.number == nil && $0.text.hasSuffix("?") }?.text
    }

    /// The option for "don't ask again", when the menu has one.
    static func always(_ options: [Option]) -> Option? {
        options.first { $0.number > 1 && $0.label.hasPrefix("Yes") }
    }

    private static func option(_ line: Substring) -> (text: String, number: Int?, label: String) {
        let text = line.trimmingCharacters(in: CharacterSet(charactersIn: "│❯›>☐☒✔ ").union(.whitespaces))
        guard let dot = text.firstIndex(of: "."), dot != text.startIndex, text.distance(from: text.startIndex, to: dot) <= 2,
              let number = Int(text[..<dot]) else { return (text, nil, "") }
        let label = text[text.index(after: dot)...].trimmingCharacters(in: .whitespaces)
        return label.isEmpty ? (text, nil, "") : (text, number, label)
    }
}

/// A reply in parts: words, and code between ``` fences.
enum OrcaAgentBlocks {
    enum Block: Equatable {
        case words(String)
        case code(language: String, body: String)
    }

    static func split(_ text: String) -> [Block] {
        var blocks: [Block] = []
        var words: [Substring] = [], code: [Substring] = []
        var language: String?
        func flushWords() {
            let joined = words.joined(separator: "\n").trimmingCharacters(in: .newlines)
            if !joined.trimmingCharacters(in: .whitespaces).isEmpty { blocks.append(.words(joined)) }
            words = []
        }
        for line in text.split(separator: "\n", omittingEmptySubsequences: false) {
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if let open = language {
                if trimmed.hasPrefix("```") {
                    blocks.append(.code(language: open, body: code.joined(separator: "\n")))
                    code = []
                    language = nil
                } else {
                    code.append(line)
                }
            } else if trimmed.hasPrefix("```") {
                flushWords()
                language = String(trimmed.dropFirst(3)).trimmingCharacters(in: .whitespaces)
            } else {
                words.append(line)
            }
        }
        if let open = language { blocks.append(.code(language: open, body: code.joined(separator: "\n"))) }
        flushWords()
        return blocks
    }
}

/// What an edit took out and put in.
struct OrcaAgentDiff: Equatable {
    static let shown = 40

    var removed: [String]
    var added: [String]

    /// The change in an Edit, MultiEdit or Write call; nil for other tools.
    static func of(_ name: String, _ input: [String: Any]) -> OrcaAgentDiff? {
        func lines(_ key: String, in object: [String: Any]) -> [String] {
            guard let text = object[key] as? String, !text.isEmpty else { return [] }
            return text.split(separator: "\n", omittingEmptySubsequences: false).map(String.init)
        }
        switch name {
        case "Edit":
            return OrcaAgentDiff(removed: lines("old_string", in: input), added: lines("new_string", in: input))
        case "MultiEdit":
            let edits = input["edits"] as? [[String: Any]] ?? []
            return OrcaAgentDiff(removed: edits.flatMap { lines("old_string", in: $0) }, added: edits.flatMap { lines("new_string", in: $0) })
        case "Write":
            return OrcaAgentDiff(removed: [], added: lines("content", in: input))
        default:
            return nil
        }
    }
}

// MARK: - Views

/// The same task summary as the terminal pin.
struct OrcaAgentHeader: View {
    @ObservedObject private var summaries = WexTaskSummaries.shared
    @ObservedObject var model: OrcaAgentFeed
    let compact: Bool

    private var request: String? {
        for item in model.items.reversed() {
            if case .you(let text) = item.kind { return TurnMask.masked(text) }
        }
        return nil
    }

    var body: some View {
        let ask = request
        VStack(spacing: 0) {
            HStack(spacing: 8) {
                Text(ask == nil ? "Claude" : "Task:").foregroundStyle(OrcaAgentLook.orange)
                if let ask {
                    Text(TurnMask.masked(summaries.line(for: ask)))
                        .foregroundStyle(WexTheme.textPrimary).lineLimit(1).help(ask)
                }
                Spacer(minLength: 0)
                terminal.fixedSize()
            }
            .font(OrcaAgentLook.mono)
            Color.clear.overlay(alignment: .leading) { Text(String(repeating: "─", count: 512)).font(OrcaAgentLook.mono).fixedSize() }.clipped()
                .lineLimit(1).foregroundStyle(OrcaAgentLook.rule)
                .frame(height: 8).accessibilityHidden(true)
        }
        .padding(.horizontal, 14).padding(.top, 5)
    }

    private var terminal: some View {
        Button { model.showTerminal() } label: {
            HStack(spacing: 5) {
                Image(systemName: "terminal").font(.system(size: 11))
                if !compact { Text("Terminal") }
            }
            .font(.system(size: 11.5, weight: .medium))
            .foregroundStyle(WexTheme.textSecondary)
            .padding(.horizontal, compact ? 7 : 9).frame(height: 24)
        }
        .buttonStyle(OrcaAgentHoverStyle())
        .help("Show the real terminal. Every Claude menu and command works there.")
        .accessibilityLabel("Show terminal")
    }
}

struct OrcaAgentFooter: View {
    @ObservedObject var model: OrcaAgentFeed
    @ObservedObject private var usage = ClaudeUsageRuntime.shared
    @ObservedObject private var switches = ClaudeModelQueue.shared
    let compact: Bool

    private var modelName: String? {
        guard let pane = model.paneID else { return nil }
        let name = switches.queued[pane]?.model.name ?? usage.models[pane]
        return name.map(Self.short)
    }

    /// "Claude Opus 5.5" reads "Opus 5.5" in the footer.
    static func short(_ name: String) -> String {
        name.hasPrefix("Claude ") ? String(name.dropFirst(7)) : name
    }

    var body: some View {
        HStack(spacing: 6) {
            if model.runsClaude {
                if compact {
                    selector([modelName, model.mode?.name].compactMap { $0 }.joined(separator: " · "), tone: model.mode?.tone, help: "Model and mode") {
                        openBoth()
                    }
                } else {
                    if let modelName { selector(modelName, tone: nil, help: "Switch model") { openModels() } }
                    if let mode = model.mode { selector(mode.name, tone: mode.tone, help: "Switch mode (Shift-Tab in the terminal)") { openModes() } }
                }
            }
            Spacer(minLength: 4)
            if !compact, let pane = model.paneID, let context = usage.contexts[pane] {
                OrcaAgentContextRing(percent: context.compactPercent)
            }
        }
        .padding(.horizontal, 10)
        .frame(height: 26)
        .padding(.bottom, 5)
    }

    private func selector(_ title: String, tone: Color?, help: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 4) {
                Text(title).lineLimit(1)
                Image(systemName: "chevron.down").font(.system(size: 7.5, weight: .bold)).opacity(0.55)
            }
            .font(.system(size: 11.5, weight: .medium))
            .foregroundStyle(tone ?? WexTheme.textSecondary)
            .padding(.horizontal, compact ? 6 : 8).frame(height: 24)
        }
        .buttonStyle(OrcaAgentHoverStyle())
        .help(help)
    }

    private var modelItems: [OrcaMenu.Item?] {
        guard let pane = model.paneID else { return [] }
        let current = usage.models[pane] ?? ""
        let next = switches.queued[pane]?.model.name
        var items: [OrcaMenu.Item?] = ClaudeModelSwitch.menuModels(for: .claude).map { choice in
            OrcaMenu.Item(title: choice.name, checked: choice.name == (next ?? current)) {
                switches.pick(choice, in: pane, agent: .claude, current: current)
            }
        }
        if let next {
            items.append(nil)
            items.append(OrcaMenu.Item(title: "Don’t Switch to \(next)", checked: false) { switches.cancel(pane) })
        }
        return items
    }

    private var modeItems: [OrcaMenu.Item?] {
        let modes: [OrcaAgentMode] = [.normal, .acceptEdits, .plan] + (model.mode.map { [.auto, .bypass].contains($0) ? [$0] : [] } ?? [])
        return modes.map { mode in
            OrcaMenu.Item(title: mode.name, checked: mode == model.mode) { model.switchMode(to: mode) }
        }
    }

    private func openModels() { OrcaMenu.pop(modelItems) }
    private func openModes() { OrcaMenu.pop(modeItems) }
    private func openBoth() { OrcaMenu.pop(modelItems + [nil] + modeItems) }
}

/// How full Claude's context is, toward its compacting point.
struct OrcaAgentContextRing: View {
    let percent: Double

    var body: some View {
        let tone = percent >= 85 ? OrcaAgentLook.red : percent >= 60 ? OrcaAgentLook.amber : WexTheme.textSecondary
        HStack(spacing: 5) {
            ZStack {
                Circle().stroke(OrcaAgentLook.ruleStrong, lineWidth: 2)
                Circle().trim(from: 0, to: max(0.02, min(1, percent / 100))).stroke(tone, style: StrokeStyle(lineWidth: 2, lineCap: .round))
                    .rotationEffect(.degrees(-90))
            }
            .frame(width: 12, height: 12)
            Text("\(Int(percent.rounded()))%").font(.system(size: 11, weight: .medium).monospacedDigit()).foregroundStyle(WexTheme.textSecondary)
        }
        .padding(.horizontal, 4)
        .help("Context used, toward Claude's next compact")
        .accessibilityLabel("Context \(Int(percent.rounded())) percent used")
    }
}

/// A reply: its words with simple markdown, and each code block in a box with Copy.
struct OrcaAgentReply: View {
    let text: String

    /// "- item" reads "• item", and "## Title" bold, as inline markdown shows neither.
    static func bullets(_ words: String) -> String {
        words.split(separator: "\n", omittingEmptySubsequences: false).map { line in
            let indent = line.prefix { $0 == " " }
            let rest = line.dropFirst(indent.count)
            if rest.hasPrefix("- ") || rest.hasPrefix("* ") { return indent + "• " + rest.dropFirst(2) }
            if rest.hasPrefix("#"), let space = rest.firstIndex(of: " "), rest[..<space].allSatisfy({ $0 == "#" }) {
                return "**" + rest[rest.index(after: space)...].trimmingCharacters(in: .whitespaces) + "**"
            }
            return String(line)
        }.joined(separator: "\n")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(OrcaAgentBlocks.split(text).enumerated()), id: \.offset) { _, block in
                switch block {
                case .words(let words):
                    Text(OrcaAgentConversation.markdown(Self.bullets(words))).font(OrcaAgentLook.mono).foregroundStyle(WexTheme.textPrimary)
                        .lineSpacing(2.5)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                case .code(let language, let body):
                    OrcaAgentCode(language: language, code: body)
                }
            }
        }
    }
}

struct OrcaAgentCode: View {
    let language: String
    let code: String
    @State private var copied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(language.isEmpty ? "Code" : language).font(.system(size: 10.5, weight: .medium)).foregroundStyle(OrcaAgentLook.faint)
                Spacer()
                Button {
                    NSPasteboard.general.clearContents()
                    NSPasteboard.general.setString(code, forType: .string)
                    NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
                    copied = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.4) { copied = false }
                } label: {
                    Label(copied ? "Copied" : "Copy", systemImage: copied ? "checkmark" : "doc.on.doc")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(copied ? OrcaAgentLook.green : WexTheme.textSecondary)
                        .padding(.horizontal, 6).padding(.vertical, 2)
                        .contentShape(Rectangle())
                }
                .buttonStyle(OrcaAgentHoverStyle())
                .help("Copy the code")
            }
            .padding(.horizontal, 10).frame(height: 26)
            Rectangle().fill(OrcaAgentLook.rule).frame(height: 1)
            ScrollView(.horizontal, showsIndicators: false) {
                Text(code).font(OrcaAgentLook.mono).foregroundStyle(Color(losttyHex: 0xEFEAF4))
                    .textSelection(.enabled)
                    .fixedSize()
                    .padding(10)
            }
        }
        .background(RoundedRectangle(cornerRadius: 8).fill(OrcaAgentLook.well))
        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(OrcaAgentLook.rule))
    }
}

/// An edit's lines out and in, red and green.
struct OrcaAgentDiffView: View {
    let diff: OrcaAgentDiff

    var body: some View {
        let removed = diff.removed.prefix(OrcaAgentDiff.shown), added = diff.added.prefix(OrcaAgentDiff.shown)
        VStack(alignment: .leading, spacing: 0) {
            ForEach(Array(removed.enumerated()), id: \.offset) { line("-", $0.element, OrcaAgentLook.red) }
            ForEach(Array(added.enumerated()), id: \.offset) { line("+", $0.element, OrcaAgentLook.green) }
            if diff.removed.count > removed.count || diff.added.count > added.count {
                Text("…more in the terminal").font(.system(size: 11)).foregroundStyle(OrcaAgentLook.faint).padding(.horizontal, 8).padding(.vertical, 4)
            }
        }
        .padding(.vertical, 6)
        .clipShape(RoundedRectangle(cornerRadius: 8))
        .background(RoundedRectangle(cornerRadius: 8).fill(OrcaAgentLook.well))
        .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(OrcaAgentLook.rule))
    }

    private func line(_ sign: String, _ text: String, _ tone: Color) -> some View {
        HStack(spacing: 8) {
            Text(sign).foregroundStyle(tone)
            Text(text.isEmpty ? " " : text).foregroundStyle(Color(losttyHex: 0xEFEAF4)).lineLimit(1).truncationMode(.tail)
        }
        .font(OrcaAgentLook.mono)
        .padding(.horizontal, 8).padding(.vertical, 1)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tone.opacity(0.08))
    }
}

/// Claude asks before a tool: what it wants to run, and Deny, Always allow and Allow once.
struct OrcaAgentPermissionCard: View {
    @ObservedObject var model: OrcaAgentFeed
    let compact: Bool

    var body: some View {
        let always = OrcaAgentScreen.always(model.options)
        VStack(alignment: .leading, spacing: 9) {
            HStack(spacing: 7) {
                Image(systemName: "hand.raised.fill").font(.system(size: 11)).foregroundStyle(OrcaAgentLook.amber)
                Text(model.asking ?? model.question ?? "Claude asks to go on").font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(WexTheme.textPrimary).lineLimit(2)
                Spacer(minLength: 0)
                if let tool = model.pending?.tool {
                    Text(tool).font(.system(size: 10.5, weight: .medium, design: .monospaced)).foregroundStyle(WexTheme.textSecondary)
                        .padding(.horizontal, 6).padding(.vertical, 1)
                        .background(RoundedRectangle(cornerRadius: 5).fill(OrcaAgentLook.raised))
                }
            }
            if let command = model.pending?.command {
                ScrollView(.horizontal, showsIndicators: false) {
                    Text(command).font(OrcaAgentLook.mono).foregroundStyle(Color(losttyHex: 0xEFEAF4)).textSelection(.enabled)
                        .fixedSize().padding(.horizontal, 10).padding(.vertical, 7)
                }
                .background(RoundedRectangle(cornerRadius: 7).fill(OrcaAgentLook.well))
                .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(OrcaAgentLook.rule))
            }
            if let why = model.pending?.why {
                Text(why).font(OrcaAgentLook.mono).foregroundStyle(WexTheme.textSecondary).lineLimit(2)
            }
            if compact {
                VStack(spacing: 6) {
                    HStack(spacing: 6) {
                        deny(fill: true)
                        allow(fill: true)
                    }
                    if let always { alwaysButton(always, fill: true) }
                }
            } else {
                HStack(spacing: 6) {
                    Spacer(minLength: 0)
                    deny(fill: false)
                    if let always { alwaysButton(always, fill: false) }
                    allow(fill: false)
                }
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 11)
        .background(RoundedRectangle(cornerRadius: 10).fill(OrcaAgentLook.card))
        .overlay(alignment: .leading) { UnevenRoundedRectangle(topLeadingRadius: 10, bottomLeadingRadius: 10).fill(OrcaAgentLook.amber).frame(width: 3) }
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(OrcaAgentLook.amber.opacity(0.34)))
    }

    private func deny(fill: Bool) -> some View {
        Button { model.answer(false) } label: { Text("Deny").keyHint("Esc") }
            .buttonStyle(OrcaAgentActionStyle(kind: .deny, fill: fill))
    }

    private func allow(fill: Bool) -> some View {
        Button { model.answer(true) } label: { Text("Allow once").keyHint("1") }
            .buttonStyle(OrcaAgentActionStyle(kind: .primary, fill: fill))
    }

    /// Quieter than Allow once, so it isn't hit by mistake.
    private func alwaysButton(_ option: OrcaAgentScreen.Option, fill: Bool) -> some View {
        Button { model.pick(option.number) } label: { Text(Self.alwaysTitle(option.label)).lineLimit(1).keyHint("\(option.number)") }
            .buttonStyle(OrcaAgentActionStyle(kind: .quiet, fill: fill))
            .help(option.label)
    }

    /// "Yes, and don't ask again for git commands in /x" reads "Always allow git commands".
    static func alwaysTitle(_ label: String) -> String {
        let lower = label.lowercased()
        if lower.contains("all edits") || lower.contains("allow all") { return "Allow all edits" }
        return "Always allow in project"
    }
}

/// Claude asks you a question: its choices as buttons, and the terminal for a typed answer.
struct OrcaAgentQuestionCard: View {
    @ObservedObject var model: OrcaAgentFeed

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 7) {
                Image(systemName: "questionmark.bubble.fill").font(.system(size: 11)).foregroundStyle(WexTheme.accent)
                Text(model.question ?? "Claude has a question for you").font(.system(size: 12.5, weight: .semibold))
                    .foregroundStyle(WexTheme.textPrimary).lineLimit(3)
            }
            if model.options.isEmpty {
                Text("Its choices aren't on screen. Answer in the terminal.").font(OrcaAgentLook.mono).foregroundStyle(WexTheme.textSecondary)
            }
            ForEach(model.options.filter { !Self.typesItsOwn($0.label) }) { option in
                Button { model.pick(option.number) } label: {
                    HStack(spacing: 9) {
                        Text("\(option.number)").font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                            .foregroundStyle(WexTheme.textSecondary)
                            .frame(width: 18, height: 18)
                            .background(RoundedRectangle(cornerRadius: 5).fill(OrcaAgentLook.raised))
                        Text(option.label).font(OrcaAgentLook.mono).foregroundStyle(WexTheme.textPrimary)
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 9).padding(.vertical, 7)
                    .background(RoundedRectangle(cornerRadius: 8).fill(OrcaAgentLook.well))
                    .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(OrcaAgentLook.rule))
                    .contentShape(Rectangle())
                }
                .buttonStyle(OrcaAgentHoverStyle())
            }
            HStack {
                Spacer()
                Button { model.showTerminal() } label: { Text("Type an answer in the terminal") }
                    .buttonStyle(OrcaAgentActionStyle(kind: .quiet))
            }
        }
        .padding(.horizontal, 12).padding(.vertical, 11)
        .background(RoundedRectangle(cornerRadius: 10).fill(OrcaAgentLook.card))
        .overlay(alignment: .leading) { UnevenRoundedRectangle(topLeadingRadius: 10, bottomLeadingRadius: 10).fill(WexTheme.accent).frame(width: 3) }
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(WexTheme.accent.opacity(0.34)))
    }

    /// "Type something." and "Chat about this" need the terminal's own box.
    static func typesItsOwn(_ label: String) -> Bool {
        let lower = label.lowercased()
        return lower.hasPrefix("type something") || lower.hasPrefix("chat about this") || lower == "other"
    }
}

/// While Claude works: its step now, and Stop.
struct OrcaAgentWorkingBar: View {
    @ObservedObject var model: OrcaAgentFeed

    var body: some View {
        HStack(spacing: 8) {
            Text("⏺").foregroundStyle(OrcaAgentLook.green)
            Text(TurnMask.masked(model.step ?? "Thinking…")).font(OrcaAgentLook.mono).foregroundStyle(WexTheme.textSecondary).lineLimit(1)
            Spacer(minLength: 4)
            if let pane = model.paneID, let step = ClaudeRuntime.shared.steps[pane] {
                Text(step.since, style: .timer).font(OrcaAgentLook.mono).fixedSize().foregroundStyle(OrcaAgentLook.muted)
            }
            Button { model.stop() } label: { Text("Stop").keyHint("Esc") }
                .buttonStyle(OrcaAgentActionStyle(kind: .quiet))
                .help("Interrupt Claude, as Esc does in the terminal")
        }
    }
}

extension View {
    /// A key's name after a button's title, dimmer: "Allow once  1".
    func keyHint(_ key: String) -> some View {
        HStack(spacing: 6) {
            self
            Text(key).font(.system(size: 10, weight: .medium)).opacity(0.55)
        }
    }
}

/// The card's buttons: the filled one, a quiet one, and Deny in red.
struct OrcaAgentActionStyle: ButtonStyle {
    enum Kind { case primary, quiet, deny }
    let kind: Kind
    /// Stretches to the width it's given, for stacked buttons on narrow cards.
    var fill = false

    func makeBody(configuration: Configuration) -> some View {
        Face(configuration: configuration, kind: kind, fill: fill)
    }

    private struct Face: View {
        let configuration: Configuration
        let kind: Kind
        let fill: Bool
        @State private var hovered = false

        var body: some View {
            configuration.label
                .font(.system(size: 12, weight: kind == .primary ? .semibold : .medium))
                .foregroundStyle(kind == .primary ? Color.white : kind == .deny ? OrcaAgentLook.red : WexTheme.textPrimary)
                .padding(.horizontal, 11).frame(minHeight: 27)
                .frame(maxWidth: fill ? .infinity : nil)
                .background(RoundedRectangle(cornerRadius: 7).fill(face))
                .overlay(RoundedRectangle(cornerRadius: 7).strokeBorder(kind == .primary ? Color.clear : OrcaAgentLook.rule))
                .contentShape(Rectangle())
                .brightness(hovered ? 0.06 : 0)
                .scaleEffect(configuration.isPressed ? 0.96 : 1)
                .onHover { hovered = $0 }
                .backport.pointerStyle(.link)
                .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
                .animation(.easeOut(duration: 0.12), value: hovered)
        }

        private var face: Color {
            switch kind {
            case .primary: Color(losttyHex: 0x923F29)
            case .quiet: hovered ? OrcaAgentLook.raised : Color.clear
            case .deny: OrcaAgentLook.red.opacity(hovered ? 0.12 : 0.06)
            }
        }
    }
}

/// Lighter on hover, smaller pressed, with a pointer: header pills, Copy and choices.
struct OrcaAgentHoverStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        Face(configuration: configuration)
    }

    private struct Face: View {
        let configuration: Configuration
        @State private var hovered = false

        var body: some View {
            configuration.label
                .brightness(hovered ? 0.08 : 0)
                .scaleEffect(configuration.isPressed ? 0.97 : 1)
                .onHover { hovered = $0 }
                .backport.pointerStyle(.link)
                .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
                .animation(.easeOut(duration: 0.12), value: hovered)
        }
    }
}
#endif
