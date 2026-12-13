# canvas-02 ready (round 1)

- Commits: 3c32a5bc6 (rollup gone from every zone label, incl. sub-zones and Berry), b1ad5b1d5 (brief gone)
- Decision: Match the artifact: name only.
- Change: `CanvasZoneTitle` holds only the label now. The caption view (`CanvasZoneCaptionView`), its model
  (`CanvasZoneCaption`, CanvasModel.swift), its two tests (CanvasZoneTests.swift), `CanvasZoneLayer.showCaptions`, the
  Orca-only `CanvasZone.Color.caption` color, `WexCanvas.labelMuted`, and the controller's `updateZoneCaptions()` are removed.
  Note: CanvasController.swift is the fixture lane's file; my change there only deletes `updateZoneCaptions()` and its 3 calls.
- Artifact: index.html:274 `.zl` = square + `${parent.name} › ` + z.name; `.zone.sub .zl{font-size:14px;top:-27px}` index.html:119.
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-02-artifact.png,
  /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-02-app.png
- After: SPEC/impl/shots/canvas/canvas-02-after.png ('■ wex › Canvas' only, canvas at 60%).
- Not verified: zone tests not run (repo rule: full tests only before a merge); the build passes.
