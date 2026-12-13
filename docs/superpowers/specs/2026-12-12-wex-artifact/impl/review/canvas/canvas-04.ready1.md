# canvas-04 ready (round 1)

- Commit: 83a6bb6ae
- Decision: Keep it, restyle it flat in wex's palette (no glow).
- Change: new `WexFlatPanel` (Orca/Wex/WexFlatPanel.swift): fill #211E26 + 1pt #2C2833 hairline, no glass. The + disc, the
  pill of items, the agents list and the item name bubbles (`CanvasDockLabel`) use it. The + glyph is #F4F1F6, #E5199C under
  the pointer (as wex's `.newbtn:hover`); the white glow shadows on the + and the pill icons are gone; the prism ring
  (`CanvasAddPrism`) is deleted. Size (44pt), position (20pt in), the menu and its ripple on click are kept.
  Side edits: `CanvasAddLitGlass` lost its unused `prism`/`reduceMotion` parameters, so its callers (CanvasDock, CanvasDrop,
  CanvasZoomMeter) drop those arguments; no visual change there.
- Artifact: palette index.html:8 (--r #211E26, --h #2C2833, --t #F4F1F6, --a #E5199C); .newbtn hover index.html:104.
  The artifact has no + button (owner kept it).
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-04-artifact.png,
  /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-04-app.png
- After: SPEC/impl/shots/canvas/canvas-04-after.png (closed), SPEC/impl/shots/canvas/canvas-04-after-open.png (menu open, via AX).
- Not verified: the pink hover glyph (no pointer moves into the owner's screen).
