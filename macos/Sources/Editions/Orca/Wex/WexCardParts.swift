#if os(macOS)
import AppKit
import LosttyRemote
import SwiftUI

/// What drives a terminal, as wex's card draws it (the artifact's `cardIcon`):
/// Claude's orange spark, Gemini's blue spark, OpenAI's mark for Codex, a
/// prompt for a plain shell.
struct WexAgentIcon: View {
    let agent: TerminalAgent?
    let size: CGFloat

    static let claude = Color(losttyHex: 0xE8946A)
    static let gemini = Color(losttyHex: 0x4C8DF6)

    var body: some View {
        Group {
            switch agent {
            case .claude:
                Canvas { context, box in
                    context.scaleBy(x: box.width / 20, y: box.height / 20)
                    for step in 0..<6 {
                        let blade = Path(roundedRect: CGRect(x: 9.1, y: 1.5, width: 1.8, height: 17), cornerRadius: 0.9)
                            .applying(Self.rotation(degrees: Double(step) * 30, about: CGPoint(x: 10, y: 10)))
                        context.fill(blade, with: .color(Self.claude))
                    }
                }
            case .agy:
                WexSpark().fill(Self.gemini)
            case .codex:
                AgentLogo(agent: .codex, size: size, ink: WexTheme.textPrimary)
            case nil:
                WexPrompt()
                    .stroke(WexTheme.textSecondary, style: StrokeStyle(lineWidth: 1.5 * size * 0.9 / 13, lineCap: .round, lineJoin: .round))
                    .frame(width: size * 0.9, height: size * 0.9)
            }
        }
        .frame(width: size, height: size)
        .accessibilityLabel(agent?.name ?? "Shell")
    }

    private static func rotation(degrees: Double, about center: CGPoint) -> CGAffineTransform {
        CGAffineTransform(translationX: center.x, y: center.y)
            .rotated(by: degrees * .pi / 180)
            .translatedBy(x: -center.x, y: -center.y)
    }
}

/// Gemini's four-point spark, in a 13 point box.
struct WexSpark: Shape {
    func path(in rect: CGRect) -> Path {
        let points: [(CGFloat, CGFloat)] = [(6.5, 1), (7.9, 5.1), (12, 6.5), (7.9, 7.9), (6.5, 12), (5.1, 7.9), (1, 6.5), (5.1, 5.1)]
        var path = Path()
        path.addLines(points.map { CGPoint(x: rect.minX + $0.0 * rect.width / 13, y: rect.minY + $0.1 * rect.height / 13) })
        path.closeSubpath()
        return path
    }
}

/// A shell's prompt, `>_`, in a 13 point box.
struct WexPrompt: Shape {
    func path(in rect: CGRect) -> Path {
        let unit = rect.width / 13
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + x * unit, y: rect.minY + y * unit) }
        var path = Path()
        path.move(to: point(2, 3))
        path.addLine(to: point(5.5, 6.5))
        path.addLine(to: point(2, 10))
        path.move(to: point(7, 10.5))
        path.addLine(to: point(11.5, 10.5))
        return path
    }
}

/// A card header's first line (the artifact's `metaLine`): the job, the
/// tier's crown or cap, the terminal's name a little faded, and the key of
/// a ticket working in it.
struct WexMetaLine: View {
    let job: String?
    let royal: Bool
    let name: String?
    var ticket: String?

    static let ink = Color(losttyHex: 0xA39BA9)

    var body: some View {
        HStack(spacing: 7) {
            if let job { Text(job) }
            OrcaTierGlyph(royal: royal).frame(width: 12, height: 11)
            if let name { Text(name).opacity(0.76) }
            if let ticket {
                Text(ticket)
                    .font(PaneFont.mono(10, .semibold))
                    .padding(.horizontal, 5)
                    .background(WexTheme.textPrimary.opacity(0.08), in: RoundedRectangle(cornerRadius: 4))
            }
        }
        .font(.system(size: 11.5, weight: .semibold))
        .foregroundStyle(Self.ink)
        .lineLimit(1)
        .frame(height: 15)
    }
}

/// A card header's second line: the terminal's name.
struct WexTitleLine: View {
    let title: String

    var body: some View {
        Text(title)
            .font(.system(size: 13.5, weight: .semibold))
            .tracking(-0.1)
            .foregroundStyle(WexTheme.textPrimary)
            .lineLimit(1)
            .truncationMode(.tail)
            .frame(height: 18)
    }
}

/// The header's status chip: "Waiting 12m" in amber, or "Asleep".
struct WexStatusChip: View {
    let status: WexTheme.Status
    let waitedMinutes: Int

    static let asleep = Color(losttyHex: 0x8C8496)

    var body: some View {
        switch status {
        case .waiting: chip("Waiting \(waitedMinutes)m", ink: WexTheme.warning, fill: WexTheme.warning.opacity(0.14))
        case .asleep: chip("Asleep", ink: Self.asleep, fill: WexTheme.textPrimary.opacity(0.07))
        case .working, .idle: EmptyView()
        }
    }

    private func chip(_ words: String, ink: Color, fill: Color) -> some View {
        Text(words)
            .font(.system(size: 11, weight: .semibold))
            .foregroundStyle(ink)
            .lineLimit(1)
            .fixedSize()
            // CSS's normal line for 11pt: 13 points, so the pill is 19 tall.
            .frame(height: 13)
            .padding(.vertical, 3)
            .padding(.horizontal, 9)
            .background(Capsule().fill(fill))
    }
}

/// The round button that hides a card's helper rows (`.ch .fold`): a
/// chevron up, whether they're shown or hidden, as wex draws it.
struct WexFoldButton: View {
    let folded: Bool
    let lit: Bool
    /// Pointing down: Tab Mode's way back to the rows.
    var down = false

    var body: some View {
        Path { path in
            path.move(to: CGPoint(x: 2, y: 6.5))
            path.addLine(to: CGPoint(x: 5, y: 3.5))
            path.addLine(to: CGPoint(x: 8, y: 6.5))
        }
        .stroke(lit ? WexTheme.textPrimary : WexTheme.textSecondary,
                style: StrokeStyle(lineWidth: 1.4, lineCap: .round, lineJoin: .round))
        .frame(width: 10, height: 10)
        .rotationEffect(.degrees(down ? 180 : 0))
        .frame(width: 26, height: 26)
        .background(Circle().fill(WexTheme.textPrimary.opacity(lit ? 0.12 : 0.07)))
        .animation(OrcaLook.quick, value: lit)
        .accessibilityElement()
        .accessibilityLabel(folded ? "Show helpers" : "Hide helpers")
        .accessibilityAddTraits(.isButton)
    }
}
#endif
