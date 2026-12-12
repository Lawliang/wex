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
        let width = 2 / CanvasSelectionRing.shownZoom(of: cardView)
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
        guard let zone = model.zone(id), let host = surface.zones.layer else { return }
        let radius = WexCanvas.ZoneStyle(color: zone.color, sub: zone.parent != nil).radius
        wexRing(around: zone.frame, radius: radius, in: host, flipped: surface.zones.isFlipped)
    }

    /// A new agent's card: the same ring outside its edge (radius 12).
    func wexFlash(card id: UUID) {
        guard let cardView = view(id), let parent = cardView.superview, let host = parent.layer else { return }
        wexRing(around: cardView.frame, radius: 12, in: host, flipped: parent.isFlipped, below: cardView.layer)
    }

    /// CSS's `box-shadow: 0 0 0 4px`: a 4pt band around `rect` (world points, scaled with the canvas),
    /// its outer corners `radius` + 4.
    private func wexRing(around rect: CGRect, radius: CGFloat, in host: CALayer, flipped: Bool, below: CALayer? = nil) {
        guard !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion else { return }
        var frame = rect
        if flipped != host.isGeometryFlipped { frame.origin.y = host.bounds.height - frame.maxY }
        let ring = CAShapeLayer()
        let band = frame.insetBy(dx: -2, dy: -2)
        ring.path = CGPath(roundedRect: band, cornerWidth: radius + 2, cornerHeight: radius + 2, transform: nil)
        ring.fillColor = nil
        ring.strokeColor = NSColor(srgbRed: 232 / 255, green: 226 / 255, blue: 238 / 255, alpha: 0.5).cgColor
        ring.lineWidth = 4
        ring.opacity = 0
        if let below { host.insertSublayer(ring, below: below) } else { host.addSublayer(ring) }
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
}
