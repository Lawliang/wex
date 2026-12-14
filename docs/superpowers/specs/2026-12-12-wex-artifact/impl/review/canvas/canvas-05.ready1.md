# canvas-05 ready (round 1)

- Commits: caa2457b2 (dock), 83a6bb6ae (the dock's name bubbles, shared with the + menu, went flat in canvas-04)
- Decision: Keep it, restyle it flat.
- Change: the shelf uses `WexFlatPanel` (#211E26 + 1pt #2C2833 hairline) instead of the + menu's glass and lit rim; the icons
  are flat squircles of rgba(244,241,246,.07) with a #F4F1F6 glyph (the grey gradients, the light rim and the icon shadows are
  gone); the usage ring's track is the hairline color and its percent #F4F1F6. Mini size, growing when near / D,
  magnifying and dragging off are unchanged.
- Artifact: no dock in the artifact (owner kept it); palette index.html:8; the flat round button style
  `.ch .fold{background:rgba(244,241,246,.07)}` index.html:128.
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-05-artifact.png,
  /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-05-app.png
- After: SPEC/impl/shots/canvas/canvas-05-after.png (the dock at rest, miniature).
- Not verified: the full-size dock (needs the pointer near it or the D key; I don't send input to the screen).
