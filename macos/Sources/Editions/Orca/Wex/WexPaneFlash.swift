import AppKit

extension CanvasController {
    /// The side menu took you to pane `id`: once the glide has nearly landed (.38s) the pane shows
    /// a 2pt ring inside its edge, white at 60%, that holds, then shrinks into the edge as it fades.
    func wexFlash(pane id: UUID) {
        WexFlash.flash("p" + id.uuidString) { [weak self] in
            guard let self, !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion,
                  let card = cards.first(where: { $0.surfaceTree.contains { $0.id == id } }),
                  let surface = card.surfaceTree.first(where: { $0.id == id }),
                  let cardView = view(card.id), surface.isDescendant(of: cardView), !surface.isHiddenOrHasHiddenAncestor
            else { return nil }
            // Around the scroll view that shows the pane: the surface inside it is laid out off
            // where it draws, so a ring at the surface's frame missed the terminal by a header.
            let shown = surface.enclosingScrollView ?? surface
            return WexFlashRing.show(inside: shown.convert(shown.bounds, to: cardView), in: cardView)
        }
    }

    /// The side menu took you to zone `id`: the artifact's `.flash`, a 4pt ring outside the zone's
    /// edge, white at 50%, after .38s, holding, then shrinking into the edge as it fades.
    func wexFlash(zone id: UUID) {
        WexFlash.flash("z" + id.uuidString) { [weak self] in
            guard let self, let zone = model.zone(id) else { return nil }
            let radius = WexCanvas.ZoneStyle(color: zone.color, sub: zone.parent != nil).radius
            return WexFlashRing.show(around: zone.frame, radius: radius, in: surface.zones)
        }
    }

    /// A new agent's card: the same ring outside its edge (radius 12).
    func wexFlash(card id: UUID) {
        WexFlash.flash("c" + id.uuidString) { [weak self] in
            guard let cardView = self?.view(id), let parent = cardView.superview else { return nil }
            return WexFlashRing.show(around: cardView.frame, radius: 12, in: parent, below: cardView)
        }
    }
}

/// The artifact's flash(el): one ring per pane, zone or card. A flash cuts off that one's ring
/// still playing, and .38s later starts a new one, unless a flash from within those .38s already
/// did (the element's class is on then, so adding it again does nothing).
@MainActor
enum WexFlash {
    private static var lit = Set<String>()
    private static var playing: [String: () -> Void] = [:]

    /// `start` draws the ring and returns how to take it away, or nil when there's nothing to flash.
    static func flash(_ key: String, start: @escaping () -> (() -> Void)?) {
        playing.removeValue(forKey: key)?()
        lit.remove(key)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.38) {
            guard !lit.contains(key), let stop = start() else { return }
            lit.insert(key)
            playing[key] = stop
        }
    }
}

/// The artifact's `@keyframes flash` / `flashin` on a CAShapeLayer: `box-shadow: 0 0 0 <spread>`
/// (inset for a pane) in rgba(232,226,238,alpha), held to 60%, then spread and alpha both to 0,
/// with CSS's `ease` on that stretch; 1s.
enum WexFlashBand {
    /// `flash`: 4pt outside the edge at 50% (zones, cards); `flashin`: 2pt inside it at 60% (panes).
    enum Keyframes {
        case flash, flashin

        var spread: CGFloat { self == .flash ? 4 : 2 }
        var alpha: CGFloat { self == .flash ? 0.5 : 0.6 }
    }

    static func play(_ band: CAShapeLayer, around rect: CGRect, radius: CGFloat, _ frames: Keyframes, done: @escaping () -> Void) {
        let spread = frames.spread, inside = frames == .flashin
        band.fillColor = nil
        band.strokeColor = NSColor(srgbRed: 232 / 255, green: 226 / 255, blue: 238 / 255, alpha: frames.alpha).cgColor
        band.opacity = 0
        let full = path(around: rect, radius: radius, spread: spread, inside: inside)
        let none = path(around: rect, radius: radius, spread: 0, inside: inside)
        let times: [NSNumber] = [0, 0.6, 1]
        let ease = CAMediaTimingFunction(controlPoints: 0.25, 0.1, 0.25, 1)
        func keys(_ path: String, _ values: [Any]) -> CAKeyframeAnimation {
            let anim = CAKeyframeAnimation(keyPath: path)
            anim.values = values
            anim.keyTimes = times
            anim.timingFunctions = [CAMediaTimingFunction(name: .linear), ease]
            return anim
        }
        let group = CAAnimationGroup()
        group.animations = [
            keys("opacity", [1, 1, 0]),
            keys("lineWidth", [spread, spread, 0]),
            keys("path", [full, full, none]),
        ]
        group.duration = 1
        CATransaction.begin()
        CATransaction.setCompletionBlock(done)
        band.add(group, forKey: "wexFlash")
        CATransaction.commit()
    }

    /// The band's middle line: `spread / 2` outside the edge (corners radius + spread / 2), or inside it.
    private static func path(around rect: CGRect, radius: CGFloat, spread: CGFloat, inside: Bool) -> CGPath {
        let out = inside ? -spread / 2 : spread / 2
        let corner = radius + out
        let box = rect.insetBy(dx: -out, dy: -out)
        guard corner > 0 else { return CGPath(rect: box, transform: nil) }
        return CGPath(roundedRect: box, cornerWidth: corner, cornerHeight: corner, transform: nil)
    }
}

/// A zone's or a card's flash: a view 4pt bigger than the frame each side (canvas points, so it
/// scales with the zoom), so AppKit places it.
final class WexFlashRing: NSView {
    private let band = CAShapeLayer()

    /// Returns how to take the ring away.
    static func show(around rect: CGRect, radius: CGFloat, in parent: NSView, below sibling: NSView? = nil) -> (() -> Void)? {
        guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return nil }
        let ring = WexFlashRing(frame: rect.insetBy(dx: -4, dy: -4))
        parent.addSubview(ring, positioned: .below, relativeTo: sibling)
        let edge = CGRect(origin: CGPoint(x: 4, y: 4), size: rect.size)
        WexFlashBand.play(ring.band, around: edge, radius: radius, .flash) { [weak ring] in
            ring?.removeFromSuperview()
        }
        return { [weak ring] in ring?.removeFromSuperview() }
    }

    /// A pane's flash: the 2pt band inside `rect`, a view of `parent` above its others.
    static func show(inside rect: CGRect, in parent: NSView) -> (() -> Void)? {
        let ring = WexFlashRing(frame: rect)
        ring.layer?.zPosition = 1_001
        parent.addSubview(ring)
        // 2pt of the canvas, as the artifact's ring inside its zoomed world: 1.2pt on screen at 60%.
        WexFlashBand.play(ring.band, around: ring.bounds, radius: 0, .flashin) { [weak ring] in
            ring?.removeFromSuperview()
        }
        return { [weak ring] in ring?.removeFromSuperview() }
    }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        band.frame = bounds
        layer?.addSublayer(band)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}
