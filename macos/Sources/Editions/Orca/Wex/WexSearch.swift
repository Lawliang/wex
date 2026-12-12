import SwiftUI

/// "Search or ask": a 32pt box that opens the search panel.
struct WexSearchBox: View {
    @ObservedObject var state: WexSideMenuState

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass").font(.system(size: 12, weight: .medium))
            Text("Search or ask")
            Spacer(minLength: 0)
        }
        .font(.system(size: 13))
        .foregroundStyle(WexTheme.textSecondary)
        .padding(.horizontal, 10)
        .frame(height: 32)
        .background(RoundedRectangle(cornerRadius: 8).fill(WexTheme.background))
        .overlay(RoundedRectangle(cornerRadius: 8).stroke(WexTheme.hairline, lineWidth: 1))
    }
}
