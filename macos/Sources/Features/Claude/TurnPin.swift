#if os(macOS)
import AppKit
import SwiftUI

/// Above the terminal while an agent is in it: what you asked, in your
/// words, and under it what the agent does now. Always the same height, so
/// the terminal never moves while it works. A click shows all of it.
/// Design: docs/superpowers/specs/2026-12-11-lostty-turn-view-design.md
struct TurnPin: View {
    static let height: CGFloat = 66

    @ObservedObject var model: ExtensionSidebarModel
    @ObservedObject private var turns = PaneTurns.shared

    private var chrome: NSColor { model.cardColor ?? model.chromeColor ?? .windowBackgroundColor }

    var body: some View {
        if model.turnPinHeight > 0, let pane = model.focusedSurfaceID, let turn = turns.turns[pane] {
            TurnPinLive(pane: pane, turn: turn, open: model.showsTurn, look: PaneTaskLook(light: chrome.isLight)) { model.showsTurn.toggle() }
                .id(pane)
                .background(Color(nsColor: chrome))
        }
    }
}

/// The pin with its pane's live state.
private struct TurnPinLive: View {
    let pane: UUID
    let turn: TurnAsk
    let open: Bool
    let look: PaneTaskLook
    let toggle: () -> Void
    @ObservedObject private var runtime = ClaudeRuntime.shared
    @ObservedObject private var tasks = PaneTasks.shared
    @ObservedObject private var sharpens = PaneSharpens.shared

    var body: some View {
        let now = TurnNow.of(
            phase: runtime.phase(pane), step: runtime.steps[pane], wait: runtime.waits[pane], asking: runtime.actions[pane],
            reply: turn.reply, running: tasks.lists[pane]?.filter { $0.status == .running }.map(\.title) ?? [])
        // Only a clock that shows seconds ticks each second.
        TimelineView(.periodic(from: .now, by: now.mood == .working ? 1 : 30)) { clock in
            TurnPinRows(
                ask: turn.ask.typed(sharpens.entries[pane]), note: turn.note, now: now, date: clock.date, open: open, look: look, toggle: toggle)
        }
    }
}

extension TurnAsk.Said {
    /// Your own words, when the sharpener rewrote them on the way.
    func typed(_ entry: Sharpener.Entry?) -> String {
        TurnRule.shown(entry.map { $0.sent.trimmed == text.trimmed ? TurnMask.masked($0.original) : text } ?? text)
    }
}

/// The three rows, from plain values.
struct TurnPinRows: View {
    private static let font = NSFont.systemFont(ofSize: 12.5)
    private static let line: CGFloat = 17

    let ask: String
    let note: String?
    let now: TurnNow
    let date: Date
    let open: Bool
    let look: PaneTaskLook
    var toggle: () -> Void = {}
    @State private var hovering = false
    /// The room the request has; measured, to tell whether it fits.
    @State private var width: CGFloat = 600

    var body: some View {
        Button(action: toggle) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .top, spacing: 8) {
                    request(Self.rows(ask: ask, note: note, width: width))
                        .onGeometryChange(for: CGFloat.self, of: \.size.width) { width = $0 }
                    Image(systemName: open ? "chevron.up" : "chevron.down")
                        .font(.system(size: 8, weight: .semibold))
                        .foregroundStyle(hovering || open ? look.text : look.dim)
                        .frame(width: 12, height: Self.line)
                }
                live
            }
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity)
            .frame(height: TurnPin.height)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .background(open ? look.open : hovering ? look.hover : .clear)
        .overlay(alignment: .bottom) { look.line.frame(height: 1) }
        .onHover { hovering = $0 }
        .help(open ? "Hide the rest of your request" : "See all of your request and how it ended")
        .accessibilityElement(children: .ignore)
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel("You asked: \(ask)\(note.map { ". \($0)" } ?? ""). \(now.text)")
    }

    private func request(_ rows: Rows) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            switch rows {
            case .whole(let text): Text(text).lineLimit(2).fixedSize(horizontal: false, vertical: true).frame(minHeight: Self.line)
            case .two(let first, let second, let isNote):
                Text(first).lineLimit(1).frame(height: Self.line)
                Text(second).lineLimit(1).frame(height: Self.line).foregroundStyle(isNote ? look.meta : look.text)
            }
        }
        .font(Font(Self.font))
        .foregroundStyle(look.text)
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    enum Rows: Equatable {
        case whole(String)
        case two(String, String, isNote: Bool)
    }

    /// Your newest words always get row two. Else the ask takes both: whole,
    /// or its opening and then the sentence that says what you want.
    static func rows(ask: String, note: String?, width: CGFloat) -> Rows {
        let request = TurnRule.request(in: ask)
        if let note { return .two(fits(ask, width, lines: 1) ? ask : request ?? ask, note, isNote: true) }
        if fits(ask, width, lines: 2) { return .whole(ask) }
        guard let request else { return .whole(ask) }
        return .two(ask, "… \(request)", isNote: false)
    }

    private static func fits(_ text: String, _ width: CGFloat, lines: CGFloat) -> Bool {
        let needed = (text as NSString).boundingRect(
            with: NSSize(width: max(1, width), height: .greatestFiniteMagnitude), options: [.usesLineFragmentOrigin], attributes: [.font: font])
        return needed.height <= line * lines + 1
    }

    private var live: some View {
        HStack(spacing: 7) {
            Circle().fill(mark).frame(width: 6, height: 6)
            Text(now.text).font(.system(size: 12.5, weight: .semibold)).foregroundStyle(look.text).lineLimit(1)
            Spacer(minLength: 8)
            if let time = now.time(now: date) {
                Text(time)
                    .font(.system(size: 11.5).monospacedDigit())
                    .foregroundStyle(now.isLong(now: date) ? look.quiet : look.meta)
                    .fixedSize()
            }
        }
        .frame(height: 18)
    }

    private var mark: Color {
        switch now.mood {
        case .working: look.done
        case .waiting: look.quiet
        case .failed: look.failed
        case .done: look.dim
        }
    }
}

/// TurnDetail over the top of the terminal while the pin is open.
struct TurnOverlay: View {
    @ObservedObject var model: ExtensionSidebarModel
    @ObservedObject private var turns = PaneTurns.shared
    @ObservedObject private var tasks = PaneTasks.shared
    @ObservedObject private var sharpens = PaneSharpens.shared

    private var chrome: NSColor { model.cardColor ?? model.chromeColor ?? .windowBackgroundColor }

    var body: some View {
        if model.showsTurn, let pane = model.focusedSurfaceID, let turn = turns.turns[pane] {
            TurnDetail(
                turn: turn, ask: turn.ask.typed(sharpens.entries[pane]),
                running: tasks.lists[pane]?.filter { $0.status == .running }.map(\.title) ?? [],
                showsEveryCommand: Binding(get: { turns.showsEveryCommand }, set: { turns.setShowsEveryCommand($0) }),
                look: PaneTaskLook(light: chrome.isLight))
                .background(Color(nsColor: chrome))
                .transition(.opacity)
        }
    }
}

/// The whole request, what you added, how the agent last answered and what
/// still runs: enough to pick a terminal back up.
struct TurnDetail: View {
    static let maxHeight: CGFloat = 340

    let turn: TurnAsk
    let ask: String
    let running: [String]
    @Binding var showsEveryCommand: Bool
    let look: PaneTaskLook

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ViewThatFits(in: .vertical) {
                parts
                ScrollView { parts }
            }
            .frame(maxHeight: Self.maxHeight, alignment: .top)
            .fixedSize(horizontal: false, vertical: true)
            HStack {
                Toggle("Show every command", isOn: $showsEveryCommand).toggleStyle(.switch).controlSize(.mini)
                Spacer(minLength: 8)
                Text("From your next message").foregroundStyle(look.meta).lineLimit(1)
                    .help("Claude's terminals only: Codex and Gemini always show their own")
            }
            .font(.system(size: 11.5))
            .foregroundStyle(look.text)
            .padding(.horizontal, 12)
            .frame(height: 32)
            .overlay(alignment: .top) { look.rowLine.frame(height: 1) }
        }
        .frame(maxWidth: .infinity)
        .background(look.hover)
        .overlay(alignment: .bottom) { look.line.frame(height: 1) }
    }

    private var parts: some View {
        VStack(alignment: .leading, spacing: 12) {
            part("You asked", [ask], turn.ask.date)
            if !turn.since.isEmpty { part("Then you said", turn.since.map(Self.words)) }
            if let reply = turn.reply { part("It ended with", [Self.ending(reply.text)], reply.date) }
            if !running.isEmpty { part("Still running", running) }
            if let before = turn.before { part("The request before", [TurnRule.shown(before.text)], before.date) }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .textSelection(.enabled)
    }

    private func part(_ title: String, _ lines: [String], _ date: Date? = nil) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            HStack(spacing: 6) {
                Text(title).font(.system(size: 11.5, weight: .semibold))
                if let date { Text(date, format: .dateTime.hour().minute()).font(.system(size: 11.5)) }
            }
            .foregroundStyle(look.meta)
            ForEach(Array(lines.enumerated()), id: \.offset) { _, line in
                Text(line).font(.system(size: 12.5)).lineSpacing(3).foregroundStyle(look.text)
            }
        }
    }

    private static func words(_ since: TurnAsk.Since) -> String {
        switch since {
        case .goAhead(let said, let offer?): "\(TurnRule.shown(said.text))  (to: \(offer.oneLine))"
        case .goAhead(let said, nil), .said(let said), .added(let said): TurnRule.shown(said.text)
        }
    }

    /// Its last few lines, where an answer says what it needs.
    static func ending(_ reply: String) -> String {
        let lines = reply.split(whereSeparator: \.isNewline).map { $0.replacingOccurrences(of: "**", with: "") }
        return lines.suffix(6).joined(separator: "\n")
    }
}
#endif
