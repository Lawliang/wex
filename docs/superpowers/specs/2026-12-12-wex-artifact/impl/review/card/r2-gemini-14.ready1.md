# r2-gemini-14 ready (round 1)

- Commit: d8fe7a671
- Decision: Match the artifact: heavier fine glyphs.
- Change (OrcaSmoke.swift, OrcaSmokeGlyphCache): the fine palette (the zone header's working pill, WexListRows.swift:499,
  `fine: true`) renders its ramp in Menlo 6 (fallback: system mono 6) with font smoothing on
  (`setAllowsFontSmoothing/setShouldSmoothFonts(true)`). Row and header smoke (9pt, not fine) are unchanged. The draw loop
  already matched wex's fine grid (3 x 3.2 steps, boost 1.9).
- Artifact: `ctx.font=(fine?'6px':'9px')+' ui-monospace,Menlo,monospace'` on a dpr-2 canvas (browser text is smoothed),
  `boost=fine?1.9:1` (index.html:361-365); the pill's canvas (index.html:689).
- Measured offline (same 6x8pt box at 2x as renderGlyph, alpha summed per glyph `· . : ; - = + #`):
  | | · | . | : | ; | - | = | + | # | sum |
  |---|---|---|---|---|---|---|---|---|---|
  | before: system mono, no smoothing | 2.3 | 3.7 | 7.4 | 8.2 | 6.2 | 13.0 | 11.5 | 22.8 | 75 |
  | now: Menlo, smoothing | 3.9 | 6.6 | 10.8 | 14.0 | 8.8 | 17.6 | 15.7 | 34.9 | 112 |
  About 1.5x the ink per glyph (the finding measured the app's pills at roughly half wex's deviation from the fill).
  Script: /private/tmp/claude-501/s/928343410144/scratchpad/cardkit/glyph/g.swift
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-14-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-14-app.png
- Not verified on screen: smoke only animates while the window is visible, and every test copy is fully under the
  owner's full-screen Lostty; bringing one to the front would take the owner's focus. Built.
