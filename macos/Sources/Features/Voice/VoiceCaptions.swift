#if os(macOS)
import AppKit
import SwiftUI

/// What the captions show: the words, the mic's recent levels (0 to 1,
/// oldest first), how far the send bar has filled, and a note in place of
/// words (the models loading, no mic).
@MainActor
final class VoiceCaptionsModel: ObservableObject {
    static let waveBars = 9

    @Published var words = VoiceWords()
    @Published var levels = [Double](repeating: 0, count: waveBars)
    @Published var note: String?
    @Published var sent = false
    /// Recording: the dot, the wave and the send bar show.
    @Published var live = false
    /// The pane's zone's; purple outside every zone.
    @Published var color = CanvasZone.Color.purple
    var progress: (Date) -> Double = { _ in 0 }

    func level(_ level: Double) {
        levels = Array((levels + [level]).suffix(Self.waveBars))
    }
}

/// Live captions across the bottom of a pane while it listens: up to three
/// lines of words, faint until they're set, newest at the bottom, the top line fading only when
/// there's more above it; under them a red dot, the sound wave, the send
/// bar, which fills while you're quiet and sends when it's full, and the
/// key that throws the message away. On the colour of the pane's zone.
@MainActor
final class VoiceCaptions {
    let model = VoiceCaptionsModel()
    private let host: VoiceCaptionsHost

    init() {
        host = VoiceCaptionsHost(rootView: VoiceCaptionsView(model: model))
        host.translatesAutoresizingMaskIntoConstraints = false
        host.sizingOptions = [.intrinsicContentSize]
    }

    func attach(to view: NSView) {
        if let pane = (view as? Ghostty.SurfaceView)?.id, let color = CanvasController.shared?.zoneColor(ofPane: pane) {
            model.color = color
        }
        // On the pane's visible box, not its terminal view: in wex a short screen's view is
        // drawn lower than the pane and cut off (SurfaceScrollView.lowered), which hid the
        // captions' bottom, or all of them under the task rows.
        let pane = sequence(first: view, next: \.superview).first { $0 is SurfaceScrollView } ?? view
        pane.addSubview(host)
        NSLayoutConstraint.activate([
            host.leadingAnchor.constraint(equalTo: pane.leadingAnchor),
            host.trailingAnchor.constraint(equalTo: pane.trailingAnchor),
            host.bottomAnchor.constraint(equalTo: pane.bottomAnchor),
        ])
    }

    /// Fades out, then leaves the pane.
    func remove(after delay: TimeInterval = 0) {
        let host = host
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
            NSAnimationContext.runAnimationGroup({ context in
                context.duration = 0.3
                host.animator().alphaValue = 0
            }, completionHandler: { host.removeFromSuperview() })
        }
    }

    /// Not recording any more: `note` in place of everything, then gone.
    func leave(saying note: String, after delay: TimeInterval) {
        model.live = false
        model.note = note
        remove(after: delay)
    }

    /// A note across the bottom of the pane for a few seconds.
    static func flash(_ note: String, on view: NSView) {
        let captions = VoiceCaptions()
        captions.model.note = note
        captions.attach(to: view)
        captions.remove(after: 4)
    }
}

/// Clicks go through the captions to the terminal under them.
private final class VoiceCaptionsHost: NSHostingView<VoiceCaptionsView> {
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}

struct VoiceCaptionsView: View {
    @ObservedObject var model: VoiceCaptionsModel
    @State private var tall = false

    static let size: CGFloat = 14
    static let spacing: CGFloat = 3
    static let lines: CGFloat = 3
    /// How solid a word is while it's still a guess.
    static let faint = 0.55
    private static let ink = Color(red: 0xEC / 255, green: 0xEA / 255, blue: 0xF0 / 255)
    private static let night = NSColor(srgbRed: 0x14 / 255, green: 0x13 / 255, blue: 0x18 / 255, alpha: 1)
    private static var limit: CGFloat {
        NSLayoutManager().defaultLineHeight(for: .systemFont(ofSize: size)) * lines + spacing * (lines - 1)
    }

    /// The captions' ground: the zone's colour, dark enough to read on.
    private var ground: Color {
        Color(nsColor: Self.night.blended(withFraction: 0.4, of: model.color.pill) ?? Self.night)
    }

    var body: some View {
        TimelineView(.animation) { context in
            let now = context.date
            VStack(alignment: .leading, spacing: 8) {
                words(now)
                    .font(.system(size: Self.size))
                    .lineSpacing(Self.spacing)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(GeometryReader { Color.clear.preference(key: Natural.self, value: $0.size.height) })
                    // A fixed height once it's over: a flexible one still asks the window for
                    // every line, which pushed the dot and the send bar out of the pane's bottom.
                    .frame(height: tall ? Self.limit : nil, alignment: .bottom)
                    .clipped()
                    .mask(LinearGradient(
                        stops: [.init(color: tall ? .clear : .black, location: 0), .init(color: .black, location: tall ? 0.3 : 0)],
                        startPoint: .top, endPoint: .bottom))
                if model.live { meta(now) }
            }
            .padding(.horizontal, 18)
            .padding(.top, 30)
            .padding(.bottom, 12)
            .background(LinearGradient(
                stops: [.init(color: ground.opacity(0), location: 0), .init(color: ground.opacity(0.98), location: 0.4)],
                startPoint: .top, endPoint: .bottom))
        }
        // Measured on the words' own layout, which no animation moves, so the top fade never flickers.
        .onPreferenceChange(Natural.self) { tall = $0 > Self.limit + 1 }
    }

    private func words(_ now: Date) -> Text {
        if let note = model.note { return Text(note).foregroundColor(Self.ink.opacity(0.75)) }
        guard !model.words.words.isEmpty || !model.words.guesses.isEmpty else { return Text(" ") }
        let set = model.words.words.reduce(Text("")) { line, word in
            // It was a faint guess until now, or it turns faint and back as it changes.
            let setting = Self.faint + (1 - Self.faint) * Self.part(of: 0.22, since: word.shows, now)
            let fixing = word.fixed.map { Self.faint + (1 - Self.faint) * Self.part(of: 0.35, since: $0, now) } ?? 1
            return line + Text(word.text + " ").foregroundColor(Self.ink.opacity(min(setting, fixing)))
        }
        return model.words.guesses.reduce(set) { line, guess in
            line + Text(guess.text + " ").foregroundColor(Self.ink.opacity(Self.faint * Self.part(of: 0.22, since: guess.shows, now)))
        }
    }

    /// How far into `length` seconds from `start` it is, 0 to 1.
    private static func part(of length: TimeInterval, since start: Date, _ now: Date) -> Double {
        min(1, max(0, now.timeIntervalSince(start) / length))
    }

    private func meta(_ now: Date) -> some View {
        let pulse = now.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: 1.6) / 1.6
        let progress = model.sent ? 1 : model.progress(now)
        return HStack(spacing: 10) {
            Circle().fill(Color.red).frame(width: 7, height: 7)
                .background(Circle().fill(Color.red.opacity(0.45 * (1 - pulse))).scaleEffect(1 + pulse * 1.7))
            HStack(spacing: 2) {
                ForEach(Array(model.levels.enumerated()), id: \.offset) { _, level in
                    Capsule().fill(Self.ink.opacity(0.8)).frame(width: 2.5, height: 3 + level * 11)
                }
            }
            .frame(height: 14)
            .animation(.linear(duration: 0.09), value: model.levels)
            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.14))
                    Capsule().fill(Color(nsColor: model.color.caption(dark: true)))
                        .frame(width: geometry.size.width * progress)
                }
            }
            .frame(height: 3)
            Text("esc")
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .foregroundColor(Self.ink)
                .padding(.horizontal, 7)
                .padding(.vertical, 2)
                .background(RoundedRectangle(cornerRadius: 5).fill(Color.white.opacity(0.12)))
                .overlay(RoundedRectangle(cornerRadius: 5).strokeBorder(Color.white.opacity(0.2), lineWidth: 1))
        }
    }

    private struct Natural: PreferenceKey {
        static let defaultValue: CGFloat = 0
        static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) { value = max(value, nextValue()) }
    }
}
#endif
