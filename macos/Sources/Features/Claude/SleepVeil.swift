#if os(macOS)
import AppKit
import CoreImage
import SwiftUI

/// Over a pane while it sleeps (`PaneSleep`): the terminal as it was just
/// before, darkened, saying "Sleeping". Claude's `/exit` and its resume run
/// underneath, out of sight; while it wakes the cover says "Waking up" and
/// stays until Claude has drawn its input box, so it lifts onto Claude, not
/// the resume command. Clicks pass through to the pane, and a click there
/// wakes it.
struct SleepVeil: View {
    static let sleeping = "Sleeping · click to wake"
    static let waking = "Waking up…"
    /// The longest the cover waits for Claude's input box once Claude is back.
    static let linger: Duration = .seconds(8)

    let surfaceID: UUID
    let background: Color
    @ObservedObject private var sleep = PaneSleep.shared
    @State private var lingering = false

    var body: some View {
        let phase = sleep.phase(surfaceID)
        ZStack {
            if phase != nil || lingering {
                SleepCover(picture: SleepSnapshots.shots[surfaceID], background: background, text: text(phase))
                    .transition(.opacity)
            }
        }
        .animation(.easeOut(duration: 0.25), value: phase != nil || lingering)
        .onChange(of: phase) { old, new in
            guard case .waking(let agent) = old, new == nil else { return }
            lingering = true
            Task {
                let clock = ContinuousClock(), end = clock.now + Self.linger
                while clock.now < end, !Self.drawn(surfaceID, after: agent.resumeCommand) { try? await Task.sleep(for: .milliseconds(150)) }
                try? await Task.sleep(for: .milliseconds(250))
                lingering = false
                if sleep.phase(surfaceID) == nil { SleepSnapshots.shots[surfaceID] = nil }
            }
        }
    }

    /// Whether the new Claude has drawn its input box: a long rule of "─"
    /// below the resume command, as the old Claude's box can still be on
    /// screen above it.
    static func drawn(_ pane: UUID, after command: String) -> Bool {
        guard let view = PaneTyping.surface(pane) else { return true }
        return hasInputBox(TicketDelivery.screen(of: view), after: command)
    }

    static func hasInputBox(_ screen: String, after command: String) -> Bool {
        let lines = screen.split(separator: "\n", omittingEmptySubsequences: false)
        let key = command.prefix(24)
        let typed = lines.lastIndex { $0.contains(key) } ?? -1
        let rule = lines.lastIndex { $0.contains(String(repeating: "─", count: 20)) } ?? -1
        return rule > typed
    }

    private func text(_ phase: SleepPhase?) -> String {
        switch phase {
        case .fallingAsleep, .asleep: Self.sleeping
        case .waking, nil: Self.waking
        }
    }
}

/// The picture of the terminal, darkened, with its word in a pill a little
/// above the middle. With no picture (the app restarted meanwhile), the
/// terminal's own background.
struct SleepCover: View {
    let picture: CGImage?
    let background: Color
    let text: String

    var body: some View {
        GeometryReader { geometry in
            ZStack {
                background
                if let picture {
                    let scale = NSScreen.main?.backingScaleFactor ?? 2
                    Image(decorative: picture, scale: scale)
                        .frame(width: geometry.size.width, height: geometry.size.height, alignment: .topLeading)
                        .clipped()
                }
                Color.black.opacity(0.55)
                Text(text)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Color(losttyHex: 0xA39CAA))
                    .lineLimit(1)
                    .fixedSize()
                    .padding(.vertical, 6)
                    .padding(.horizontal, 14)
                    .background(Capsule().fill(Color(losttyHex: 0x211E26)))
                    .overlay(Capsule().strokeBorder(Color(losttyHex: 0x2C2833), lineWidth: 1))
                    .position(x: geometry.size.width / 2, y: geometry.size.height * 0.42)
            }
        }
        .allowsHitTesting(false)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(text)
    }
}

/// Each sleeping pane's terminal, copied just before its `/exit`.
@MainActor
enum SleepSnapshots {
    static var shots: [UUID: CGImage] = [:]

    /// A copy of the frame `view` shows now: Ghostty draws it into an
    /// IOSurface it sets as its layer's contents, and reuses that surface.
    static func take(_ view: NSView) -> CGImage? {
        let layers = [view.layer] + (view.layer?.sublayers ?? [])
        guard let surface = layers.lazy.compactMap({ $0?.contents as? IOSurface }).first else { return nil }
        let image = CIImage(ioSurface: surface)
        return CIContext().createCGImage(image, from: image.extent)
    }
}
#endif
