# r2-css-11 round 1
- Commit: 7ba0b74b9
- Decision: Match the artifact: 33pt tall.
- Change (WexToast.swift): the line is 16.875pt (SwiftUI's 15 + 1.875, put below the glyphs, where Chrome's sit), padding 8/15 so the 1pt border sits outside CSS's 7/14 as in the box model (the old 7/14 included it); lineLimit(1) gone, the bubble caps at half the canvas width (CSS's left:50% leaves that much for shrink-to-fit), and lines 2+ get the same 1.875 spacing.
- Artifact: .toast padding 7px 14px, border 1px, font 12.5px, inherits line-height 1.35, top 14, left 50% (index.html:208). DOM, short message: 216.36 x 32.875.
- Before crops: none (behavior). Artifact ref I shot: SPEC/impl/shots/top/r2-css-11-artifact.png
- After: SPEC/impl/shots/top/r2-css-11-after.png (the WE-5 ticket toast, 2x, same text)
- Measured (2x px): box top 28 -> bottom 94 = 66px = 33pt (artifact 32.875); width ~432px (artifact 432.7); glyph top 21px below the box top in both.
- Not verified on screen: a wrapping toast (no app path makes a long one); the artifact's long one wraps at ~half the canvas (648pt wide in a 1288pt canvas).
