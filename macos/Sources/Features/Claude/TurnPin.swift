#if os(macOS)
import AppKit
import SwiftUI

/// Above the terminal while an agent is in it: your newest request, exactly
/// as you sent it, on one row, and under it what the agent does now. A new
/// request takes the place of the one before. Drawn as the terminal's own
/// first rows: its font, its background, and a rule of `─` under them. One
/// height always, so the terminal never moves.
/// Design: docs/superpowers/specs/2026-12-11-lostty-turn-view-design.md
struct TurnPin: View {
    /// Rows as tall as Claude Code's own in the design's pictures.
    @MainActor static var line: CGFloat { (font().pointSize * 1.45).rounded() }
    static let top: CGFloat = 10

    /// Your request and what it does now; the rule's row too where the
    /// terminal's top margin has no room for it.
    @MainActor static var height: CGFloat { top + 2 * line + (ruleInMargin ? 0 : line) }

    /// The rule under the pin: 26 `─`, as in the design's picture.
    static let rule = String(repeating: "─", count: 26)

    /// The Lostty window style leaves the terminal a 16-point top margin:
    /// the rule goes there, a row above the shell's first, as in the
    /// picture. Ghostty's own 2 points have no room.
    static var ruleInMargin: Bool { LosttyWindowStyle.isMockup }
    static let margin: CGFloat = 16

    /// The terminal's font, at no more than 14 points.
    /// Its default is one the app carries, loaded with the Mac's fonts here.
    @MainActor static func font(bold: Bool = false) -> NSFont {
        let prefs = TerminalFontPreferences.shared
        if prefs.settings == TerminalFontSettings() { prefs.refresh() }
        // The Lostty window style's terminals are 12.5 points unless you chose a size.
        let size = min(CGFloat(prefs.settings.size ?? (LosttyWindowStyle.isMockup ? 12.5 : TerminalFontSettings.defaultSize)), 14)
        let family = prefs.settings.family ?? TerminalFontSettings.defaultFamily
        _ = PaneFont.mono(size, bold ? .bold : .regular)
        let face = NSFontManager.shared.font(withFamily: family, traits: bold ? .boldFontMask : [], weight: bold ? 9 : 5, size: size)
        return face ?? .monospacedSystemFont(ofSize: size, weight: bold ? .bold : .regular)
    }

    @ObservedObject var model: ExtensionSidebarModel

    private var ground: NSColor { model.paneColor ?? model.cardColor ?? model.chromeColor ?? .windowBackgroundColor }

    var body: some View {
        if model.turnPinHeight > 0, let pane = model.focusedSurfaceID {
            TurnPinLive(pane: pane, light: ground.isLight)
                .id(pane)
                .frame(height: model.turnPinHeight, alignment: .top)
                .background(Color(nsColor: ground))
        }
    }
}

/// The pin with its pane's live state.
private struct TurnPinLive: View {
    let light: Bool
    @StateObject private var pin: PanePin

    init(pane: UUID, light: Bool) {
        self.light = light
        _pin = StateObject(wrappedValue: PanePin(pane))
    }

    var body: some View {
        if let turn = pin.turn {
            TurnPinRows(ask: TurnRule.shown(turn.newest.text), now: pin.now, light: light)
        }
    }
}

/// The pin's colors: in the dark, those of the design's pictures.
struct TurnPinInk {
    let bright, text, grey, working, waiting, failed: Color

    init(light: Bool) {
        let look = PaneTaskLook(light: light)
        func hex(_ value: UInt32) -> Color {
            Color(red: Double(value >> 16 & 0xFF) / 255, green: Double(value >> 8 & 0xFF) / 255, blue: Double(value & 0xFF) / 255)
        }
        if light {
            (bright, text, grey) = (look.text, look.text, look.meta)
            (working, waiting, failed) = (look.done, look.quiet, look.failed)
        } else {
            (bright, text, grey) = (.white, hex(0xD9D6DC), hex(0x908A97))
            (working, waiting, failed) = (hex(0x7FD39B), hex(0xE8C070), hex(0xFF8F98))
        }
    }
}

/// The rows, from plain values, as terminal rows: your request in bold,
/// what it does now, and (where the margin has no room) the rule.
struct TurnPinRows: View {
    let ask: String
    let now: TurnNow
    /// Pictures stop the clock.
    var date: Date?
    let light: Bool

    var body: some View {
        let font = TurnPin.font(), line = TurnPin.line, ink = TurnPinInk(light: light)
        VStack(alignment: .leading, spacing: 0) {
            Text(ask).font(Font(TurnPin.font(bold: true))).foregroundStyle(ink.bright)
                .lineLimit(1).truncationMode(.tail).frame(height: line)
            live(font, line, ink)
            if !TurnPin.ruleInMargin {
                TurnPinRule(light: light).frame(height: line)
            }
        }
        .padding(.horizontal, 12)
        .padding(.top, TurnPin.top)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("You asked: \(ask). \(now.text)")
    }

    private func live(_ font: NSFont, _ line: CGFloat, _ ink: TurnPinInk) -> some View {
        HStack(spacing: 0) {
            Text("● ").foregroundStyle(mark(ink))
            Text(now.text).foregroundStyle(ink.text).lineLimit(1)
            // The time a tab's width after the words, as in the design.
            TimelineView(.periodic(from: .now, by: now.mood == .working ? 1 : 30)) { clock in
                let date = date ?? clock.date
                if let time = now.time(now: date) {
                    Text("      " + time).foregroundStyle(now.isLong(now: date) ? ink.waiting : ink.text)
                }
            }
            .fixedSize()
            .layoutPriority(1)
            Spacer(minLength: 0)
        }
        .font(Font(font))
        .frame(height: line)
    }

    private func mark(_ ink: TurnPinInk) -> Color {
        switch now.mood {
        case .working: ink.working
        case .waiting: ink.waiting
        case .failed: ink.failed
        case .done: ink.grey
        }
    }
}

/// The rule between the pin and the shell, in the terminal's font.
struct TurnPinRule: View {
    let light: Bool

    var body: some View {
        Text(TurnPin.rule)
            .font(Font(TurnPin.font())).foregroundStyle(TurnPinInk(light: light).grey)
            .lineLimit(1).fixedSize()
            .padding(.horizontal, 12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// The rule in the terminal's top margin, a row above its first: over the
/// terminal, as the other overlays are.
struct TurnPinMarginRule: View {
    @ObservedObject var model: ExtensionSidebarModel

    var body: some View {
        if model.turnPinHeight > 0, TurnPin.ruleInMargin {
            let ground = model.paneColor ?? model.cardColor ?? model.chromeColor ?? .windowBackgroundColor
            // Its middle half a row up from the first row's middle, less
            // the row the rule stands for.
            TurnPinRule(light: ground.isLight)
                .frame(height: TurnPin.line)
                .offset(y: TurnPin.margin - TurnPin.line)
        }
    }
}

/// Not shown yet: its opener comes later. TurnDetail over the top of the terminal while the pin is open.
struct TurnOverlay: View {
    @ObservedObject var model: ExtensionSidebarModel

    var body: some View {
        if model.showsTurn, let pane = model.focusedSurfaceID {
            TurnOpened(pane: pane, chrome: model.cardColor ?? model.chromeColor ?? .windowBackgroundColor).transition(.opacity)
        }
    }
}

/// Follows the panes' words only while it shows.
private struct TurnOpened: View {
    let pane: UUID
    let chrome: NSColor
    @ObservedObject private var turns = PaneTurns.shared
    @ObservedObject private var tasks = PaneTasks.shared

    var body: some View {
        if let turn = turns.turns[pane] {
            GeometryReader { terminal in
                TurnDetail(
                    turn: turn, running: tasks.lists[pane]?.filter { $0.status == .running }.map { TurnMask.masked($0.title) } ?? [],
                    showsEveryCommand: Binding(get: { turns.showsEveryCommand }, set: { turns.setShowsEveryCommand($0) }),
                    look: PaneTaskLook(light: chrome.isLight), room: terminal.size.height)
                    .background(Color(nsColor: chrome))
            }
        }
    }
}

/// The whole request, what you added, how the agent last answered and what
/// still runs: enough to pick a terminal back up.
struct TurnDetail: View {
    private static let maxHeight: CGFloat = 340
    private static let switchHeight: CGFloat = 32

    let turn: TurnAsk
    let running: [String]
    @Binding var showsEveryCommand: Bool
    let look: PaneTaskLook
    /// The terminal's height: on a small card the switch stays in reach.
    var room: CGFloat = .infinity

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ViewThatFits(in: .vertical) {
                parts
                ScrollView { parts }
            }
            .frame(maxHeight: min(Self.maxHeight, max(0, room - Self.switchHeight)), alignment: .top)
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
            .frame(height: Self.switchHeight)
            .overlay(alignment: .top) { look.rowLine.frame(height: 1) }
        }
        .frame(maxWidth: .infinity)
        .background(look.hover)
        .overlay(alignment: .bottom) { look.line.frame(height: 1) }
    }

    private var parts: some View {
        VStack(alignment: .leading, spacing: 12) {
            part("You asked", [TurnRule.shown(turn.ask.text)], turn.ask.date)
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
