# r2-css-05 ready (round 1)
- Commit: d9ba4cefe
- Decision: Match the artifact: size to the longest line, capped at the button.
- Change: WexRecipeMenu's frame is now `.frame(minWidth: min(190, rect.width), maxWidth: rect.width, alignment: .leading).fixedSize(horizontal: true, vertical: false)` instead of `.frame(width: rect.width)`: SwiftUI's shrink-to-fit (the menu's ideal width, clamped to min/max), CSS's min-width min(190px, 100%-28) / max-width 100%-28 with absolute positioning (index.html:105, left 14 at :716).
- Measured (impl/shots/list/r2-css-05-measure.swift, the same view tree rendered in an NSHostingView): button 412 → menu 283 wide; button 242 → 242 (wraps, as before); button 180 → 180.
- On the ~268 in the lane file: the longest line at 11pt measures 254.2pt in AppKit (NSString.size), and its first wrapped part "Plans, hands out tickets, takes the" measures 179.7pt, which matches the artifact's 2x shot (57→415px = 179pt), so the page draws the same widths: 254 + 18 (item padding) + 10 (menu padding + border) ≈ 283 in both.
- Not verified in the live copy: I couldn't widen its side menu without dragging the grip (no mouse on the owner's Mac); at the default 270 the menu is the button's width, unchanged (impl/shots/list/side-13-after.png).
