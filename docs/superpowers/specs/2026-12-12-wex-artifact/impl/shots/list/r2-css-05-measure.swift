import SwiftUI
import AppKit
struct Menu: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach([("Coordinator","Plans, hands out tickets, takes the manager seat"),("Worker","Builds one ticket"),("Verifier","Runs the app and checks the work")], id: \.0) { n, b in
                VStack(alignment: .leading, spacing: 0) {
                    Text(n).font(.system(size: 13)).frame(height: 17.55)
                    Text(b).font(.system(size: 11)).lineSpacing(0.7).padding(.vertical, 0.3).fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 7).padding(.horizontal, 9)
            }
        }
        .padding(5)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.gray)
        .fixedSize(horizontal: false, vertical: true)
    }
}
@MainActor func measure(_ w: CGFloat) {
    let v = ZStack(alignment: .topLeading) {
        Menu().frame(minWidth: min(190, w), maxWidth: w, alignment: .leading).fixedSize(horizontal: true, vertical: false)
            .background(GeometryReader { g in Color.clear.onAppear { print("button", w, "menu", g.size) } })
    }.frame(width: w + 40, height: 400, alignment: .topLeading)
    let r = ImageRenderer(content: v); _ = r.nsImage
    let h = NSHostingView(rootView: v); h.frame = NSRect(x: 0, y: 0, width: w + 40, height: 400); h.layoutSubtreeIfNeeded()
    print(w, h.fittingSize)
}
MainActor.assumeIsolated { for w in [412.0, 242.0, 180.0] { measure(w) } }
RunLoop.main.run(until: Date().addingTimeInterval(0.5))
