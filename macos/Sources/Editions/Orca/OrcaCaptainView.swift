#if os(macOS)
import AppKit
import SwiftUI

enum OrcaCaptainPalette {
    static let amber = WexTheme.warning
    static let amberBright = Color(losttyHex: 0xEBC064)
    static let amberSoft = WexTheme.warning.opacity(0.12)
    static let amberBorder = WexTheme.warning.opacity(0.30)
    static let amberInk = Color(losttyHex: 0x171105)
    static let amberBorderHover = Color(losttyHex: 0xF4CF7E)
    static let amberPressed = Color(losttyHex: 0xC9922B)
    static let textTertiary = Color(losttyHex: 0x766F7F)
}

/// Crisp diagonal compass needle: stays legible at 14pt in the side menu and scales cleanly on the card.
struct OrcaCaptainCompass: View {
    var size: CGFloat = 16
    var color: Color = OrcaCaptainPalette.amberBright

    var body: some View {
        Canvas { context, dims in
            let s = min(dims.width, dims.height) / 24
            let ring = Path(ellipseIn: CGRect(x: 2.5 * s, y: 2.5 * s, width: 19 * s, height: 19 * s))
            context.stroke(ring, with: .color(color), lineWidth: max(1.25, 1.65 * s))

            var needle = Path()
            needle.move(to: CGPoint(x: 16.8 * s, y: 6.2 * s))
            needle.addLine(to: CGPoint(x: 14.0 * s, y: 14.0 * s))
            needle.addLine(to: CGPoint(x: 7.2 * s, y: 17.8 * s))
            needle.addLine(to: CGPoint(x: 10.0 * s, y: 10.0 * s))
            needle.closeSubpath()
            context.stroke(needle, with: .color(color), style: StrokeStyle(lineWidth: max(1.1, 1.35 * s), lineJoin: .round))

            var north = Path()
            north.move(to: CGPoint(x: 16.8 * s, y: 6.2 * s))
            north.addLine(to: CGPoint(x: 14.0 * s, y: 14.0 * s))
            north.addLine(to: CGPoint(x: 10.0 * s, y: 10.0 * s))
            north.closeSubpath()
            context.fill(north, with: .color(color))
        }
        .frame(width: size, height: size)
        .accessibilityHidden(true)
    }
}

/// Shared button style for Captain controls: hover tile, press scale, pointer cursor, haptic, focus ring, Reduce Motion.
struct OrcaCaptainButtonStyle: ButtonStyle {
    enum Tone { case primary, secondary, quiet }

    let tone: Tone
    var cornerRadius: CGFloat = 7

    func makeBody(configuration: Configuration) -> some View {
        BodyView(configuration: configuration, tone: tone, cornerRadius: cornerRadius)
    }

    private struct BodyView: View {
        let configuration: Configuration
        let tone: Tone
        let cornerRadius: CGFloat
        @State private var hovered = false
        @Environment(\.isEnabled) private var enabled
        @Environment(\.accessibilityReduceMotion) private var reduceMotion

        var body: some View {
            configuration.label
                .font(.system(size: 12, weight: tone == .primary ? .semibold : .medium))
                .foregroundStyle(foreground)
                .padding(.horizontal, tone == .quiet ? 9 : 12)
                .padding(.vertical, 5.5)
                .background(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous).fill(background))
                .overlay(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous).strokeBorder(border, lineWidth: 1))
                .scaleEffect(configuration.isPressed && !reduceMotion ? 0.97 : 1)
                .opacity(enabled ? 1 : 0.42)
                .contentShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
                .onHover { hovered = $0 }
                .backport.pointerStyle(enabled ? .link : .default)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: hovered)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.09), value: configuration.isPressed)
                .onChange(of: configuration.isPressed) { _, pressed in
                    if pressed && enabled {
                        NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
                    }
                }
        }

        private var foreground: Color {
            switch tone {
            case .primary: OrcaCaptainPalette.amberInk
            case .secondary: WexTheme.textPrimary
            case .quiet: hovered ? WexTheme.textPrimary : WexTheme.textSecondary
            }
        }

        private var background: Color {
            switch tone {
            case .primary:
                if configuration.isPressed {
                    OrcaCaptainPalette.amberPressed
                } else if hovered {
                    OrcaCaptainPalette.amberBright
                } else {
                    OrcaCaptainPalette.amber
                }
            case .secondary:
                if configuration.isPressed {
                    WexTheme.rowSelected
                } else if hovered {
                    WexTheme.rowHover
                } else {
                    WexTheme.surfaceRaised.opacity(0.6)
                }
            case .quiet:
                if configuration.isPressed {
                    WexTheme.rowSelected
                } else if hovered {
                    WexTheme.rowHover
                } else {
                    .clear
                }
            }
        }

        private var border: Color {
            switch tone {
            case .primary:
                if hovered {
                    OrcaCaptainPalette.amberBorderHover
                } else {
                    OrcaCaptainPalette.amberBright.opacity(0.75)
                }
            case .secondary:
                hovered ? WexTheme.textPrimary.opacity(0.16) : WexTheme.hairline
            case .quiet:
                hovered ? WexTheme.rowRule : .clear
            }
        }
    }
}

/// Focusable wrapper adding a keyboard focus ring and Return/Space activation without system blue glow.
private struct OrcaCaptainFocusable<Content: View>: View {
    let radius: CGFloat
    let label: String
    let action: () -> Void
    @ViewBuilder let content: (Bool) -> Content
    @FocusState private var focused: Bool
    @State private var keyboard = false

    var body: some View {
        content(focused && keyboard)
            .overlay {
                if focused && keyboard {
                    RoundedRectangle(cornerRadius: radius + 2, style: .continuous)
                        .strokeBorder(OrcaCaptainPalette.amber, lineWidth: 2)
                        .padding(-2)
                }
            }
            .focusable()
            .wexNoFocusEffect()
            .focused($focused)
            .onChange(of: focused) { _, now in
                keyboard = now && NSApp.currentEvent?.type == .keyDown
            }
            .backport.onKeyPress(.return) { _ in action(); return .handled }
            .backport.onKeyPress(.space) { _ in action(); return .handled }
            .accessibilityLabel(label)
            .accessibilityAddTraits(.isButton)
            .accessibilityAction(.default, action)
    }
}

/// Tappable terminal name pill that pans the canvas to that card.
struct OrcaCaptainTerminalChip: View {
    let name: String
    let action: () -> Void

    var body: some View {
        Button(action: trigger) {
            Text(name)
                .font(.system(size: 12, weight: .medium))
                .lineLimit(1)
        }
        .buttonStyle(ChipStyle())
        .modifier(WexKeyFocus(radius: 6, action: trigger))
        .accessibilityLabel("Jump to \(name)")
        .help("Pan canvas to \(name)")
    }

    private func trigger() {
        NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
        action()
    }

    private struct ChipStyle: ButtonStyle {
        func makeBody(configuration: Configuration) -> some View {
            ChipBody(configuration: configuration)
        }

        private struct ChipBody: View {
            let configuration: Configuration
            @State private var hovered = false
            @Environment(\.accessibilityReduceMotion) private var reduceMotion

            var body: some View {
                HStack(spacing: 4) {
                    configuration.label
                        .foregroundStyle(hovered ? OrcaCaptainPalette.amberBright : WexTheme.textPrimary)
                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(hovered ? OrcaCaptainPalette.amberBright : OrcaCaptainPalette.textTertiary)
                        .offset(x: hovered && !reduceMotion ? 1 : 0, y: hovered && !reduceMotion ? -1 : 0)
                }
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .fill(
                            configuration.isPressed ? WexTheme.rowSelected
                            : hovered ? OrcaCaptainPalette.amberSoft
                            : WexTheme.textPrimary.opacity(0.055)
                        )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .strokeBorder(hovered ? OrcaCaptainPalette.amberBorder : WexTheme.textPrimary.opacity(0.10), lineWidth: 1)
                )
                .scaleEffect(configuration.isPressed && !reduceMotion ? 0.96 : 1)
                .contentShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                .onHover { hovered = $0 }
                .backport.pointerStyle(.link)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.13), value: hovered)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.09), value: configuration.isPressed)
            }
        }
    }
}

/// Custom amber checkbox with hover halo, press feedback, keyboard support, and VoiceOver state.
private struct OrcaCaptainCheckbox: View {
    let checked: Bool
    let label: String
    let toggle: () -> Void
    @State private var hovered = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        OrcaCaptainFocusable(radius: 5, label: "\(label), \(checked ? "checked" : "unchecked")", action: trigger) { _ in
            ZStack {
                RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                    .fill(checked ? OrcaCaptainPalette.amber : WexTheme.terminalBackground)
                    .overlay(
                        RoundedRectangle(cornerRadius: 4.5, style: .continuous)
                            .strokeBorder(
                                checked ? OrcaCaptainPalette.amberBright : hovered ? OrcaCaptainPalette.amber : OrcaCaptainPalette.textTertiary,
                                lineWidth: 1.4
                            )
                    )
                if checked {
                    Image(systemName: "checkmark")
                        .font(.system(size: 9.5, weight: .bold))
                        .foregroundStyle(OrcaCaptainPalette.amberInk)
                        .transition(reduceMotion ? .identity : .scale(scale: 0.5).combined(with: .opacity))
                }
            }
            .frame(width: 16, height: 16)
            .background(
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(hovered ? OrcaCaptainPalette.amber.opacity(0.18) : .clear)
                    .padding(-3)
            )
            .padding(4)
            .contentShape(Rectangle())
            .padding(-4)
            .onHover { hovered = $0 }
            .backport.pointerStyle(.link)
            .onTapGesture(perform: trigger)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.13), value: checked)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: hovered)
        }
    }

    private func trigger() {
        NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
        toggle()
    }
}

/// Wraps terminal chips neatly onto subsequent lines when a reply references several terminals.
private struct OrcaCaptainFlow: Layout {
    var spacing: CGFloat = 6

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var x: CGFloat = 0
        var y: CGFloat = 0
        var lineHeight: CGFloat = 0
        var usedWidth: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > 0, x + size.width > maxWidth {
                x = 0
                y += lineHeight + spacing
                lineHeight = 0
            }
            usedWidth = max(usedWidth, x + size.width)
            x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
        return CGSize(width: min(usedWidth, maxWidth), height: y + lineHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var lineHeight: CGFloat = 0
        for view in subviews {
            let size = view.sizeThatFits(.unspecified)
            if x > bounds.minX, x + size.width > bounds.maxX {
                x = bounds.minX
                y += lineHeight + spacing
                lineHeight = 0
            }
            view.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(size))
            x += size.width + spacing
            lineHeight = max(lineHeight, size.height)
        }
    }
}

/// Captain card top bar: compass badge, title, and "Show terminal" toggle. No status strip.
struct OrcaCaptainHeaderView: View {
    let showTerminal: () -> Void

    var body: some View {
        HStack(spacing: 8) {
            ZStack {
                RoundedRectangle(cornerRadius: 7, style: .continuous)
                    .fill(OrcaCaptainPalette.amberSoft)
                    .overlay(
                        RoundedRectangle(cornerRadius: 7, style: .continuous)
                            .strokeBorder(OrcaCaptainPalette.amberBorder, lineWidth: 1)
                    )
                OrcaCaptainCompass(size: 14)
            }
            .frame(width: 24, height: 24)

            Text("Captain")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(WexTheme.textPrimary)

            Spacer(minLength: 8)

            Button(action: showTerminal) {
                Text("Show terminal")
            }
            .buttonStyle(OrcaCaptainButtonStyle(tone: .quiet))
            .modifier(WexKeyFocus(radius: 7, action: showTerminal))
            .help("Show the raw terminal underneath")
            .accessibilityLabel("Show terminal")
        }
        .padding(.horizontal, 12)
        .frame(height: 38)
    }
}

/// Calm quiet empty state before the first conversation turn.
struct OrcaCaptainEmptyView: View {
    let ready: Bool

    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                RoundedRectangle(cornerRadius: 13, style: .continuous)
                    .fill(OrcaCaptainPalette.amberSoft)
                    .overlay(
                        RoundedRectangle(cornerRadius: 13, style: .continuous)
                            .strokeBorder(OrcaCaptainPalette.amberBorder, lineWidth: 1)
                    )
                OrcaCaptainCompass(size: 22)
            }
            .frame(width: 46, height: 46)

            Text(ready ? "All quiet." : "Captain isn't running yet.")
                .font(.system(size: 15.5, weight: .semibold))
                .foregroundStyle(WexTheme.textPrimary)

            Text(ready ? "I've got an eye on things. Nothing needs you right now." : "Start Claude in this terminal to talk to Captain.")
                .font(.system(size: 12.5))
                .foregroundStyle(WexTheme.textSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: 320)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

/// Quick suggestion pills docked above Captain's composer when no decision is waiting.
struct OrcaCaptainSuggestionsView: View {
    static let prompts: [(label: String, message: String)] = [
        ("Catch me up", "Catch me up on this zone."),
        ("What's left?", "What's left?"),
        ("Close finished terminals", "Which finished terminals are safe to close?"),
        ("Who should take this on?", "Who should take this on?")
    ]

    let send: (String) -> Void

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(Self.prompts, id: \.label) { item in
                    let fire = { send(item.message) }
                    Button(item.label, action: fire)
                        .buttonStyle(OrcaCaptainButtonStyle(tone: .secondary, cornerRadius: 999))
                        .modifier(WexKeyFocus(radius: 999, action: fire))
                        .accessibilityLabel(item.label)
                }
            }
        }
    }
}

/// Speaker header above a Captain reply.
struct OrcaCaptainSpeakerHeader: View {
    var body: some View {
        HStack(spacing: 6) {
            OrcaCaptainCompass(size: 15, color: OrcaCaptainPalette.amber)
            Text("Captain")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(OrcaCaptainPalette.amberBright)
        }
    }
}

/// Renders one `CaptainAttachment` beneath Captain's spoken reply: chips, promise, receipt, decision/rule, and folded sources.
struct OrcaCaptainAttachmentView: View {
    let part: CaptainAttachment
    let pane: UUID
    @ObservedObject var captain: OrcaCaptain
    @State private var selected: Set<Int> = []
    @State private var initializedRows = -1
    @State private var sourcesOpen = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(alignment: .leading, spacing: 9) {
            if let terminals = part.terminals, !terminals.isEmpty {
                OrcaCaptainFlow(spacing: 6) {
                    ForEach(Array(terminals.enumerated()), id: \.offset) { _, name in
                        OrcaCaptainTerminalChip(name: name) {
                            captain.visit(name, from: pane)
                        }
                    }
                }
            }

            if let promise = part.promise, !promise.isEmpty {
                promisePin(promise, done: part.result)
            }

            if let receipt = part.receipt, !receipt.isEmpty {
                receiptCard(receipt)
            }

            if let decision = part.decision {
                decisionSection(decision)
            } else if let rule = part.rule, !rule.isEmpty {
                ruleSection(rule)
            } else if let result = part.result, !result.isEmpty, part.promise == nil {
                resolvedBanner(result)
            }

            if let sources = part.sources, !sources.isEmpty {
                sourcesFold(sources)
            }
        }
        .onAppear { syncSelection() }
        .onChange(of: part.decision?.rows.count ?? -1) { _, _ in syncSelection() }
    }

    private func syncSelection() {
        let count = part.decision?.rows.count ?? 0
        guard count != initializedRows else { return }
        initializedRows = count
        selected = Set(0..<count)
    }

    // MARK: - Promise Pin

    private func promisePin(_ text: String, done: String?) -> some View {
        let ready = done != nil
        return HStack(spacing: 8) {
            HStack(spacing: 5) {
                Circle()
                    .fill(ready ? WexTheme.success : OrcaCaptainPalette.amber)
                    .frame(width: 6.5, height: 6.5)
                Text(ready ? "Ready" : "Watching")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(ready ? WexTheme.success : OrcaCaptainPalette.amberBright)
            }
            Text(done ?? text)
                .font(.system(size: 12))
                .foregroundStyle(ready ? WexTheme.textPrimary : WexTheme.textSecondary)
                .lineLimit(2)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(ready ? WexTheme.success.opacity(0.10) : WexTheme.surface)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(ready ? WexTheme.success.opacity(0.35) : OrcaCaptainPalette.amberBorder, lineWidth: 1)
        )
        .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: ready)
        .accessibilityElement(children: .combine)
        .accessibilityLabel("\(ready ? "Ready" : "Watching"): \(done ?? text)")
    }

    // MARK: - Receipt Card

    private func receiptCard(_ rows: [CaptainAttachment.Receipt]) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                HStack(spacing: 10) {
                    OrcaCaptainTerminalChip(name: row.terminal) {
                        captain.visit(row.terminal, from: pane)
                    }
                    Spacer(minLength: 8)
                    receiptStatePill(row.state)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                if index < rows.count - 1 {
                    Rectangle().fill(WexTheme.rowRule).frame(height: 1)
                }
            }
        }
        .background(RoundedRectangle(cornerRadius: 9, style: .continuous).fill(WexTheme.surface))
        .overlay(RoundedRectangle(cornerRadius: 9, style: .continuous).strokeBorder(WexTheme.hairline, lineWidth: 1))
        .frame(maxWidth: 480, alignment: .leading)
        .animation(reduceMotion ? nil : .easeOut(duration: 0.18), value: rows)
    }

    private func receiptStatePill(_ state: String) -> some View {
        let state = state.lowercased() == "none" ? "done" : state
        let lower = state.lowercased()
        let isWait = lower.contains("queued") || lower.contains("sent") || lower.contains("wait") || lower.contains("check")
        let isDone = !isWait && (lower.contains("replied") || lower.contains("started") || lower.contains("clear") || lower.contains("done") || lower.contains("delivered"))
        let fg: Color = isDone ? WexTheme.success : isWait ? OrcaCaptainPalette.amberBright : WexTheme.textSecondary
        let bg: Color = isDone ? WexTheme.success.opacity(0.13) : isWait ? OrcaCaptainPalette.amberSoft : WexTheme.surfaceRaised
        return Text(state)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(fg)
            .padding(.horizontal, 8)
            .padding(.vertical, 2.5)
            .background(Capsule().fill(bg))
            .lineLimit(1)
    }

    // MARK: - Decision Card (Approve table / Close batch)

    @ViewBuilder
    private func decisionSection(_ decision: CaptainAttachment.Decision) -> some View {
        if let result = part.result, !result.isEmpty {
            resolvedBanner(result)
        } else if captain.pending(pane) == part.id {
            decisionCard(decision)
        } else {
            Text("Waiting for your earlier decision.")
                .font(.system(size: 11.5))
                .foregroundStyle(OrcaCaptainPalette.textTertiary)
        }
    }

    private func decisionCard(_ decision: CaptainAttachment.Decision) -> some View {
        let count = selected.count
        let primaryLabel: String = {
            if count == 0 { return decision.kind == .close ? "Select a session" : "Select an item" }
            return decision.kind == .close
                ? "Close \(count) session\(count == 1 ? "" : "s")"
                : "Approve \(count) selected"
        }()
        let declineLabel = decision.kind == .close ? "Keep all open" : "Leave parked"
        let hint = decision.kind == .close
            ? "Saved folders stay; only the conversations end."
            : "Unchecked requests stay parked while other work keeps moving."

        return VStack(alignment: .leading, spacing: 10) {
            if decision.kind == .approve {
                approveRows(decision.rows)
            } else {
                closeRows(decision.rows)
            }

            Text(hint)
                .font(.system(size: 11))
                .foregroundStyle(OrcaCaptainPalette.textTertiary)

            HStack(spacing: 8) {
                let accept = {
                    guard count > 0 else { return }
                    captain.resolve(part, selected: selected, accept: true, from: pane)
                }
                let decline = {
                    captain.resolve(part, selected: [], accept: false, from: pane)
                }
                Button(primaryLabel, action: accept)
                    .buttonStyle(OrcaCaptainButtonStyle(tone: .primary))
                    .modifier(WexKeyFocus(radius: 7, action: accept))
                    .disabled(count == 0)
                    .accessibilityLabel(primaryLabel)

                Button(declineLabel, action: decline)
                    .buttonStyle(OrcaCaptainButtonStyle(tone: .secondary))
                    .modifier(WexKeyFocus(radius: 7, action: decline))
                    .accessibilityLabel(declineLabel)
            }
        }
        .padding(12)
        .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(WexTheme.surface))
        .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(OrcaCaptainPalette.amberBorder, lineWidth: 1))
        .frame(maxWidth: 520, alignment: .leading)
    }

    private func approveRows(_ rows: [CaptainAttachment.Decision.Row]) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Text("Allow").frame(width: 34, alignment: .leading)
                Text("Terminal").frame(width: 150, alignment: .leading)
                Text("Next step").frame(maxWidth: .infinity, alignment: .leading)
            }
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(OrcaCaptainPalette.textTertiary)
            .padding(.bottom, 6)
            Rectangle().fill(WexTheme.hairline).frame(height: 1)

            ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                HStack(spacing: 10) {
                    OrcaCaptainCheckbox(checked: selected.contains(index), label: row.detail) {
                        toggleRow(index)
                    }
                    .frame(width: 34, alignment: .leading)

                    OrcaCaptainTerminalChip(name: row.terminal) {
                        captain.visit(row.terminal, from: pane)
                    }
                    .frame(width: 150, alignment: .leading)

                    Text(row.detail)
                        .font(.system(size: 12))
                        .foregroundStyle(WexTheme.textPrimary)
                        .lineLimit(2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.vertical, 7)
                if index < rows.count - 1 {
                    Rectangle().fill(WexTheme.rowRule).frame(height: 1)
                }
            }
        }
    }

    private func closeRows(_ rows: [CaptainAttachment.Decision.Row]) -> some View {
        VStack(spacing: 0) {
            ForEach(Array(rows.enumerated()), id: \.offset) { index, row in
                HStack(alignment: .top, spacing: 10) {
                    OrcaCaptainCheckbox(checked: selected.contains(index), label: "Close \(row.terminal)") {
                        toggleRow(index)
                    }
                    .padding(.top, 2)

                    VStack(alignment: .leading, spacing: 3) {
                        OrcaCaptainTerminalChip(name: row.terminal) {
                            captain.visit(row.terminal, from: pane)
                        }
                        if !row.detail.isEmpty {
                            Text(row.detail)
                                .font(.system(size: 11.5))
                                .foregroundStyle(WexTheme.textSecondary)
                                .lineLimit(2)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .padding(.vertical, 7)
                .contentShape(Rectangle())
                .onTapGesture {
                    NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
                    toggleRow(index)
                }
                if index < rows.count - 1 {
                    Rectangle().fill(WexTheme.rowRule).frame(height: 1)
                }
            }
        }
    }

    private func toggleRow(_ index: Int) {
        if selected.contains(index) { selected.remove(index) } else { selected.insert(index) }
    }

    // MARK: - Review and Save Rule

    @ViewBuilder
    private func ruleSection(_ rule: String) -> some View {
        if let result = part.result, !result.isEmpty {
            resolvedBanner(result)
        } else if captain.pending(pane) == part.id {
            VStack(alignment: .leading, spacing: 10) {
                VStack(alignment: .leading, spacing: 4) {
                    Text("Review and save")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(OrcaCaptainPalette.amberBright)
                    Text(rule)
                        .font(.system(size: 12.5))
                        .foregroundStyle(WexTheme.textPrimary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 7, style: .continuous).fill(WexTheme.terminalBackground))
                .overlay(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 2).fill(OrcaCaptainPalette.amber).frame(width: 2.5)
                }

                Text("This project only · checked before future work")
                    .font(.system(size: 11))
                    .foregroundStyle(OrcaCaptainPalette.textTertiary)

                HStack(spacing: 8) {
                    let accept = { captain.resolve(part, selected: [], accept: true, from: pane) }
                    let decline = { captain.resolve(part, selected: [], accept: false, from: pane) }
                    Button("Save rule", action: accept)
                        .buttonStyle(OrcaCaptainButtonStyle(tone: .primary))
                        .modifier(WexKeyFocus(radius: 7, action: accept))
                        .accessibilityLabel("Save rule")

                    Button("Just this time", action: decline)
                        .buttonStyle(OrcaCaptainButtonStyle(tone: .secondary))
                        .modifier(WexKeyFocus(radius: 7, action: decline))
                        .accessibilityLabel("Just this time")
                }
            }
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(WexTheme.surface))
            .overlay(RoundedRectangle(cornerRadius: 10, style: .continuous).strokeBorder(OrcaCaptainPalette.amberBorder, lineWidth: 1))
            .frame(maxWidth: 520, alignment: .leading)
        } else {
            Text("Waiting for your earlier decision.")
                .font(.system(size: 11.5))
                .foregroundStyle(OrcaCaptainPalette.textTertiary)
        }
    }

    // MARK: - Resolved Receipt & Folded Sources

    private func resolvedBanner(_ text: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 11.5))
                .foregroundStyle(WexTheme.success)
            Text(text)
                .font(.system(size: 12))
                .foregroundStyle(WexTheme.textSecondary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(WexTheme.success.opacity(0.09)))
        .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(WexTheme.success.opacity(0.25), lineWidth: 1))
        .accessibilityElement(children: .combine)
        .accessibilityLabel("Done: \(text)")
    }

    private func sourcesFold(_ sources: [String]) -> some View {
        let toggleSources = {
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.16)) {
                sourcesOpen.toggle()
            }
        }
        return VStack(alignment: .leading, spacing: 5) {
            Button(action: toggleSources) {
                HStack(spacing: 5) {
                    Text(sourcesOpen ? "Hide sources" : "Show sources")
                    Image(systemName: "chevron.down")
                        .font(.system(size: 9, weight: .semibold))
                        .rotationEffect(.degrees(sourcesOpen ? 180 : 0))
                }
            }
            .buttonStyle(OrcaCaptainButtonStyle(tone: .quiet, cornerRadius: 6))
            .modifier(WexKeyFocus(radius: 6, action: toggleSources))
            .accessibilityLabel(sourcesOpen ? "Hide sources, expanded" : "Show sources, collapsed")

            if sourcesOpen {
                VStack(alignment: .leading, spacing: 4) {
                    ForEach(Array(sources.enumerated()), id: \.offset) { _, line in
                        Text(line)
                            .font(.system(size: 11.5))
                            .foregroundStyle(WexTheme.textSecondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 8)
                .background(RoundedRectangle(cornerRadius: 8, style: .continuous).fill(WexTheme.surface))
                .overlay(RoundedRectangle(cornerRadius: 8, style: .continuous).strokeBorder(WexTheme.rowRule, lineWidth: 1))
                .transition(reduceMotion ? .identity : .opacity.combined(with: .move(edge: .top)))
            }
        }
    }
}
#endif
