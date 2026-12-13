# r2-css-04 ready (round 1)

- Commit: 809dbe2c0
- Decision: Match the artifact: scale with the zoom, 16pt gap.
- Changed (OrcaBarEdit): the pills panel is placed 8 × zoom under the card's bottom edge and is 67 × zoom tall;
  its content is laid out at world size and scaled by the canvas zoom (`OrcaWorldScale`), so the pills, their
  8pt top padding and their drop-in motion scale with the canvas. Zoom = the card's window size / its own bounds
  (`OrcaBarAnchorView.cardZoom`), re-read on the 50 ms follow timer. The dragged pill stays screen-size (wex's
  `.bghost` is position:fixed, outside the world).
- Artifact: index.html:167 `.bpills{height:67px;padding-top:8px}` in `world`; :552 `top=c.y+e.offsetHeight+8`.
- After: SPEC/impl/shots/bar/r2-css-04-after.png (60% zoom, 2x screen): card bottom edge at y 1283, pill top at
  1303-1304 → 20 px = 10 pt ≈ 16 world pt × 0.6; pill 40 px tall = 20 pt ≈ 34 × 0.6.
- Not verified: dragging a scaled pill by hand (no pointer use allowed); hit-testing goes through SwiftUI's
  scaleEffect.
