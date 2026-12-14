import SwiftUI

/// The wex logo at a given height: the tile logo, or the block WEX once tapped (remembered).
struct WexLogoView: View {
    var height: CGFloat = 17
    @AppStorage("WexLogoBlock") private var block = false

    var body: some View {
        let box = block ? WexLogoArt.blockBox : WexLogoArt.tileBox
        // The block logo shows at 13pt, as the artifact sets it.
        let h = block ? 13 : height
        // A button, as the artifact's role="button": a click, Return or Space switches it.
        Button { block.toggle() } label: {
            art(box: box)
                .frame(width: h * box.width / box.height, height: h)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .backport.pointerStyle(.link)
        // Tab reaches it (the artifact's tabIndex 0): the accent ring, square as the logo's box.
        .modifier(WexKeyFocus(radius: 0) { block.toggle() })
        .help(block ? "wex, block logo · tap for the tile logo" : "wex · tap for the block logo")
        .accessibilityLabel("wex")
        .accessibilityIdentifier("wexLogo")
    }

    private func art(box: CGRect) -> some View {
        Canvas { ctx, size in
            let s = size.height / box.height
            ctx.translateBy(x: -box.minX * s, y: -box.minY * s)
            ctx.scaleBy(x: s, y: s)
            if block {
                ctx.fill(SVGPath.parse(WexLogoArt.block), with: .color(Color(losttyHex: 0xF4F1F6)))
            } else {
                for (index, (fill, d)) in WexLogoArt.tile.enumerated() {
                    let path = SVGPath.parse(d)
                    ctx.fill(path, with: .color(Color(losttyHex: fill)))
                    // The tile: the icon's sheen from the top and its light rim, so it holds on the dark menu.
                    if index == 0 {
                        ctx.fill(path, with: .linearGradient(
                            Gradient(colors: [.white.opacity(0.10), .white.opacity(0)]),
                            startPoint: CGPoint(x: 0, y: 1), endPoint: CGPoint(x: 0, y: 22)))
                        ctx.stroke(path, with: .color(.white.opacity(0.16)), lineWidth: 1 / s)
                    }
                }
            }
        }
    }
}

/// Absolute SVG path data (M L H V C Q Z, with implicit repeats) as a SwiftUI Path.
enum SVGPath {
    private static var cache: [String: Path] = [:]

    static func parse(_ d: String) -> Path {
        if let hit = cache[d] { return hit }
        var path = Path()
        var nums: [CGFloat] = []
        var cmd: Character = "M"
        var cur = CGPoint.zero
        func flush() {
            var i = 0
            func take(_ n: Int) -> [CGFloat]? {
                guard i + n <= nums.count else { return nil }
                defer { i += n }
                return Array(nums[i..<i + n])
            }
            var c = cmd
            while i < nums.count {
                switch c {
                case "M":
                    guard let v = take(2) else { return }
                    cur = CGPoint(x: v[0], y: v[1]); path.move(to: cur); c = "L"
                case "L":
                    guard let v = take(2) else { return }
                    cur = CGPoint(x: v[0], y: v[1]); path.addLine(to: cur)
                case "H":
                    guard let v = take(1) else { return }
                    cur.x = v[0]; path.addLine(to: cur)
                case "V":
                    guard let v = take(1) else { return }
                    cur.y = v[0]; path.addLine(to: cur)
                case "Q":
                    guard let v = take(4) else { return }
                    cur = CGPoint(x: v[2], y: v[3])
                    path.addQuadCurve(to: cur, control: CGPoint(x: v[0], y: v[1]))
                case "C":
                    guard let v = take(6) else { return }
                    cur = CGPoint(x: v[4], y: v[5])
                    path.addCurve(to: cur, control1: CGPoint(x: v[0], y: v[1]), control2: CGPoint(x: v[2], y: v[3]))
                default:
                    return
                }
            }
        }
        var token = ""
        func endToken() {
            if let v = Double(token) { nums.append(CGFloat(v)) }
            token = ""
        }
        for ch in d {
            if ch.isLetter {
                endToken(); flush(); nums = []
                if ch == "Z" || ch == "z" { path.closeSubpath(); continue }
                cmd = ch
            } else if ch == " " || ch == "," {
                endToken()
            } else if ch == "-" && !token.isEmpty && token.last != "e" {
                endToken(); token = "-"
            } else {
                token.append(ch)
            }
        }
        endToken(); flush()
        cache[d] = path
        return path
    }
}
