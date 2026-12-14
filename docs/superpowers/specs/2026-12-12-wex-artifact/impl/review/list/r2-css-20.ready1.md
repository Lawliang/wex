# r2-css-20 ready (round 1)
- Commit: 7075fcebc
- Decision: Match the artifact.
- Change: WexListModel has `keyFocused` (the row key the keyboard is on), set by WexRowChrome when focus arrives by a key press and cleared when it leaves. `ruled(_:after:)` now hides the hairline when either neighbour is hovered, lit or keyboard-focused, so the hairline under a focused row goes too. The row's own overlay check (`rule && !(focused && keyboard)`) is now just `rule`, since ruled() covers it.
- Artifact: .row:focus-visible::before, .row:focus-visible+.row::before{opacity:0} (index.html:87).
- Not verified on screen: keyboard focus needs key presses into the copy, which I can't send (owner's Mac). Checked in code; built.
