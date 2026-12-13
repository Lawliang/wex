# r2-gemini-11 round 1
- Commits: ea2ef1fa2 (side-09: the toggle and so the logo 6pt left) and 81115092f (this item)
- Decision: Match the artifact: size the plate to the logo shown.
- Change (WexCanvasContent.swift): WexChrome.plateWidth(block:) = logoX 124 + the shown logo's width (tile 17pt high, block 13pt) + padding 8 + the 1pt border (CSS puts the border outside the padding; the old width drew it inside). WexChrome reads WexLogoBlock (@AppStorage) so the plate follows a tap on the logo; the hit-test rect reads the same default.
- Artifact: .chrome padding 0 8 0 14, border-right 1, flex (index.html:14); .cbrand margin-left 4 (index.html:15); block logo height 13, viewBox -1 11 138 44 (index.html:333). DOM (from the window's inner edge): tile logo 124..183.42, plate right 192.42; block logo 124..164.77, plate right 173.77.
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-11-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-11-app.png
- After: SPEC/impl/shots/top/r2-gemini-11-after-tile.png, SPEC/impl/shots/top/r2-gemini-11-after-block.png (artifact block ref: SPEC/impl/shots/top/r2-gemini-11-artifact-block.png)
- Measured (2x px): tile: logo ink 249..364 = 124.5..182pt (artifact 124.5..182), plate border at 383-384 = 192pt (artifact 192.42 outer). Block: plate border at 346-347 = 173.5pt (artifact 173.77 outer); before it stayed tile-wide.
