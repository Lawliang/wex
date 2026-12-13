# states-29 ready (round 1)

- Commit: e341e29b1
- Decision: Match the artifact: tint wins.
- Change (PaneTaskRows.swift, Core): the row background is one function. Open row: #24212A as before. In the Lostty
  window style a maybe-stuck row keeps `quiet` (#E6C784) at .07 under the pointer instead of the #1C1A21 hover gray.
  Other window styles keep hover over tint as before.
- Artifact: `.trow:hover{background:#1C1A21}` (index.html:190) then `.trow.stuck{background:rgba(230,199,132,.07)}`
  (index.html:191), same specificity, later wins. (`.trow.open` also comes before `.stuck` in the CSS; the decision covers
  hover only, so the open row keeps its open shade.)
- Before crops: none (behavior).
- Not verified on screen: needs a real pointer hover (owner is using this Mac). Built; read in code.
