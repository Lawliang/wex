#if os(macOS)
import AppKit
import SwiftUI

/// The strip's rows (PaneTaskStrip), from plain values: a row a task, then
/// "+N more" past `cap`.
struct PaneTaskRows: View {
    static let rowHeight: CGFloat = 26
    static let moreHeight: CGFloat = 26
    static let cap = 3
    static let expandedCap = 8

    /// In the order shown (PaneTasks.ordered).
    let tasks: [PaneTask]
    let entries: [String: TaskFeedEntry]
    /// When each task's output last changed.
    let changed: [String: Date]
    let openID: String?
    let expanded: Bool
    let look: PaneTaskLook
    var open: (PaneTask) -> Void = { _ in }
    var dismiss: (PaneTask) -> Void = { _ in }
    var toggleExpanded: () -> Void = {}

    /// The height `count` tasks take.
    static func height(rows count: Int, expanded: Bool) -> CGFloat {
        CGFloat(min(count, expanded ? expandedCap : cap)) * rowHeight + (count > cap ? moreHeight : 0)
    }

    var body: some View {
        let rows = expanded ? tasks : Array(tasks.prefix(Self.cap))
        VStack(spacing: 0) {
            if rows.count > Self.expandedCap {
                ScrollView(.vertical) { list(rows) }
                    .frame(height: CGFloat(Self.expandedCap) * Self.rowHeight)
            } else {
                list(rows)
            }
            if tasks.count > Self.cap {
                Button(action: toggleExpanded) {
                    Text(expanded ? "Show fewer" : "+\(tasks.count - Self.cap) more")
                        .font(.system(size: 11.5))
                        .foregroundStyle(look.meta)
                        .padding(.horizontal, 12)
                        .frame(maxWidth: .infinity, minHeight: Self.moreHeight, alignment: .leading)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func list(_ rows: [PaneTask]) -> some View {
        VStack(spacing: 0) {
            ForEach(rows) { task in
                PaneTaskRow(
                    task: task, entry: entries[task.id], changed: changed[task.id], open: openID == task.id,
                    ruled: task.id != rows.last?.id, look: look, dismiss: { dismiss(task) })
                    .onTapGesture { open(task) }
                    .accessibilityAction { open(task) }
            }
        }
    }
}

/// The rows' colors, on a dark card or a light one.
struct PaneTaskLook {
    let text, meta, dim, line, rowLine, hover, open, track: Color
    let done, failed, quiet, helper: Color

    init(light: Bool) {
        func hex(_ value: UInt32) -> Color {
            Color(red: Double(value >> 16 & 0xFF) / 255, green: Double(value >> 8 & 0xFF) / 255, blue: Double(value & 0xFF) / 255)
        }
        if light {
            (text, meta, dim) = (hex(0x1F1B24), hex(0x625A69), hex(0x7A7282))
            (line, rowLine) = (.black.opacity(0.12), .black.opacity(0.06))
            (hover, open, track) = (.black.opacity(0.04), .black.opacity(0.08), .black.opacity(0.15))
            (done, failed, quiet, helper) = (hex(0x1E7A48), hex(0xB3363F), hex(0x8A6100), hex(0x6A4FC0))
        } else {
            (text, meta, dim) = (hex(0xE8E2EE), hex(0xA39BA9), hex(0x6E6775))
            (line, rowLine) = (hex(0x2B2831), hex(0x1D1B22))
            (hover, open, track) = (hex(0x1C1A21), hex(0x24212A), hex(0x3A3640))
            (done, failed, quiet, helper) = (hex(0x8FD9AD), hex(0xF2A3A8), hex(0xE6C784), hex(0xC9B8F0))
        }
    }
}

/// One subagent or shell: its state, its name, its latest output, and how
/// long it has run.
private struct PaneTaskRow: View {
    /// Working, with no new output for this long: the row says so.
    static let quietAfter: TimeInterval = 60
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
    @State private var faded = false

    var body: some View {
        PaneTaskRowLayout {
            icon.frame(width: 16, height: 16)
            name.font(.system(size: 12, weight: .semibold)).lineLimit(1)
            Text(entry?.lines.last?.text ?? "")
                .font(.system(size: 11, design: .monospaced))
                .foregroundStyle(look.dim)
                .lineLimit(1)
            trailing.font(.system(size: 11.5).monospacedDigit()).foregroundStyle(look.meta).lineLimit(1)
        }
        .padding(.horizontal, 12)
        .frame(height: PaneTaskRows.rowHeight)
        .opacity(task.status == .done ? (faded ? 0 : 0.55) : 1)
        .background(open ? look.open : hovering ? look.hover : .clear)
        .overlay(alignment: .leading) { if open { look.text.frame(width: 2) } }
        .overlay(alignment: .bottom) { if ruled { look.rowLine.frame(height: 1) } }
        .contentShape(Rectangle())
        .onHover { hovering = $0 }
        .help("Show its full output in the terminal's place")
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        // A done one fades just before PaneTasks drops it.
        .task(id: task.status) {
            guard task.status == .done else { return }
            try? await Task.sleep(for: PaneTasks.linger - .seconds(Self.fade))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: Self.fade)) { faded = true }
        }
    }

    /// What Claude asked for; a subagent's after a small ✦.
    private var name: Text {
        guard task.kind == .subagent else { return Text(task.title).foregroundColor(look.text) }
        return Text("✦ ").foregroundColor(look.helper) + Text(entry?.caption ?? task.title).foregroundColor(look.text)
    }

    @ViewBuilder private var icon: some View {
        switch task.status {
        case .running: TaskSpinner(track: look.track, arc: look.meta).frame(width: 12, height: 12).accessibilityLabel("Working")
        case .done: Text("✓").font(.system(size: 12)).foregroundStyle(look.done).accessibilityLabel("Done")
        case .failed: Text("✕").font(.system(size: 12)).foregroundStyle(look.failed).accessibilityLabel("Failed")
        }
    }

    @ViewBuilder private var trailing: some View {
        switch task.status {
        case .running:
            TimelineView(.periodic(from: .now, by: 1)) { context in
                let time = Text(Self.clock(context.date.timeIntervalSince(task.started ?? context.date)))
                if let changed, let quiet = Self.quiet(context.date.timeIntervalSince(changed)) {
                    Text(quiet).foregroundColor(look.quiet) + Text(" · ") + time
                } else {
                    time
                }
            }
        case .done:
            Text(took)
        case .failed:
            HStack(spacing: 4) {
                Text(took)
                Button(action: dismiss) {
                    Text("×").foregroundStyle(hovering ? look.text : look.dim)
                        .frame(width: 12, height: PaneTaskRows.rowHeight)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .help("Dismiss")
                .accessibilityLabel("Dismiss")
            }
        }
    }

    private var took: String {
        guard let started = task.started, let ended = task.ended else { return "" }
        return Self.clock(ended.timeIntervalSince(started))
    }

    /// "0:42", "12:05", "1:02:05".
    static func clock(_ seconds: TimeInterval) -> String { PaneTaskTime.clock(seconds) }

    static func quiet(_ seconds: TimeInterval) -> String? {
        seconds >= quietAfter ? PaneTaskTime.quiet(seconds) : nil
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

    /// "4m quiet", "2h quiet".
    static func quiet(_ seconds: TimeInterval) -> String {
        let minutes = Int(seconds) / 60
        return minutes < 60 ? "\(minutes)m quiet" : "\(minutes / 60)h quiet"
    }
}

/// Icon, name, output, time. The name takes what it needs up to 220 pt and
/// 40% of the row, the time what it needs, and the output the rest.
private struct PaneTaskRowLayout: Layout {
    private static let gap: CGFloat = 9

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        CGSize(width: proposal.replacingUnspecifiedDimensions().width, height: PaneTaskRows.rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard subviews.count == 4 else { return }
        let icon = subviews[0].sizeThatFits(.unspecified).width
        let time = subviews[3].sizeThatFits(.unspecified).width
        let name = min(subviews[1].sizeThatFits(.unspecified).width, 220, bounds.width * 0.4)
        let widths = [icon, name, max(0, bounds.width - icon - name - time - 3 * Self.gap), time]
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
