#if os(macOS)
import AppKit
import SwiftUI
import Testing
@testable import Lostty

/// Writes PNGs of the axolotl when LOSTTY_RENDER_DIR is set (for review and
/// for the iPhone launch image); does nothing otherwise.
@MainActor
struct LosttyRenderTests {
    @Test func renderAxolotl() throws {
        guard let dir = ProcessInfo.processInfo.environment["LOSTTY_RENDER_DIR"] else { return }
        let poses = HStack(spacing: 40) {
            Axolotl(pose: .resting).frame(width: 200, height: 200)
            Axolotl(pose: .waiting).frame(width: 200, height: 200)
            Axolotl(pose: .happy).frame(width: 200, height: 200)
        }
        .padding(40)
        .background(LosttyTheme.background)
        try write(poses, scale: 2, to: "\(dir)/axolotl-poses.png")
        for scale in [1, 2, 3] {
            try write(Axolotl(pose: .resting).frame(width: 120, height: 120), scale: CGFloat(scale),
                      to: "\(dir)/LaunchAxolotl@\(scale)x.png")
        }
    }

    #if DEBUG
    /// The Phone Access gallery's states as the window draws them (and the
    /// pairing sheet), for review.
    @Test func renderPhoneAccess() async throws {
        guard let dir = ProcessInfo.processInfo.environment["LOSTTY_RENDER_DIR"] else { return }
        for (title, store) in PhoneAccessGallery.variants() {
            let name = title.lowercased().map { $0.isLetter || $0.isNumber ? $0 : "-" }
            let window = NSWindow(contentViewController: NSHostingController(rootView: PhoneAccessView().environmentObject(store)))
            window.styleMask = [.titled, .closable, .resizable]
            window.appearance = NSAppearance(named: .darkAqua)
            window.backgroundColor = NSColor(LosttyTheme.background)
            window.titlebarAppearsTransparent = true
            window.setContentSize(NSSize(width: 560, height: 900))
            window.makeKeyAndOrderFront(nil)
            try await Task.sleep(for: .seconds(1.5))
            try snapshot(window.contentView!, to: "\(dir)/mac-\(String(name)).png")
            if let sheet = window.attachedSheet {
                try snapshot(sheet.contentView!, to: "\(dir)/mac-\(String(name))-sheet.png")
            }
            window.close()
        }
    }

    /// The task rows at a card's foot under the pinned request at its top,
    /// on the terminal's ground, for review.
    @Test func renderTaskRows() throws {
        guard let dir = ProcessInfo.processInfo.environment["LOSTTY_RENDER_DIR"] else { return }
        let now = Date()
        func agent(_ id: String, _ ago: TimeInterval, _ status: PaneTask.Status = .running, took: TimeInterval? = nil) -> PaneTask {
            var task = PaneTask(id: id, kind: .subagent, title: "Agent", path: nil)
            task.status = status
            task.started = now - ago
            task.ended = took.map { now - ago + $0 }
            return task
        }
        var shell = PaneTask(id: "s", kind: .shell, title: "Build the Debug app", path: nil)
        shell.started = now - 90
        let tasks = [agent("a", 192), agent("b", 48), shell, agent("c", 70, .done, took: 65), agent("d", 30, .failed, took: 22)]
        let entries = [
            "a": TaskFeedEntry(caption: "Explore: where the rows get their tokens", tokens: 6_640),
            "b": TaskFeedEntry(caption: "Review the rows change", tokens: 830),
            "c": TaskFeedEntry(caption: "Check the pin's colors", tokens: 2_100),
            "d": TaskFeedEntry(caption: "Search for old names", tokens: 412),
        ]
        let width: CGFloat = 720
        let terminal = Text("● Reading the rows' drawing code\n  Writing the change\n\n❯ ")
            .font(Font(TurnPin.font())).foregroundStyle(Color(white: 0.75))
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding(.horizontal, LosttyWindowStyle.mockupPaddingX).padding(.top, 40)
        let card = VStack(spacing: 0) {
            ZStack(alignment: .top) {
                terminal
                TurnPinRows(
                    ask: "update the sub-agent rows so they look like the request body sticky at the top, but stuck to the bottom",
                    light: false, grid: TurnPinGrid(top: 6, left: LosttyWindowStyle.mockupPaddingX, width: width - 2 * LosttyWindowStyle.mockupPaddingX, row: 18),
                    state: TurnPinState(now: TurnNow(mood: .working, text: "Working", since: nil), started: now - 17, ended: nil, light: false))
            }
            PaneTaskRows(tasks: tasks, entries: entries, changed: [:], openID: nil, look: PaneTaskLook(light: false))
                .frame(height: PaneTaskRows.height(rows: tasks.count))
                .padding(.bottom, 6)
        }
        .frame(width: width, height: 330)
        .background(WexTheme.terminalBackground)
        try write(card, scale: 2, to: "\(dir)/task-rows.png")
    }

    /// The card header's fold button in each state, on the header's surface:
    /// helpers stacked (up), folded into one row (down), each under the pointer.
    @Test func renderFoldButton() throws {
        guard let dir = ProcessInfo.processInfo.environment["LOSTTY_RENDER_DIR"] else { return }
        let states: [(String, Bool, Bool)] = [("Stacked", false, false), ("Stacked, hover", false, true),
                                              ("Folded", true, false), ("Folded, hover", true, true)]
        let row = HStack(spacing: 28) {
            ForEach(states, id: \.0) { name, folded, lit in
                VStack(spacing: 8) {
                    WexFoldButton(folded: folded, lit: lit)
                    Text(name).font(.system(size: 10)).foregroundStyle(WexTheme.textSecondary)
                }
            }
        }
        .padding(18)
        .background(WexTheme.surface)
        try write(row, scale: 4, to: "\(dir)/fold-button.png")
    }

    private func snapshot(_ view: NSView, to path: String) throws {
        let rep = try #require(view.bitmapImageRepForCachingDisplay(in: view.bounds))
        view.cacheDisplay(in: view.bounds, to: rep)
        try #require(rep.representation(using: .png, properties: [:])).write(to: URL(fileURLWithPath: path))
    }
    #endif

    private func write(_ view: some View, scale: CGFloat, to path: String) throws {
        let renderer = ImageRenderer(content: view)
        renderer.scale = scale
        let image = try #require(renderer.nsImage)
        let rep = try #require(image.tiffRepresentation.flatMap(NSBitmapImageRep.init(data:)))
        try #require(rep.representation(using: .png, properties: [:])).write(to: URL(fileURLWithPath: path))
    }
}
#endif
