# side-11 ready (round 1), list and zone-page part
- Commit: 9bc226b54
- Decision: Match: add the accent ring to each. (Search box and toggle are the top lane's. The 'No zone' header's focus is r2-edge-19, its own commit.)
- Change: a new WexKeyFocus modifier (WexListRows.swift): .focusable(), Enter/Space press, and while the keyboard (not a click) put focus there, a 2pt accent ring just outside the element (CSS outline, offset 0, radius + 2). Applied to: Zone/Status buttons (radius 6), the fold chevron (square, .fold has no radius), › (radius 5; it also shows while focused, in headers and sub-zone rows, as .more:focus-visible{opacity:1} and .zgh:focus-within), ‹ back (radius 6). New agent gets no ring: it lights (accent border and text) on keyboard focus, as .newbtn:focus-visible.
- Artifact: .zgh/.row focus (:63,:61 already done), .fold:focus-visible (:64), .grpby button:focus-visible (:79), .more:focus-visible opacity (:90), .newbtn:focus-visible (:104). .back has no rule, so the browser's default ring; the decision says add the accent ring, so it gets the same 2pt accent ring.
- Before crops: scratchpad/diff/side/side-11-artifact.png, side-11-app.png
- After: impl/shots/list/side-11-after.png (zone page by mouse/AX: no stray rings).
- Not verified on screen: the rings show only for keyboard focus, and I can't type into the copy (owner's Mac, no keystrokes). Checked in code; same pattern the rows already use.
