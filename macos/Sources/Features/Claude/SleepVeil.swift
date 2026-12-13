#if os(macOS)
import SwiftUI

/// Over a sleeping pane (`PaneSleep`): the same dimmed pane and typed
/// line as "Ready for response", saying "Idle". Clicks pass through to the
/// pane, and a click there wakes it.
struct SleepVeil: View {
    static let text = "Idle"

    let surfaceID: UUID
    /// The pane's cell size in points, to match the terminal's text size.
    let cellSize: CGSize
    @ObservedObject private var sleep = PaneSleep.shared

    var body: some View {
        if sleep.isVeiled(surfaceID), LosttyWindowStyle.isMockup {
            WexWakePill()
        } else if sleep.isVeiled(surfaceID) {
            ReadyLine(
                text: Self.text,
                fontSize: ClaudeReadyOverlay.fontSize(cellHeight: cellSize.height))
                .allowsHitTesting(false)
        }
    }
}

/// wex's sleeping pane (`.pane.zz`, `.wake`): its text faded to .35, and a
/// pill a little above the middle, "Asleep · click to wake".
struct WexWakePill: View {
    var body: some View {
        GeometryReader { geometry in
            ZStack {
                WexTheme.terminalBackground.opacity(0.65)
                Text("Asleep · click to wake")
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
    }
}
#endif
