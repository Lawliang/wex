import SwiftUI

/// The Zone/Status switch and the terminals, grouped by zone or by status.
struct WexTerminalList: View {
    @ObservedObject var state: WexSideMenuState

    var body: some View {
        VStack(spacing: 0) {
            Text("Terminals")
                .foregroundStyle(WexTheme.textSecondary)
            Spacer()
        }
    }
}
