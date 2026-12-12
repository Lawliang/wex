import SwiftUI

/// The map at the bottom of the side menu: every zone and card, the view box, the zoom %.
struct WexMinimap: View {
    @ObservedObject var state: WexSideMenuState

    var body: some View {
        RoundedRectangle(cornerRadius: 8)
            .fill(WexTheme.background)
            .overlay(RoundedRectangle(cornerRadius: 8).stroke(WexTheme.hairline, lineWidth: 1))
            .padding([.horizontal, .bottom], 10)
    }
}
