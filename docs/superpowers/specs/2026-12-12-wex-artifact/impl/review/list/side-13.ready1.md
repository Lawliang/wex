# side-13 ready (round 1)
- Commit: 3a765cf39
- Decision: Match the item heights; keep user recipes.
- Change: the blurb's line spacing: SwiftUI lays an 11pt line ~14.2pt tall, so lineSpacing 1.75 + 0.875 top/bottom made each blurb line ~1pt taller than CSS's 14.85. Now lineSpacing 0.7 + 0.3 top/bottom. User recipes still listed (AgentRecipe.all()).
- Artifact: .menu button padding 7px 9px, font 13px/1.35, small 11px (index.html:10, 105-107).
- Measured at 2x, menu top border to bottom border: artifact 326px, before 334px (4pt taller), after 325px. Item pitch Coordinator→Worker 122 (art 122), Worker→Verifier 92 (art 92), name→blurb 34 (art 34), blurb line pitch 31 (art 31).
- Before crops: scratchpad/diff/side/side-13-artifact.png, side-13-app.png
- After: impl/shots/list/side-13-after.png (same region).
