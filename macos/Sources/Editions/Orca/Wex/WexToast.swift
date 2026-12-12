import AppKit
import SwiftUI

/// The canvas's toast (the artifact's `.toast`): one line, 14pt from the canvas's top, centered,
/// fading in and out over .2s, gone after 2.2s.
@MainActor
final class WexToast: ObservableObject {
    @Published private(set) var text = ""
    @Published private(set) var shown = false
    private var hide: DispatchWorkItem?

    func show(_ message: String) {
        text = message
        withAnimation(WexAskStyle.ease(0.2)) { shown = true }
        hide?.cancel()
        let work = DispatchWorkItem { [weak self] in withAnimation(WexAskStyle.ease(0.2)) { self?.shown = false } }
        hide = work
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.2, execute: work)
    }
}

struct WexToastView: View {
    @ObservedObject var toast: WexToast

    var body: some View {
        Text(toast.text)
            .font(.system(size: 12.5))
            .foregroundStyle(WexTheme.textPrimary)
            .lineLimit(1)
            .padding(.horizontal, 14)
            .padding(.vertical, 7)
            .background(RoundedRectangle(cornerRadius: 18).fill(WexTheme.surfaceRaised))
            .overlay(RoundedRectangle(cornerRadius: 18).strokeBorder(WexTheme.hairline, lineWidth: 1))
            .opacity(toast.shown ? 1 : 0)
            .padding(.top, 14)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .ignoresSafeArea()
            .accessibilityHidden(!toast.shown)
    }
}

/// Over the canvas, taking no clicks.
final class WexToastHost: NSHostingView<WexToastView> {
    override func hitTest(_ point: NSPoint) -> NSView? { nil }
}
