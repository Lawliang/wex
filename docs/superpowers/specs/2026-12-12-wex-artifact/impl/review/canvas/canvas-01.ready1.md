# canvas-01 ready (round 1)

- Commit: 3c32a5bc6
- Decision: Match the artifact: drop the rollup and the folder.
- Change: `CanvasZoneTitle` (CanvasZoneView.swift) no longer adds Orca's `OrcaZoneRollup` (the view is deleted from
  CanvasAttentionViews.swift) and hides the caption (the folder) on a project's label. The sub-zone brief goes in canvas-02.
- Artifact: index.html:274 drawWorld builds `.zl` from the square + (parent name ›) + z.name only; `.zl` CSS index.html:119.
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-01-artifact.png,
  /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-01-app.png
- After: SPEC/impl/shots/canvas/canvas-01-after.png ('■ wex' only; the canvas is at 60% here, so smaller than the before crop).
- Not verified: the test fixture had no agent waiting at the time of the shot, so the rollup's absence is shown by the
  code (the view no longer exists) rather than by a waiting agent. `CanvasAttention.rollups` is still computed (no reader now);
  left in place to keep this change to what was asked.
