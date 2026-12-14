# r2-gemini-07 round 1
- Commit: df79c8949
- Decision: Match the artifact: draw the placeholder as an overlay Text in #A39CAA.
- Change (WexSearch.swift): the TextField has no prompt; a Text "Search or ask" in WexTheme.textSecondary (#A39CAA) sits under it in a leading ZStack while the query is empty (no hit testing, hidden from AX; the field keeps its AX label).
- Artifact: .aq input::placeholder{color:var(--t2);opacity:1}, --t2 #A39CAA (index.html:33, 9).
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-07-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-07-app.png
- After: SPEC/impl/shots/top/r2-gemini-07-after.png
- Measured (2x px): brightest placeholder pixel before (142,142,143) #8E8E8F, after (159,153,166), antialiased #A39CAA (the magnifier's tone). Position: first ink x 87 before and after; glyph rows 23..41 px below the field's top edge, the same as the artifact's (before: 22..41).
