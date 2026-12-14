# r2-edge-05 ready (round 1)
- Commit: a04309013
- Decision: Wrap the title only. (Back and New agent stay on one line.)
- Change: the zone page's h2 drops lineLimit(1). SwiftUI sets a 17pt bold line 20 tall; CSS's is 17 × 1.35 = 22.95, so lineSpacing 2.95 plus 1.475 above and below (replacing minHeight 22.95). The square stays centered on the title block, as .zh's align-items:center.
- Artifact: .zh h2{font-size:17px;flex:1} at 1.35 line height (index.html:10, 100).
- Measured (impl/shots/list/r2-edge-05-measure.swift): one line 23pt tall (22.95), two lines 46pt (45.9). In the copy, the wex page's text rows are pixel-identical to before at 2x (title, branch, folder, brief, headings), so a one-line title didn't move.
- Not verified on screen: no fixture zone has a name long enough to wrap.
