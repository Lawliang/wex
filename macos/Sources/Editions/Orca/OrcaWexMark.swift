#if os(macOS)
import SwiftUI

/// Wex's mark: a monolith W.
struct OrcaWexMark: View {
    let size: CGFloat

    var body: some View {
        Mark()
            .fill(Color(red: 0.957, green: 0.945, blue: 0.965))
            .frame(width: size, height: size)
            .accessibilityLabel("Wex")
    }

    /// The W on a 64-unit square.
    private struct Mark: Shape {
        func path(in rect: CGRect) -> Path {
            let scale = rect.width / 64
            func p(_ x: CGFloat, _ y: CGFloat) -> CGPoint { CGPoint(x: rect.minX + x * scale, y: rect.minY + y * scale) }
            var path = Path()
            path.move(to: p(8.00, 15.00))
            path.addQuadCurve(to: p(11.00, 12.00), control: p(8, 12))
            path.addLine(to: p(17.00, 12.00))
            path.addQuadCurve(to: p(20.00, 15.00), control: p(20, 12))
            path.addLine(to: p(20.00, 40.00))
            path.addQuadCurve(to: p(22.00, 42.00), control: p(20, 42))
            path.addLine(to: p(24.00, 42.00))
            path.addQuadCurve(to: p(26.00, 40.00), control: p(26, 42))
            path.addLine(to: p(26.00, 25.00))
            path.addQuadCurve(to: p(29.00, 22.00), control: p(26, 22))
            path.addLine(to: p(35.00, 22.00))
            path.addQuadCurve(to: p(38.00, 25.00), control: p(38, 22))
            path.addLine(to: p(38.00, 40.00))
            path.addQuadCurve(to: p(40.00, 42.00), control: p(38, 42))
            path.addLine(to: p(42.00, 42.00))
            path.addQuadCurve(to: p(44.00, 40.00), control: p(44, 42))
            path.addLine(to: p(44.00, 15.00))
            path.addQuadCurve(to: p(47.00, 12.00), control: p(44, 12))
            path.addLine(to: p(53.00, 12.00))
            path.addQuadCurve(to: p(56.00, 15.00), control: p(56, 12))
            path.addLine(to: p(56.00, 46.00))
            path.addQuadCurve(to: p(48.00, 54.00), control: p(56, 54))
            path.addLine(to: p(16.00, 54.00))
            path.addQuadCurve(to: p(8.00, 46.00), control: p(8, 54))
            path.closeSubpath()
            return path
        }
    }
}

/// A lone shell's top bar: Wex's mark while its new-terminal question is
/// up (nothing runs there yet), the shell's icon after.
struct OrcaNewTerminalMark: View {
    @ObservedObject var sidebar: ExtensionSidebarModel
    let ink: Color

    var body: some View {
        if sidebar.newWindowPrompt != nil {
            OrcaWexMark(size: 20)
        } else {
            TerminalLogo(agent: nil, size: 20, ink: ink)
        }
    }
}
#endif
