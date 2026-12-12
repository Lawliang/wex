import AppKit

extension CanvasController {
    /// The side menu took you to pane `id`: once the glide has nearly landed (.38s) the pane shows
    /// a 2pt ring inside its edge, white at 60%, that holds then fades out over 1s.
    func wexFlash(pane id: UUID) {
        guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion,
              let card = cards.first(where: { $0.surfaceTree.contains { $0.id == id } }),
              let surface = card.surfaceTree.first(where: { $0.id == id }),
              let cardView = view(card.id), surface.isDescendant(of: cardView), !surface.isHiddenOrHasHiddenAncestor,
              let host = cardView.layer else { return }
        // 2pt of the canvas, as the artifact's ring inside its zoomed world: 1.2pt on screen at 60%.
        let width: CGFloat = 2
        var rect = surface.convert(surface.bounds, to: cardView)
        if cardView.isFlipped != host.isGeometryFlipped { rect.origin.y = cardView.bounds.height - rect.maxY }
        let ring = CAShapeLayer()
        ring.path = CGPath(rect: rect.insetBy(dx: width / 2, dy: width / 2), transform: nil)
        ring.fillColor = nil
        ring.strokeColor = NSColor(srgbRed: 232 / 255, green: 226 / 255, blue: 238 / 255, alpha: 0.6).cgColor
        ring.lineWidth = width
        ring.zPosition = 1_001
        ring.opacity = 0
        host.addSublayer(ring)
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [1, 1, 0]
        fade.keyTimes = [0, 0.6, 1]
        fade.duration = 1
        fade.beginTime = host.convertTime(CACurrentMediaTime(), from: nil) + 0.38
        CATransaction.begin()
        CATransaction.setCompletionBlock { ring.removeFromSuperlayer() }
        ring.add(fade, forKey: "wexFlash")
        CATransaction.commit()
    }

    /// The side menu took you to zone `id`: the artifact's `.flash`, a 4pt ring outside the zone's
    /// edge, white at 50%, after .38s, holding then fading over 1s.
    func wexFlash(zone id: UUID) {
        guard let zone = model.zone(id) else { return }
        let radius = WexCanvas.ZoneStyle(color: zone.color, sub: zone.parent != nil).radius
        WexFlashRing.show(around: zone.frame, radius: radius, in: surface.zones)
    }

    /// A new agent's card: the same ring outside its edge (radius 12).
    func wexFlash(card id: UUID) {
        guard let cardView = view(id), let parent = cardView.superview else { return }
        WexFlashRing.show(around: cardView.frame, radius: 12, in: parent, below: cardView)
    }
}

/// CSS's `box-shadow: 0 0 0 4px` for a second: a 4pt band around a frame (canvas points, so it
/// scales with the zoom), its outer corners the frame's radius + 4. A view, so AppKit places it.
final class WexFlashRing: NSView {
    private let band = CAShapeLayer()

    static func show(around rect: CGRect, radius: CGFloat, in parent: NSView, below sibling: NSView? = nil) {
        guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
        let ring = WexFlashRing(frame: rect.insetBy(dx: -4, dy: -4))
        ring.band.path = CGPath(
            roundedRect: CGRect(origin: .zero, size: ring.frame.size).insetBy(dx: 2, dy: 2),
            cornerWidth: radius + 2, cornerHeight: radius + 2, transform: nil)
        parent.addSubview(ring, positioned: .below, relativeTo: sibling)
        ring.play()
    }

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        band.fillColor = nil
        band.strokeColor = NSColor(srgbRed: 232 / 255, green: 226 / 255, blue: 238 / 255, alpha: 0.5).cgColor
        band.lineWidth = 4
        band.opacity = 0
        layer?.addSublayer(band)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    private func play() {
        guard let host = layer else { return }
        band.frame = host.bounds
        let fade = CAKeyframeAnimation(keyPath: "opacity")
        fade.values = [1, 1, 0]
        fade.keyTimes = [0, 0.6, 1]
        fade.duration = 1
        fade.beginTime = band.convertTime(CACurrentMediaTime(), from: nil) + 0.38
        CATransaction.begin()
        CATransaction.setCompletionBlock { [weak self] in self?.removeFromSuperview() }
        band.add(fade, forKey: "wexFlash")
        CATransaction.commit()
    }
}
