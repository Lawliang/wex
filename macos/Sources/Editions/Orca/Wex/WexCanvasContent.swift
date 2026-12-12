import AppKit
import SwiftUI

/// The canvas window's content in wex: the side menu on the left, pushing the canvas, and the
/// canvas beside it. Both run up under the transparent title bar, as in the artifact.
/// Plain AppKit, so the canvas keeps its own hit testing (CanvasController's note on contentView).
final class WexCanvasContent: NSView {
    let surface: NSView
    let sideMenu = WexSideMenuState()
    private let menuHost: NSHostingView<WexSideMenu>
    private let chromeHost: NSHostingView<WexChrome>
    private let grip = WexGrip()
    private var keys: Any?

    private static let widthKey = "WexSideMenuWidth"
    private static let hiddenKey = "WexSideMenuHidden"

    private(set) var menuWidth: CGFloat
    private(set) var menuHidden: Bool

    init(surface: NSView, canvas: CanvasController) {
        self.surface = surface
        let saved = UserDefaults.standard.double(forKey: Self.widthKey)
        menuWidth = saved > 0 ? CGFloat(saved) : WexTheme.sideMenuWidth
        menuHidden = UserDefaults.standard.bool(forKey: Self.hiddenKey)
        sideMenu.canvas = canvas
        menuHost = NSHostingView(rootView: WexSideMenu(state: sideMenu))
        chromeHost = NSHostingView(rootView: WexChrome(state: sideMenu))
        super.init(frame: NSRect(x: 0, y: 0, width: 1280, height: 820))
        wantsLayer = true
        layer?.backgroundColor = NSColor(losttyHex: 0x0C0B0E).cgColor
        sideMenu.hidden = menuHidden
        sideMenu.toggle = { [weak self] in self?.toggleMenu() }
        addSubview(surface)
        addSubview(menuHost)
        addSubview(grip)
        addSubview(chromeHost)
        grip.resized = { [weak self] dx, began in self?.resize(by: dx, began: began) }
        keys = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            guard let self, event.window === self.window else { return event }
            let mods = event.modifierFlags.intersection(.deviceIndependentFlagsMask)
            if mods == [.control, .command], event.charactersIgnoringModifiers?.lowercased() == "s" {
                self.toggleMenu()
                return nil
            }
            return event
        }
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    deinit { if let keys { NSEvent.removeMonitor(keys) } }

    override var isFlipped: Bool { true }

    private var shownWidth: CGFloat { menuHidden ? 0 : menuWidth }

    override func layout() {
        super.layout()
        let w = shownWidth
        menuHost.frame = NSRect(x: 0, y: 0, width: max(w, 0), height: bounds.height)
        menuHost.alphaValue = menuHidden ? 0 : 1
        surface.frame = NSRect(x: w, y: 0, width: max(bounds.width - w, 0), height: bounds.height)
        grip.frame = NSRect(x: w - 3, y: 0, width: 6, height: bounds.height)
        grip.isHidden = menuHidden
        chromeHost.frame = NSRect(x: 0, y: 0, width: menuHidden ? 210 : 124, height: 40)
    }

    /// ⌃⌘S and the title bar button: the menu's width goes to 0 over .2s, the canvas takes the room.
    func toggleMenu() {
        menuHidden.toggle()
        sideMenu.hidden = menuHidden
        UserDefaults.standard.set(menuHidden, forKey: Self.hiddenKey)
        NSAnimationContext.runAnimationGroup { ctx in
            ctx.duration = 0.2
            ctx.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
            ctx.allowsImplicitAnimation = true
            let w = shownWidth
            menuHost.animator().frame = NSRect(x: 0, y: 0, width: w, height: bounds.height)
            menuHost.animator().alphaValue = menuHidden ? 0 : 1
            surface.animator().frame = NSRect(x: w, y: 0, width: bounds.width - w, height: bounds.height)
        } completionHandler: { [weak self] in
            self?.needsLayout = true
        }
        needsLayout = true
        grip.isHidden = menuHidden
    }

    private var resizeStart: CGFloat = 0

    /// The grip: 200 to 440 wide, leaving the canvas at least 320; remembered.
    private func resize(by dx: CGFloat, began: Bool) {
        if began { resizeStart = menuWidth }
        let top = min(WexTheme.sideMenuMaxWidth, bounds.width - 320)
        menuWidth = max(WexTheme.sideMenuMinWidth, min(top, resizeStart + dx))
        UserDefaults.standard.set(Double(menuWidth), forKey: Self.widthKey)
        needsLayout = true
    }
}

/// The 6pt strip on the menu's right edge that resizes it.
final class WexGrip: NSView {
    var resized: (CGFloat, Bool) -> Void = { _, _ in }
    private var startX: CGFloat = 0

    override func resetCursorRects() { addCursorRect(bounds, cursor: .resizeLeftRight) }

    override func mouseDown(with event: NSEvent) {
        startX = event.locationInWindow.x
        resized(0, true)
    }

    override func mouseDragged(with event: NSEvent) {
        resized(event.locationInWindow.x - startX, false)
    }
}

/// What the side menu and the title bar chrome share.
@MainActor
final class WexSideMenuState: ObservableObject {
    weak var canvas: CanvasController? {
        didSet { model.canvas = canvas; model.refresh() }
    }
    let model = WexMenuModel(canvas: nil)
    lazy var list = WexListModel(model: model)
    @Published var hidden = false
    var toggle: () -> Void = {}
}

/// The title bar's own part, right of the traffic lights: the side menu button, and the wex logo
/// once the menu is hidden, on a dark plate.
struct WexChrome: View {
    @ObservedObject var state: WexSideMenuState

    var body: some View {
        HStack(spacing: 8) {
            Button(action: state.toggle) {
                Image(systemName: "sidebar.left")
                    .font(.system(size: 13, weight: .regular))
                    .foregroundStyle(state.hidden ? WexTheme.textSecondary : WexTheme.textPrimary)
                    .frame(width: 28, height: 24)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .help(state.hidden ? "Show Side Menu (⌃⌘S)" : "Hide Side Menu (⌃⌘S)")
            if state.hidden {
                WexLogoView(height: 17)
                    .transition(.opacity.combined(with: .offset(x: 8)))
            }
        }
        .padding(.leading, 84)
        .padding(.trailing, 8)
        .frame(height: 40)
        .background(alignment: .leading) {
            if state.hidden {
                UnevenRoundedRectangle(bottomTrailingRadius: 12)
                    .fill(Color(losttyHex: 0x17151B).opacity(0.85))
                    .overlay(UnevenRoundedRectangle(bottomTrailingRadius: 12).stroke(WexTheme.hairline, lineWidth: 1))
            }
        }
        .animation(.easeOut(duration: 0.2), value: state.hidden)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .ignoresSafeArea()
    }
}
