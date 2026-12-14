# side-11-top round 1 (the top lane's part of side-11; the list lane did Zone/Status, chevrons, ›, back, New agent)
- Commit: dbd9ac595
- Decision: Match: add the accent ring to each.
- Change: the list lane's WexKeyFocus (WexListRows.swift) on the closed search box, radius 8 (WexSearch.swift: 2pt accent ring 2pt outside, corners 10, as .sbox's outline; Return/Space open the panel), and on the side menu toggle with lit: (WexCanvasContent.swift: no ring; while the keyboard is on it, it lights as under the pointer: #211E26 fill, #F4F1F6 icon), as the artifact's .tbtn:focus-visible. Both are now Tab stops (focusable); click/AX focus shows nothing (keyboard only, :focus-visible). The logo's ring is r2-gemini-19.
- Artifact: .sbox:focus-visible{outline:2px solid var(--a)} (index.html:29); .tbtn:hover,.tbtn:focus-visible{background:var(--r);color:var(--t);outline:none} (index.html:19).
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/side/side-11-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/side/side-11-app.png
- After: SPEC/impl/shots/top/side-11-top-after.png (the search box focused by AX: no stray ring, as a click would give).
- Checked: AX focus lands on both (AXButton Search or ask / Hide Side Menu focused).
- NOT verified on screen: the ring and the lit toggle, which show only for focus moved by a key; I can't type into the copy (owner's Mac). Same limit as the list lane's rings.
