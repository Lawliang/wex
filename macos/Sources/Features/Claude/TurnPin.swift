#if os(macOS)
import AppKit
import SwiftUI

/// While an agent is in the terminal: at its top, "Task:" and what you
/// asked in a few words, on one line or two, and at the right the status
/// mark, a word for the state and how long the turn has run; a rule of `─`
/// under them. Drawn as the terminal's own rows: its font, its background.
/// The window grows by the pin, so the terminal keeps its size.
/// Design: the wex artifact (docs/superpowers/specs/2026-12-12-wex-artifact),
/// its `.pin` and `.pin.pnow`.
struct TurnPin: View {
    /// A row of the pin: 20 points in the artifact.
    @MainActor static var line: CGFloat { LosttyWindowStyle.isMockup ? 20 : (font().pointSize * 1.45).rounded() }
    @MainActor static var top: CGFloat { LosttyWindowStyle.isMockup ? 12 : 10 }
    /// Where the words start: a browser sets a 12.5-point line's text a
    /// point lower in its 20-point row. In the Lostty window style, measured
    /// against wex, the words and the rule sit a point and a half higher.
    @MainActor static var wordsTop: CGFloat { top + 1 - mockupRaise }
    @MainActor static var mockupRaise: CGFloat { LosttyWindowStyle.isMockup ? 1.5 : 0 }
    static let ruleHeight: CGFloat = 8
    /// Between the words and the rule under them, or the rule and the words under it.
    static let ruleGap: CGFloat = 6
    static let bottom: CGFloat = 4

    /// The Lostty window style leaves the terminal a 16-point top margin:
    /// the pin's rule goes there, over the terminal, so the shell's first
    /// row sits as close under it as in the artifact. Ghostty's own 2
    /// points have no room.
    static var ruleInMargin: Bool { LosttyWindowStyle.isMockup }
    static let margin: CGFloat = 16
    /// What the artifact leaves between the pin and the terminal's first row.
    static let paneTop: CGFloat = 2

    /// The pin's own height above the terminal, its task on `lines` lines.
    @MainActor static func topHeight(lines: Int = 1) -> CGFloat {
        top + line * CGFloat(lines) + ruleGap + ruleHeight + bottom - (ruleInMargin ? margin - paneTop : 0)
    }

    /// Where the rule sits in the terminal's margin, from its top.
    @MainActor static var ruleOffset: CGFloat { top + line + ruleGap - topHeight() }

    /// How far the pin reaches down into the terminal's margin: what
    /// covers the terminal (a task's output) starts under it.
    @MainActor static var overlap: CGFloat { ruleInMargin ? ruleOffset + ruleHeight + bottom : 0 }

    /// What the pin takes from the window (or card), which grows by as much.
    @MainActor static func height(lines: Int) -> CGFloat { topHeight(lines: lines) }

    /// The rule: wider than any card, cut at its edge.
    static let rule = String(repeating: "─", count: 240)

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

    var body: some View {
        if model.turnPinHeight > 0, let pane = model.focusedSurfaceID {
            TurnPinLive(pane: pane, light: model.paneGround.isLight) { model.setPinLines($0) }
                .id(pane)
                .frame(height: Self.topHeight(lines: model.pinLines), alignment: .top)
                .background(Color(nsColor: model.paneGround))
        }
    }
}

extension ExtensionSidebarModel {
    /// What the pin and now line are drawn on: the focused pane's
    /// background; in the Lostty window style (wex), the artifact's
    /// terminal color.
    var paneGround: NSColor {
        LosttyWindowStyle.isMockup ? NSColor(WexTheme.terminalBackground) : paneColor ?? cardColor ?? chromeColor ?? .windowBackgroundColor
    }
}

/// The pin with its pane's request.
private struct TurnPinLive: View {
    let light: Bool
    let onLines: (Int) -> Void
    @StateObject private var pin: PanePin
    @ObservedObject private var summaries = WexTaskSummaries.shared

    init(pane: UUID, light: Bool, onLines: @escaping (Int) -> Void) {
        self.light = light
        self.onLines = onLines
        _pin = StateObject(wrappedValue: PanePin(pane))
    }

    var body: some View {
        if let turn = pin.turn {
            let ask = turn.ask.text
            TurnPinRows(task: summaries.line(for: ask), ask: ask, light: light,
                        state: TurnPinState(now: pin.now, started: turn.ask.date, ended: turn.reply?.date ?? pin.now.since, light: light),
                        onLines: onLines)
                .task(id: ask) { summaries.request(ask) }
        }
    }
}

/// The pin's colors: in the dark, those of the artifact.
struct TurnPinInk {
    let bright, text, grey, faint, working, waiting, failed: Color

    init(light: Bool) {
        let look = PaneTaskLook(light: light)
        func hex(_ value: UInt32) -> Color {
            Color(red: Double(value >> 16 & 0xFF) / 255, green: Double(value >> 8 & 0xFF) / 255, blue: Double(value & 0xFF) / 255)
        }
        if light {
            (bright, text, grey, faint) = (look.text, look.text, look.meta, look.dim)
            (working, waiting, failed) = (look.done, look.quiet, look.failed)
        } else {
            (bright, text, grey, faint) = (.white, hex(0xD9D6DC), hex(0x908A97), hex(0x625C69))
            (working, waiting, failed) = (hex(0x7FD39B), hex(0xE8C070), hex(0xFF8F98))
        }
    }
}

/// The pin, from plain values: "Task:" and the task's line in bold, on two
/// lines when it is long, the state at the right, and (where the margin has
/// no room) the rule. Its tooltip has the request as you sent it.
struct TurnPinRows: View {
    let task: String
    let ask: String
    let light: Bool
    var state: TurnPinState?
    var onLines: (Int) -> Void = { _ in }
    @State private var lines = 1

    var body: some View {
        let ink = TurnPinInk(light: light)
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 0) {
                HStack(alignment: .firstTextBaseline, spacing: 0) {
                    Text("Task: ").font(Font(TurnPin.font())).foregroundStyle(ink.grey).padding(.trailing, 4)
                    Text(task).font(Font(TurnPin.font(bold: true))).foregroundStyle(ink.bright)
                        .lineLimit(2).truncationMode(.tail)
                        .lineSpacing(Self.spacing)
                        .fixedSize(horizontal: false, vertical: true)
                        .onGeometryChange(for: Int.self) { Self.lines(height: $0.size.height) } action: {
                            lines = $0
                            onLines($0)
                        }
                }
                .frame(height: TurnPin.line * CGFloat(lines))
                Spacer(minLength: 16)
                if let state { state.frame(height: TurnPin.line) }
            }
            if !TurnPin.ruleInMargin {
                TurnPinRule(light: light).padding(.top, TurnPin.ruleGap)
            }
        }
        .padding(.horizontal, 14)
        .padding(.top, TurnPin.wordsTop)
        .frame(maxWidth: .infinity, alignment: .topLeading)
        .contentShape(Rectangle())
        .help("You asked: \(ask.trimmingCharacters(in: .whitespacesAndNewlines).prefix(1200))")
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Task: \(task)" + (state.map { ". \($0.word)" } ?? ""))
        .accessibilityHint("You asked: \(TurnRule.shown(ask))")
    }

    /// A line of the task's bold words as a browser sets them.
    @MainActor private static var natural: CGFloat { NSLayoutManager().defaultLineHeight(for: TurnPin.font(bold: true)) }
    /// Two lines sit a pin row apart, as one sits in its row.
    @MainActor private static var spacing: CGFloat { max(0, TurnPin.line - natural) }
    @MainActor private static func lines(height: CGFloat) -> Int { height > natural * 1.5 ? 2 : 1 }
}

/// At the pin's right: the status mark, the state in a word, and after a
/// gap, in a fainter grey, how long the turn has run (or ran).
struct TurnPinState: View {
    let now: TurnNow
    let started: Date?
    let ended: Date?
    let light: Bool
    /// Pictures stop the clock.
    var date: Date?

    var word: String {
        switch now.mood {
        case .working: now.text == "Thinking" ? "Thinking" : "Working"
        case .waiting: "Waiting"
        case .failed: "Failed"
        case .done: "Done"
        }
    }

    var body: some View {
        let ink = TurnPinInk(light: light)
        HStack(spacing: 7) {
            TurnMark().fill(mark(ink)).frame(width: 13, height: 13)
            Text(word).foregroundStyle(ink.text)
            TimelineView(.periodic(from: .now, by: 1)) { clock in
                if let total = total(at: date ?? clock.date) {
                    Text(total).monospacedDigit().foregroundStyle(ink.faint).padding(.leading, 3)
                }
            }
        }
        .font(Font(TurnPin.font()))
        .fixedSize()
    }

    /// "31s", "4m 05s", "1h 02m": from your request to now while it works,
    /// to its end after.
    private func total(at date: Date) -> String? {
        guard let started else { return nil }
        let end = now.mood == .working ? date : ended ?? date
        let seconds = max(0, Int(end.timeIntervalSince(started)))
        return seconds < 60 ? "\(seconds)s" : seconds < 3600
            ? String(format: "%dm %02ds", seconds / 60, seconds % 60) : String(format: "%dh %02dm", seconds / 3600, seconds / 60 % 60)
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

/// A rule of `─` in the terminal's font, 8 points tall, across the width it's given.
struct TurnPinRule: View {
    let light: Bool

    var body: some View {
        // An overlay, so the rule's own width never widens the layout.
        Color.clear
            .frame(maxWidth: .infinity)
            .frame(height: TurnPin.ruleHeight)
            .overlay(alignment: .leading) {
                Text(TurnPin.rule)
                    .font(Font(TurnPin.font())).foregroundStyle(TurnPinInk(light: light).grey)
                    .lineLimit(1).fixedSize()
                    // Where a browser draws `─` in an 8-point line.
                    .offset(y: 1)
            }
            .clipped()
            .allowsHitTesting(false)
            .accessibilityHidden(true)
    }
}

/// Over the terminal's top while the pin shows: the pin's rule in its
/// margin, on the pin's own ground so the two read as one, and under it a
/// 10-point fade, so the terminal's top row comes in from nothing.
struct TurnPinMarginRule: View {
    static let fade: CGFloat = 10

    @ObservedObject var model: ExtensionSidebarModel

    var body: some View {
        if model.turnPinHeight > 0 {
            let ground = Color(nsColor: model.paneGround)
            VStack(spacing: 0) {
                if TurnPin.ruleInMargin {
                    ground.frame(height: TurnPin.margin).overlay(alignment: .top) {
                        TurnPinRule(light: model.paneGround.isLight)
                            .padding(.horizontal, 14)
                            .padding(.top, TurnPin.ruleOffset + 1 - TurnPin.mockupRaise)
                    }
                }
                LinearGradient(colors: [ground, ground.opacity(0)], startPoint: .top, endPoint: .bottom)
                    .frame(height: Self.fade)
            }
            .allowsHitTesting(false)
            .accessibilityHidden(true)
        }
    }
}

/// The status mark: a ring (r 5.4, 1.3 wide) round a dot (r 2.6), in 13 points.
struct TurnMark: Shape {
    func path(in rect: CGRect) -> Path {
        let scale = min(rect.width, rect.height) / 13
        let center = CGPoint(x: rect.midX, y: rect.midY)
        func circle(_ radius: CGFloat) -> CGRect {
            CGRect(x: center.x - radius * scale, y: center.y - radius * scale, width: 2 * radius * scale, height: 2 * radius * scale)
        }
        var path = Path(ellipseIn: circle(2.6))
        path.addPath(Path(ellipseIn: circle(5.4)).strokedPath(StrokeStyle(lineWidth: 1.3 * scale)))
        return path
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
