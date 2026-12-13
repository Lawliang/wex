#if os(macOS)
import AppKit
import SwiftUI

/// The strip's rows (PaneTaskStrip), from plain values: a row a task. Past
/// `cap` they scroll, with half a row showing that there are more.
struct PaneTaskRows: View {
    static let rowHeight: CGFloat = 26
    static let cap = 8
    static let peek: CGFloat = 14

    /// In the order shown (PaneTasks.ordered).
    let tasks: [PaneTask]
    let entries: [String: TaskFeedEntry]
    /// When each task's output last changed.
    let changed: [String: Date]
    let openID: String?
    let look: PaneTaskLook
    var open: (PaneTask) -> Void = { _ in }
    var dismiss: (PaneTask) -> Void = { _ in }

    /// The height `count` tasks take.
    static func height(rows count: Int) -> CGFloat {
        CGFloat(min(count, cap)) * rowHeight + (count > cap ? peek : 0)
    }

    var body: some View {
        if tasks.count > Self.cap {
            ScrollView(.vertical) { list(tasks) }.frame(height: Self.height(rows: tasks.count))
        } else {
            list(tasks)
        }
    }

    private func list(_ rows: [PaneTask]) -> some View {
        VStack(spacing: 0) {
            ForEach(rows) { task in
                PaneTaskRow(
                    task: task, entry: entries[task.id], changed: changed[task.id], open: openID == task.id,
                    ruled: task.id != rows.last?.id, look: look, dismiss: { dismiss(task) })
                    .onTapGesture { if task.kind != .timer { open(task) } }
                    .accessibilityAction { if task.kind != .timer { open(task) } }
            }
        }
    }
}

/// The rows' colors, on a dark card or a light one.
struct PaneTaskLook {
    let text, meta, dim, line, rowLine, hover, open, track: Color
    let done, failed, quiet: Color

    init(light: Bool) {
        func hex(_ value: UInt32) -> Color {
            Color(red: Double(value >> 16 & 0xFF) / 255, green: Double(value >> 8 & 0xFF) / 255, blue: Double(value & 0xFF) / 255)
        }
        if light {
            (text, meta, dim) = (hex(0x1F1B24), hex(0x625A69), hex(0x7A7282))
            (line, rowLine) = (.black.opacity(0.12), .black.opacity(0.06))
            (hover, open, track) = (.black.opacity(0.04), .black.opacity(0.08), .black.opacity(0.15))
            (done, failed, quiet) = (hex(0x1E7A48), hex(0xB3363F), hex(0x8A6100))
        } else {
            (text, meta, dim) = (hex(0xE8E2EE), hex(0xA39BA9), hex(0x857D8D))
            (line, rowLine) = (hex(0x2B2831), hex(0x1D1B22))
            (hover, open, track) = (hex(0x1C1A21), hex(0x24212A), hex(0x3A3640))
            (done, failed, quiet) = (hex(0x8FD9AD), hex(0xF2A3A8), hex(0xE6C784))
        }
    }
}

/// One task: how it's doing, what kind it is, its name, its latest output,
/// and how long it has run (a timer: how long until it fires).
private struct PaneTaskRow: View {
    static let fade: TimeInterval = 0.4

    let task: PaneTask
    let entry: TaskFeedEntry?
    let changed: Date?
    let open: Bool
    /// A line under it: every row but the last.
    let ruled: Bool
    let look: PaneTaskLook
    let dismiss: () -> Void
    @State private var hovering = false
    @State private var hoveringX = false
    @State private var faded = false

    private var isOver: Bool { task.status == .done || task.status == .stopped }

    var body: some View {
        // Only the clock of one still going ticks.
        if task.status == .running {
            TimelineView(.periodic(from: .now, by: 1)) { row(now: $0.date) }
        } else {
            row(now: Date())
        }
    }

    private func row(now: Date) -> some View {
        let stuck = task.stuckFor(changed: changed, now: now)
        return PaneTaskRowLayout {
            mark(stuck: stuck != nil).frame(width: 16, height: 16)
                .accessibilityLabel(markName(stuck: stuck != nil))
                .modifier(MarkHelp(name: markName(stuck: stuck != nil)))
            PaneTaskIcon(kind: task.kind)
                .stroke(look.meta, style: StrokeStyle(lineWidth: 1.1, lineCap: .round, lineJoin: .round))
                .frame(width: 12, height: 12)
                .frame(width: 16, height: 16)
                .accessibilityLabel(Self.kindName(task.kind))
            Text(title).font(.system(size: 12, weight: .semibold)).foregroundStyle(look.text).lineLimit(1)
            Text(latest).font(.system(size: 11, design: .monospaced)).foregroundStyle(look.dim).lineLimit(1)
            trailing(now: now, stuck: stuck).font(.system(size: 11.5).monospacedDigit()).lineLimit(1)
        }
        .padding(.horizontal, 12)
        .frame(height: PaneTaskRows.rowHeight)
        .opacity(isOver ? (faded ? 0 : 0.6) : 1)
        .background(background(stuck: stuck != nil))
        .overlay(alignment: .leading) { if open { look.text.frame(width: 2) } }
        .overlay(alignment: .bottom) { if ruled { look.rowLine.frame(height: 1) } }
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
        .help(help(now: now))
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(task.kind == .timer ? [] : .isButton)
        // One that's over fades just before PaneTasks drops it.
        .task(id: task.status) {
            guard isOver else { return faded = false }
            try? await Task.sleep(for: PaneTasks.linger - .seconds(Self.fade))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: Self.fade)) { faded = true }
        }
    }

    /// The open row's shade, else the pointer's; a maybe-stuck row's amber
    /// tint shows under the pointer too in the Lostty window style, as in wex.
    private func background(stuck: Bool) -> Color {
        if open { return look.open }
        let tint = look.quiet.opacity(0.07)
        if stuck, LosttyWindowStyle.isMockup { return tint }
        if hovering, task.kind != .timer { return look.hover }
        return stuck ? tint : .clear
    }

    /// What Claude asked for.
    private var title: String { task.kind == .subagent ? entry?.caption ?? task.title : task.title }

    private var latest: String {
        guard task.kind == .timer else { return entry?.lines.last?.text ?? "" }
        guard let every = task.every else { return "wakes by itself" }
        return every.prefix(1).lowercased() + every.dropFirst()
    }

    private func help(now: Date) -> String {
        guard task.kind == .timer else { return "\(title)\nShow its full output in the terminal's place" }
        guard let due = task.nextDue(now: now) else { return title }
        return "\(title)\nAt \(due.formatted(date: Calendar.current.isDateInToday(due) ? .omitted : .abbreviated, time: .shortened))"
    }

    private static func kindName(_ kind: PaneTask.Kind) -> String {
        switch kind {
        case .shell: "Shell"
        case .subagent: "Subagent"
        case .watch: "Watcher"
        case .timer: "Timer"
        case .team: "Agent team"
        }
    }

    /// What the mark says, read aloud and, in the Lostty window style (wex), as its tooltip.
    private func markName(stuck: Bool) -> String {
        switch task.status {
        case .running where stuck: "Maybe stuck"
        case .running where task.kind == .timer: "Waiting"
        case .running: "Working"
        case .done: "Done"
        case .failed: "Failed"
        case .stopped: "Stopped"
        }
    }

    private struct MarkHelp: ViewModifier {
        let name: String

        func body(content: Content) -> some View {
            if LosttyWindowStyle.isMockup { content.help(name) } else { content }
        }
    }

    @ViewBuilder private func mark(stuck: Bool) -> some View {
        switch task.status {
        case .running where stuck:
            Text("!").font(.system(size: 12, weight: .bold)).foregroundStyle(look.quiet)
        case .running where task.kind == .timer:
            Circle().strokeBorder(look.track, lineWidth: 1.5).frame(width: 12, height: 12)
        case .running:
            TaskSpinner(track: look.track, arc: look.meta).frame(width: 12, height: 12)
        case .done:
            Text("✓").font(.system(size: 12, weight: .bold)).foregroundStyle(look.done)
        case .failed:
            Text("✕").font(.system(size: 12, weight: .bold)).foregroundStyle(look.failed)
        case .stopped:
            RoundedRectangle(cornerRadius: 1.5).fill(look.meta).frame(width: 9, height: 9)
        }
    }

    @ViewBuilder private func trailing(now: Date, stuck: TimeInterval?) -> some View {
        switch task.status {
        case .running where task.kind == .timer:
            Text(task.nextDue(now: now).map { PaneTaskTime.until($0.timeIntervalSince(now)) } ?? "").foregroundStyle(look.meta)
        case .running:
            let time = PaneTaskTime.clock(now.timeIntervalSince(task.started ?? now))
            Text(stuck.map { "\(PaneTaskTime.quiet($0)) · \(time)" } ?? time).foregroundStyle(stuck == nil ? look.meta : look.quiet)
        case .done, .stopped:
            Text(took).foregroundStyle(look.meta)
        case .failed:
            HStack(spacing: 8) {
                Text(took).foregroundStyle(look.meta)
                Button(action: dismiss) {
                    Text("×").font(.system(size: 12)).foregroundStyle(hoveringX ? look.text : look.dim)
                        .padding(.leading, 2)
                        .frame(height: PaneTaskRows.rowHeight)
                        .contentShape(Rectangle())
                }
                .onHover { hoveringX = $0 }
                .buttonStyle(.plain)
                .help("Dismiss")
                .accessibilityLabel("Dismiss")
            }
        }
    }

    private var took: String {
        guard task.kind != .timer, let started = task.started, let ended = task.ended else { return "" }
        return PaneTaskTime.clock(ended.timeIntervalSince(started))
    }
}

/// A task's kind, drawn in a 12 pt square: a prompt, a star, an eye, a clock,
/// or three agents joined up.
struct PaneTaskIcon: Shape {
    let kind: PaneTask.Kind

    func path(in rect: CGRect) -> Path {
        var path = Path()
        func point(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: x, y: y) }
        func line(_ points: CGPoint...) { path.addLines(points) }
        func circle(_ x: CGFloat, _ y: CGFloat, _ radius: CGFloat) {
            path.addEllipse(in: CGRect(x: x - radius, y: y - radius, width: 2 * radius, height: 2 * radius))
        }
        switch kind {
        case .shell:
            line(point(2.5, 3.5), point(5.5, 6), point(2.5, 8.5))
            line(point(6.5, 9), point(10, 9))
        case .subagent:
            line(
                point(6, 1.5), point(7.2, 4.8), point(10.5, 6), point(7.2, 7.2),
                point(6, 10.5), point(4.8, 7.2), point(1.5, 6), point(4.8, 4.8))
            path.closeSubpath()
        case .watch:
            path.move(to: point(1, 6))
            path.addCurve(to: point(6, 2.8), control1: point(1, 6), control2: point(2.8, 2.8))
            path.addCurve(to: point(11, 6), control1: point(9.2, 2.8), control2: point(11, 6))
            path.addCurve(to: point(6, 9.2), control1: point(11, 6), control2: point(9.2, 9.2))
            path.addCurve(to: point(1, 6), control1: point(2.8, 9.2), control2: point(1, 6))
            circle(6, 6, 1.3)
        case .timer:
            circle(6, 6, 4.5)
            line(point(6, 3.5), point(6, 6), point(7.7, 7))
        case .team:
            circle(6, 2.7, 1.5)
            circle(2.7, 9, 1.5)
            circle(9.3, 9, 1.5)
            line(point(5.2, 4), point(3.5, 7.6))
            line(point(6.8, 4), point(8.5, 7.6))
        }
        return path.applying(CGAffineTransform(scaleX: rect.width / 12, y: rect.height / 12))
            .offsetBy(dx: rect.minX, dy: rect.minY)
    }
}

/// How the rows word times.
enum PaneTaskTime {
    /// "0:42", "12:05", "1:02:05".
    static func clock(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds))
        let (hours, minutes, rest) = (total / 3600, total % 3600 / 60, total % 60)
        return hours > 0 ? String(format: "%d:%02d:%02d", hours, minutes, rest) : String(format: "%d:%02d", minutes, rest)
    }

    /// "quiet 6m", "quiet 2h".
    static func quiet(_ seconds: TimeInterval) -> String {
        let minutes = Int(seconds) / 60
        return minutes < 60 ? "quiet \(minutes)m" : "quiet \(minutes / 60)h"
    }

    /// "in 40s", "in 12m", "in 2h 5m", "in 3d".
    static func until(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded(.up)))
        if total < 60 { return "in \(total)s" }
        let minutes = (total + 30) / 60
        if minutes < 60 { return "in \(minutes)m" }
        if minutes < 24 * 60 { return minutes % 60 == 0 ? "in \(minutes / 60)h" : "in \(minutes / 60)h \(minutes % 60)m" }
        return "in \(minutes / (24 * 60))d"
    }
}

/// Mark, kind, name, output, time. The name takes what it needs up to 40%
/// of the row, the time what it needs, and the output the rest.
private struct PaneTaskRowLayout: Layout {
    private static let gap: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        CGSize(width: proposal.replacingUnspecifiedDimensions().width, height: PaneTaskRows.rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 5 else { return }
        let mark = subviews[0].sizeThatFits(.unspecified).width
        let kind = subviews[1].sizeThatFits(.unspecified).width
        let name = min(subviews[2].sizeThatFits(.unspecified).width, bounds.width * 0.4)
        let time = subviews[4].sizeThatFits(.unspecified).width
        let widths = [mark, kind, name, max(0, bounds.width - mark - kind - name - time - 4 * Self.gap), time]
        var x = bounds.minX
        for (view, width) in zip(subviews, widths) {
            view.place(at: CGPoint(x: x, y: bounds.midY), anchor: .leading, proposal: ProposedViewSize(width: width, height: nil))
            x += width + Self.gap
        }
    }
}

/// A thin ring turning once a second. Core Animation turns it, so a working
/// row costs the app nothing between updates.
private struct TaskSpinner: NSViewRepresentable {
    let track: Color
    let arc: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeNSView(context: Context) -> Ring { Ring() }
    func updateNSView(_ view: Ring, context: Context) {
        view.set(track: NSColor(track), arc: NSColor(arc), turns: !reduceMotion)
    }

    final class Ring: NSView {
        private let trackLayer = CAShapeLayer()
        private let arcLayer = CAShapeLayer()
        private var turns = true

        override init(frame: NSRect) {
            super.init(frame: frame)
            wantsLayer = true
            for shape in [trackLayer, arcLayer] {
                shape.fillColor = nil
                shape.lineWidth = 1.5
                layer?.addSublayer(shape)
            }
        }

        @available(*, unavailable)
        required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

        func set(track: NSColor, arc: NSColor, turns: Bool) {
            trackLayer.strokeColor = track.cgColor
            arcLayer.strokeColor = arc.cgColor
            self.turns = turns
            turn()
        }

        override func layout() {
            super.layout()
            let center = CGPoint(x: bounds.midX, y: bounds.midY)
            let radius = min(bounds.width, bounds.height) / 2 - 0.75
            CATransaction.begin()
            CATransaction.setDisableActions(true)
            for shape in [trackLayer, arcLayer] {
                shape.bounds = bounds
                shape.position = center
            }
            trackLayer.path = CGPath(ellipseIn: CGRect(
                x: center.x - radius, y: center.y - radius, width: 2 * radius, height: 2 * radius), transform: nil)
            let path = CGMutablePath()
            path.addArc(center: center, radius: radius, startAngle: .pi / 4, endAngle: 3 * .pi / 4, clockwise: false)
            arcLayer.path = path
            CATransaction.commit()
        }

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            turn()
        }

        private func turn() {
            guard turns, window != nil else { return arcLayer.removeAnimation(forKey: "turn") }
            guard arcLayer.animation(forKey: "turn") == nil else { return }
            let spin = CABasicAnimation(keyPath: "transform.rotation.z")
            spin.fromValue = 0
            spin.toValue = -2 * Double.pi
            spin.duration = 1
            spin.repeatCount = .infinity
            spin.isRemovedOnCompletion = false
            arcLayer.add(spin, forKey: "turn")
        }
    }
}
#endif
