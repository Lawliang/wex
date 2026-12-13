# cards-11 ready (round 1)

- Commit: 9d6631aa2
- Decision: Add the three tooltips.
- Change: OrcaStackRows registers tooltip rects (fold button, each helper row, Thread Mode only) on the card header,
  the view that takes the pointer (the rows view and its hosting view return nil from hitTest, so a SwiftUI `.help`
  there would never show). The tooltip text is read at show time: helper row "Show this helper", or "Back to the
  main terminal" for the helper that is shown; fold button "Hide helpers". Rects refresh on layout, row frames,
  fold-button frame and hide/show.
- Artifact: index.html:445 fold `title="Hide helpers"`; index.html:649 `r.title=c.tab===k?'Back to the main terminal':'Show this helper'`.
- One deliberate difference: while the helpers are folded the fold tooltip says "Show helpers" (same as the button's
  existing accessibility label, WexCardParts.swift:171). The artifact keeps "Hide helpers" in both states.
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-11-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-11-app.png
- After shot: none. A tooltip needs a real pointer hover, and the owner is using this Mac (no pointer moves allowed);
  the test fixture also has no stack card yet (fixture lane r2-css-01). Built and read in code only.
