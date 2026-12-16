#if os(macOS)
import AppKit
import QuartzCore
import SwiftUI

/// How a card shows that its agent is working, chosen in Settings.
enum WorkingAnimation: String, CaseIterable, Identifiable {
    case sweep, orbit, breathe, scan, smoke, dots, off

    var id: String { rawValue }

    var title: String {
        switch self {
        case .sweep: "Hairline sweep"
        case .orbit: "Edge orbit"
        case .breathe: "Breathe"
        case .scan: "Scan"
        case .smoke: "Smoke"
        case .dots: "Turning dots"
        case .off: "Off"
        }
    }

    var detail: String {
        switch self {
        case .sweep: "A light runs along the working tab's bottom edge, or a lone terminal card's top edge."
        case .orbit: "A light circles the card's whole edge."
        case .breathe: "The card's edge glows in and out."
        case .scan: "A faint band moves down the card."
        case .smoke: "Smoke drifts across the card's title bar."
        case .dots: "Braille dots turn beside the card's title."
        case .off: "Nothing on the card; the side menu still shows it."
        }
    }
}

/// The active card's coral outline, and the working animation.
@MainActor
final class CardLookPreferences: ObservableObject {
    static let shared = CardLookPreferences()
    static let outlineKey = "WexCoralOutline"
    static let animationKey = "WexWorkingAnimation"

    private let defaults: UserDefaults

    @Published var coralOutline: Bool {
        didSet { defaults.set(coralOutline, forKey: Self.outlineKey) }
    }

    @Published var animation: WorkingAnimation {
        didSet { defaults.set(animation.rawValue, forKey: Self.animationKey) }
    }

    init(defaults: UserDefaults = .ghostty) {
        self.defaults = defaults
        coralOutline = defaults.object(forKey: Self.outlineKey) as? Bool ?? true
        animation = defaults.string(forKey: Self.animationKey).flatMap(WorkingAnimation.init) ?? .sweep
    }
}

enum CardCoral {
    static let base = NSColor(srgbRed: 217 / 255, green: 119 / 255, blue: 87 / 255, alpha: 1)
    static let light = NSColor(srgbRed: 243 / 255, green: 165 / 255, blue: 138 / 255, alpha: 1)
}

/// Over a card while its agent works: the edge animations (sweep, orbit,
/// breathe, scan) as Core Animation layers, so they cost the app nothing per
/// frame. Smoke and the turning dots live in the card's header. Takes no
/// clicks.
final class CardWorkingGlow: NSView {
    private var shown: WorkingAnimation = .off
    private var drawnSize: CGSize = .zero
    private let clip = CALayer()

    override init(frame: NSRect) {
        super.init(frame: frame)
        wantsLayer = true
        layer?.masksToBounds = false
        clip.masksToBounds = true
        clip.cornerCurve = .circular
        layer?.addSublayer(clip)
    }

    @available(*, unavailable)
    required init?(coder: NSCoder) { fatalError("init(coder:) is not supported") }

    override var isFlipped: Bool { true }
    override func hitTest(_ point: NSPoint) -> NSView? { nil }

    /// Shows `animation`, or nothing (`.off`).
    func show(_ animation: WorkingAnimation) {
        let edge: WorkingAnimation = switch animation {
        case .sweep, .orbit, .breathe, .scan: animation
        case .smoke, .dots, .off: .off
        }
        guard edge != shown else { return }
        shown = edge
        rebuild()
    }

    override func layout() {
        super.layout()
        guard bounds.size != drawnSize else { return }
        rebuild()
    }

    private var reduceMotion: Bool { NSWorkspace.shared.accessibilityDisplayShouldReduceMotion }

    private func rebuild() {
        drawnSize = bounds.size
        clip.sublayers?.forEach { $0.removeFromSuperlayer() }
        layer?.sublayers?.filter { $0 !== clip }.forEach { $0.removeFromSuperlayer() }
        CATransaction.begin()
        CATransaction.setDisableActions(true)
        clip.frame = bounds
        clip.cornerRadius = CardView.cornerRadius
        switch shown {
        case .sweep: addSweep()
        case .orbit: addOrbit()
        case .breathe: addBreathe()
        case .scan: addScan()
        case .smoke, .dots, .off: break
        }
        CATransaction.commit()
    }

    /// A 2pt coral track along the top, a light running along it every 1.3s.
    private func addSweep() {
        let track = CALayer()
        track.frame = CGRect(x: 0, y: 0, width: bounds.width, height: 2)
        track.backgroundColor = CardCoral.base.withAlphaComponent(reduceMotion ? 0.55 : 0.14).cgColor
        track.masksToBounds = true
        clip.addSublayer(track)
        guard !reduceMotion else { return }
        let bar = CAGradientLayer()
        let width = bounds.width * 0.4
        bar.frame = CGRect(x: 0, y: 0, width: width, height: 2)
        bar.startPoint = CGPoint(x: 0, y: 0.5)
        bar.endPoint = CGPoint(x: 1, y: 0.5)
        bar.colors = [NSColor.clear, CardCoral.base, CardCoral.light, NSColor.clear].map(\.cgColor)
        track.addSublayer(bar)
        let run = CABasicAnimation(keyPath: "position.x")
        run.fromValue = -1.1 * width + width / 2
        run.toValue = 2.6 * width + width / 2
        run.duration = 1.3
        run.timingFunction = CAMediaTimingFunction(controlPoints: 0.4, 0, 0.2, 1)
        run.repeatCount = .infinity
        bar.add(run, forKey: "sweep")
    }

    /// The card's edge as a 1.5pt stroke, for orbit and breathe.
    private func edge() -> CAShapeLayer {
        let shape = CAShapeLayer()
        shape.frame = bounds
        let inset = bounds.insetBy(dx: 0.75, dy: 0.75)
        let radius = max(0, CardView.cornerRadius - 0.75)
        shape.path = CGPath(roundedRect: inset, cornerWidth: radius, cornerHeight: radius, transform: nil)
        shape.fillColor = nil
        shape.strokeColor = NSColor.black.cgColor
        shape.lineWidth = 1.5
        return shape
    }

    /// A coral light with a fading tail circling the edge every 2.4s.
    private func addOrbit() {
        guard !reduceMotion else {
            let still = edge()
            still.strokeColor = CardCoral.base.withAlphaComponent(0.6).cgColor
            layer?.addSublayer(still)
            return
        }
        let holder = CALayer()
        holder.frame = bounds
        holder.mask = edge()
        let side = hypot(bounds.width, bounds.height)
        let light = CAGradientLayer()
        light.type = .conic
        light.frame = CGRect(x: bounds.midX - side / 2, y: bounds.midY - side / 2, width: side, height: side)
        light.startPoint = CGPoint(x: 0.5, y: 0.5)
        light.endPoint = CGPoint(x: 0.5, y: 0)
        light.colors = [NSColor.clear, NSColor.clear, CardCoral.base, CardCoral.light, NSColor.clear].map(\.cgColor)
        light.locations = [0, 0.7, 0.85, 0.9, 0.96]
        holder.addSublayer(light)
        layer?.addSublayer(holder)
        let turn = CABasicAnimation(keyPath: "transform.rotation.z")
        turn.fromValue = 0
        turn.toValue = -2 * Double.pi
        turn.duration = 2.4
        turn.repeatCount = .infinity
        light.add(turn, forKey: "orbit")
    }

    /// The edge glowing coral in and out, .95s each way.
    private func addBreathe() {
        let glow = edge()
        glow.strokeColor = CardCoral.base.cgColor
        glow.lineWidth = 1
        glow.shadowColor = CardCoral.base.cgColor
        glow.shadowRadius = 7
        glow.shadowOffset = .zero
        glow.shadowOpacity = 0.35
        layer?.addSublayer(glow)
        guard !reduceMotion else {
            glow.opacity = 0.6
            return
        }
        let fade = CABasicAnimation(keyPath: "opacity")
        fade.fromValue = 0.3
        fade.toValue = 1
        fade.duration = 0.95
        fade.autoreverses = true
        fade.repeatCount = .infinity
        fade.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        glow.add(fade, forKey: "breathe")
    }

    /// A faint coral band moving down the card every 2.6s.
    private func addScan() {
        guard !reduceMotion else { return }
        let band = CAGradientLayer()
        band.frame = CGRect(x: 0, y: -40, width: bounds.width, height: 38)
        band.colors = [NSColor.clear, CardCoral.base.withAlphaComponent(0.10), NSColor.clear].map(\.cgColor)
        clip.addSublayer(band)
        let move = CABasicAnimation(keyPath: "position.y")
        move.fromValue = -20
        move.toValue = bounds.height + 20
        move.duration = 2.6
        move.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
        move.repeatCount = .infinity
        band.add(move, forKey: "scan")
    }
}

/// Settings: the active card's outline, and a tile for each working
/// animation, each playing it.
struct CardLookSection: View {
    @ObservedObject var look: CardLookPreferences

    var body: some View {
        Section("Terminal look") {
            Toggle("Coral outline on the active terminal", isOn: $look.coralOutline)
            Text("The terminal you're in gets a warm coral edge. Off, a white one.")
                .font(.caption)
                .foregroundStyle(.secondary)
            WorkingTileGrid(look: look)
        }
    }
}

/// "Working animation", its tiles, and what the chosen one does.
struct WorkingTileGrid: View {
    @ObservedObject var look: CardLookPreferences

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Working animation")
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 4), spacing: 10) {
                ForEach(WorkingAnimation.allCases) { animation in
                    WorkingTile(animation: animation, chosen: look.animation == animation) {
                        look.animation = animation
                    }
                }
            }
            Text(look.animation.detail)
                .font(.caption)
                .foregroundStyle(.secondary)
        }
    }
}

/// One working animation's tile: a small card playing it, and its name.
private struct WorkingTile: View {
    let animation: WorkingAnimation
    let chosen: Bool
    let pick: () -> Void
    @State private var hovering = false

    var body: some View {
        Button {
            NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
            pick()
        } label: {
            VStack(spacing: 5) {
                WorkingMiniCard(animation: animation)
                    .frame(height: 40)
                Text(animation.title)
                    .font(.system(size: 11, weight: chosen ? .semibold : .regular))
                    .foregroundStyle(chosen || hovering ? .primary : .secondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .padding(6)
            .contentShape(Rectangle())
        }
        .buttonStyle(WorkingTileStyle(chosen: chosen, hovering: hovering))
        .onHover { inside in
            hovering = inside
            if inside { NSCursor.pointingHand.push() } else { NSCursor.pop() }
        }
        .accessibilityLabel("Working animation, \(animation.title)")
        .accessibilityAddTraits(chosen ? .isSelected : [])
    }
}

private struct WorkingTileStyle: ButtonStyle {
    let chosen: Bool
    let hovering: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func makeBody(configuration: Configuration) -> some View {
        let coral = Color(nsColor: CardCoral.base)
        configuration.label
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.primary.opacity(configuration.isPressed ? 0.12 : hovering ? 0.07 : 0.03)))
            .overlay(
                RoundedRectangle(cornerRadius: 8)
                    .strokeBorder(chosen ? coral : Color.primary.opacity(hovering ? 0.25 : 0.12), lineWidth: chosen ? 1.5 : 1))
            .shadow(color: chosen ? coral.opacity(0.25) : .clear, radius: 4)
            .scaleEffect(reduceMotion ? 1 : configuration.isPressed ? 0.96 : chosen ? 1.02 : 1)
            .animation(reduceMotion ? nil : .spring(response: 0.25, dampingFraction: 0.7), value: chosen)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.12), value: configuration.isPressed)
    }
}

/// A tiny dark card playing `animation`, for its tile.
private struct WorkingMiniCard: View {
    let animation: WorkingAnimation
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        let coral = Color(nsColor: CardCoral.base)
        let light = Color(nsColor: CardCoral.light)
        let shape = RoundedRectangle(cornerRadius: 5)
        TimelineView(.animation(minimumInterval: 1 / 30, paused: reduceMotion)) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            GeometryReader { geometry in
                let size = geometry.size
                ZStack(alignment: .topLeading) {
                    shape.fill(WexTheme.terminalBackground)
                    switch animation {
                    case .sweep:
                        let phase = reduceMotion ? 0.4 : (t / 1.3).truncatingRemainder(dividingBy: 1)
                        let width = size.width * 0.4
                        Rectangle().fill(coral.opacity(reduceMotion ? 0.55 : 0.14)).frame(height: 2)
                        if !reduceMotion {
                            LinearGradient(colors: [.clear, coral, light, .clear], startPoint: .leading, endPoint: .trailing)
                                .frame(width: width, height: 2)
                                .offset(x: -1.1 * width + phase * 3.7 * width)
                        }
                    case .orbit:
                        let turn = reduceMotion ? 0 : (t / 2.4).truncatingRemainder(dividingBy: 1)
                        shape.strokeBorder(AngularGradient(
                            stops: [.init(color: .clear, location: 0), .init(color: .clear, location: 0.7),
                                    .init(color: coral, location: 0.85), .init(color: light, location: 0.9),
                                    .init(color: .clear, location: 0.96)],
                            center: .center, angle: .degrees(-turn * 360)), lineWidth: 1.5)
                    case .breathe:
                        let glow = reduceMotion ? 0.6 : 0.65 + 0.35 * sin(t * .pi / 0.95)
                        shape.strokeBorder(coral.opacity(glow), lineWidth: 1)
                            .shadow(color: coral.opacity(glow * 0.4), radius: 3)
                    case .scan:
                        let phase = reduceMotion ? 0.5 : (t / 2.6).truncatingRemainder(dividingBy: 1)
                        LinearGradient(colors: [.clear, coral.opacity(0.22), .clear], startPoint: .top, endPoint: .bottom)
                            .frame(height: 16)
                            .offset(y: -16 + phase * (size.height + 16))
                    case .smoke:
                        let drift = reduceMotion ? 0 : sin(t / 1.6) * 0.08
                        EllipticalGradient(colors: [Color(red: 0.85, green: 0.31, blue: 0.47).opacity(0.35), .clear],
                                           center: UnitPoint(x: 0.3 + drift, y: 1.1))
                        EllipticalGradient(colors: [coral.opacity(0.32), .clear], center: UnitPoint(x: 0.7 - drift, y: 1.1))
                    case .dots:
                        WexFidget().frame(maxWidth: .infinity, maxHeight: .infinity)
                    case .off:
                        EmptyView()
                    }
                }
                .clipShape(shape)
                .overlay(shape.strokeBorder(Color.white.opacity(0.08), lineWidth: 1))
            }
        }
        .accessibilityHidden(true)
    }
}
extension EnvironmentValues {
    /// A card's rows draw the working animation themselves: the card holds
    /// several terminals, so its edge can't say which one works.
    @Entry var workingRowMarks = false
}

/// The working animation on one row, tab or chip of a card: the sweep along
/// its bottom, as a progress bar under its own words (along the top it
/// would sit on the row above's line), a light circling it, its outline breathing, or a band crossing
/// it. Smoke and the dots are drawn elsewhere.
struct WorkingRowMark: View {
    let animation: WorkingAnimation
    let size: CGSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var moving = false

    private static let coral = Color(nsColor: CardCoral.base)
    private static let light = Color(nsColor: CardCoral.light)
    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: 6) }

    var body: some View {
        ZStack(alignment: .topLeading) {
            switch animation {
            case .sweep: sweep
            case .orbit: orbit
            case .breathe: breathe
            case .scan: scan
            case .smoke, .dots, .off: EmptyView()
            }
        }
        .frame(width: size.width, height: size.height, alignment: .topLeading)
        .accessibilityHidden(true)
        .onAppear {
            guard !reduceMotion else { return }
            let duration: Double = switch animation {
            case .sweep: 1.3
            case .orbit: 2.4
            case .breathe: 0.95
            default: 2.6
            }
            let curve: Animation = switch animation {
            case .sweep: .timingCurve(0.4, 0, 0.2, 1, duration: duration)
            case .orbit: .linear(duration: duration)
            default: .easeInOut(duration: duration)
            }
            withAnimation(curve.repeatForever(autoreverses: animation == .breathe)) { moving = true }
        }
    }

    private var sweep: some View {
        let width = size.width * 0.4
        return ZStack(alignment: .leading) {
            Rectangle().fill(Self.coral.opacity(reduceMotion ? 0.55 : 0.14))
            if !reduceMotion {
                LinearGradient(colors: [.clear, Self.coral, Self.light, .clear], startPoint: .leading, endPoint: .trailing)
                    .frame(width: width)
                    .offset(x: moving ? 2.6 * width : -1.1 * width)
            }
        }
        .frame(width: size.width, height: 2)
        .clipped()
        .frame(width: size.width, height: size.height, alignment: .bottom)
    }

    private var orbit: some View {
        let side = hypot(size.width, size.height)
        let stroke = shape.inset(by: 0.75).stroke(lineWidth: 1.5)
        return Group {
            if reduceMotion {
                stroke.foregroundStyle(Self.coral.opacity(0.6))
            } else {
                AngularGradient(
                    stops: [.init(color: .clear, location: 0), .init(color: .clear, location: 0.7),
                            .init(color: Self.coral, location: 0.85), .init(color: Self.light, location: 0.9),
                            .init(color: .clear, location: 0.96)],
                    center: .center)
                    .frame(width: side, height: side)
                    .rotationEffect(.degrees(moving ? 360 : 0))
                    .frame(width: size.width, height: size.height)
                    .mask(stroke)
            }
        }
        .frame(width: size.width, height: size.height)
    }

    private var breathe: some View {
        let glow = reduceMotion ? 0.6 : moving ? 1 : 0.3
        return shape.inset(by: 1).stroke(Self.coral, lineWidth: 1)
            .shadow(color: Self.coral.opacity(glow * 0.35), radius: 4)
            .opacity(glow)
            .frame(width: size.width, height: size.height)
    }

    private var scan: some View {
        LinearGradient(colors: [.clear, Self.coral.opacity(0.18), .clear], startPoint: .leading, endPoint: .trailing)
            .frame(width: 40, height: size.height)
            .offset(x: moving ? size.width : -40)
            .opacity(reduceMotion ? 0 : 1)
            .frame(width: size.width, height: size.height, alignment: .leading)
            .clipped()
    }
}
#endif
