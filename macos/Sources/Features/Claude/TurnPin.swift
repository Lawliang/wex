#if os(macOS)
import AppKit
import SwiftUI

/// While an agent is in the terminal: at its top, "Task:" and what you
/// asked in a few words, a rule of `─` under them (TurnPin); at its bottom,
/// a rule and what the agent does now (TurnNowLine). Drawn as the
/// terminal's own rows: its font, its background. One height always, so the
/// terminal never moves.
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

    /// The pin's own height above the terminal.
    @MainActor static var topHeight: CGFloat {
        top + line + ruleGap + ruleHeight + bottom - (ruleInMargin ? margin - paneTop : 0)
    }

    /// Where the rule sits in the terminal's margin, from its top.
    @MainActor static var ruleOffset: CGFloat { top + line + ruleGap - topHeight }

    /// How far the pin reaches down into the terminal's margin: what
    /// covers the terminal (a task's output) starts under it.
    @MainActor static var overlap: CGFloat { ruleInMargin ? ruleOffset + ruleHeight + bottom : 0 }

    /// Everything the pin and the now line take from the window (or card),
    /// which grows by as much.
    @MainActor static var height: CGFloat { topHeight + TurnNowLine.height }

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
            TurnPinLive(pane: pane, light: model.paneGround.isLight)
                .id(pane)
                .frame(height: Self.topHeight, alignment: .top)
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
    @StateObject private var pin: PanePin
    @ObservedObject private var summaries = WexTaskSummaries.shared

    init(pane: UUID, light: Bool) {
        self.light = light
        _pin = StateObject(wrappedValue: PanePin(pane))
    }

    var body: some View {
        if let ask = pin.turn?.ask.text {
            TurnPinRows(task: summaries.line(for: ask), ask: ask, light: light)
                .task(id: ask) { summaries.request(ask) }
        }
    }
}

/// The pin's colors: in the dark, those of the artifact.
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

/// The pin, from plain values: "Task:" and the task's line in bold, and
/// (where the margin has no room) the rule. Its tooltip has the request
/// as you sent it.
struct TurnPinRows: View {
    let task: String
    let ask: String
    let light: Bool

    var body: some View {
        let ink = TurnPinInk(light: light)
        VStack(alignment: .leading, spacing: 0) {
            HStack(spacing: 0) {
                Text("Task: ").font(Font(TurnPin.font())).foregroundStyle(ink.grey).padding(.trailing, 4)
                Text(task).font(Font(TurnPin.font(bold: true))).foregroundStyle(ink.bright)
                    .lineLimit(1).truncationMode(.tail)
                Spacer(minLength: 0)
            }
            .frame(height: TurnPin.line)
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
        .accessibilityLabel("Task: \(task)")
        .accessibilityHint("You asked: \(TurnRule.shown(ask))")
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

/// At the bottom of the terminal while the pin shows: a rule, then the
/// status mark, what the agent does now (what it asks you, how it
/// replied) and, while it works, how long that step has run.
struct TurnNowLine: View {
    @MainActor static var height: CGFloat { TurnPin.ruleHeight + TurnPin.ruleGap + TurnPin.line + 10 + matchPin }
    /// In the wex style the pin leaves 3 points more over its words than the
    /// now line left under its own: the now line matches, a mirror of the pin.
    @MainActor static var matchPin: CGFloat { LosttyWindowStyle.isMockup ? 3 : 0 }

    @ObservedObject var model: ExtensionSidebarModel

    var body: some View {
        if model.turnPinHeight > 0, let pane = model.focusedSurfaceID {
            TurnNowLive(pane: pane, light: model.paneGround.isLight)
                .id(pane)
                .frame(height: Self.height, alignment: .top)
                .background(Color(nsColor: model.paneGround))
        }
    }
}

private struct TurnNowLive: View {
    let light: Bool
    @StateObject private var pin: PanePin

    init(pane: UUID, light: Bool) {
        self.light = light
        _pin = StateObject(wrappedValue: PanePin(pane))
    }

    var body: some View {
        if pin.turn != nil {
            TurnNowRow(now: pin.now, light: light)
        }
    }
}

/// The now line, from plain values.
struct TurnNowRow: View {
    let now: TurnNow
    /// Pictures stop the clock.
    var date: Date?
    let light: Bool

    var body: some View {
        let ink = TurnPinInk(light: light)
        VStack(alignment: .leading, spacing: 0) {
            TurnPinRule(light: light)
            HStack(spacing: 8) {
                TurnMark().fill(mark(ink)).frame(width: 13, height: 13).offset(y: -1)
                words(ink).frame(maxWidth: .infinity, alignment: .leading)
                if now.mood == .working {
                    TimelineView(.periodic(from: .now, by: 1)) { clock in
                        let date = date ?? clock.date
                        if let time = now.time(now: date) {
                            Text(time).monospacedDigit().foregroundStyle(now.isLong(now: date) ? ink.waiting : ink.text)
                        }
                    }
                    .fixedSize()
                    .padding(.leading, 4)
                }
            }
            .font(Font(TurnPin.font()))
            .frame(height: TurnPin.line)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(now.text)
            .padding(.top, TurnPin.ruleGap)
        }
        .padding(.horizontal, 14)
        .frame(maxWidth: .infinity, alignment: .topLeading)
    }

    /// "Replied:" grey and the reply in bold white, as the pin's "Task:".
    @ViewBuilder private func words(_ ink: TurnPinInk) -> some View {
        if let label = ["Replied: ", "Replied. "].first(where: now.text.hasPrefix) {
            HStack(spacing: 0) {
                Text(label).foregroundStyle(ink.grey).padding(.trailing, 4)
                Text(now.text.dropFirst(label.count)).font(Font(TurnPin.font(bold: true))).foregroundStyle(ink.bright)
                    .lineLimit(1).truncationMode(.tail)
            }
        } else {
            Text(now.text).foregroundStyle(ink.text).lineLimit(1).truncationMode(.tail)
        }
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
