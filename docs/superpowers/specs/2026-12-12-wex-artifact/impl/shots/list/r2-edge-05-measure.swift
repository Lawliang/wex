import SwiftUI
import AppKit
MainActor.assumeIsolated {
  for t in ["wex", "A very long zone name that wraps"] {
    let v = Text(t).font(.system(size: 17, weight: .bold)).lineSpacing(2.95).padding(.vertical, 1.475).frame(width: 200, alignment: .leading).fixedSize(horizontal: false, vertical: true)
    print(t, NSHostingView(rootView: v).fittingSize)
  }
}
