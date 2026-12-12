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
}
