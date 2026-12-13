# canvas-03 ready (round 1)

- Commit: 2960149a8
- Decision: Keep the bubbles, restyle them in wex's palette (#211E26 fill, hairline, no glass).
- Change: NotificationStackView's `glass(in:)` is now wex's flat panel: fill #211E26 (LosttyTheme.surfaceRaised), 1pt
  #2C2833 hairline (LosttyTheme.hairline), no Liquid Glass/material. Used by the bubble, its hover close button and the
  stack's pills. Bubble title #F4F1F6, body/time #A39CAA, primary button #E5199C (was the system accent, red), secondary
  button rgba(244,241,246,.07); icon tiles in wex colors (attention #E0A23A, success #3FB27F, failure #E5484D, update #E5199C).
  TerminalNoticeCard's no-skin fallback is the same flat panel (was .regularMaterial) with a 1pt hairline.
  Size, radius 16, layout and the existing shadow are unchanged.
- Artifact values: palette index.html:8 (--r #211E26, --h #2C2833, --t #F4F1F6, --t2 #A39CAA, --a #E5199C, --warn, --ok, --bad);
  the toast's flat look index.html:208 (.toast background var(--r), 1px solid var(--h)).
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-03-artifact.png,
  /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-03-app.png
- After: SPEC/impl/shots/canvas/canvas-03-after.png ('Claude isn't connected' bubble; sampled fill (32,30,37), edge (43,40,50)).
- Not verified: the 'LT-41 stopped without reporting' bubble itself (needs an agent's silent stop); it is the same view.
