# r2-gemini-13 ready (round 1)

- Commit: 67271da40
- Decision: Match the artifact: stop the smoke 1pt above the hairline.
- Change (OrcaStack.swift, head()): `.padding(.bottom, 1)` after `.orcaSmoke(...)` and before the hairline overlay. The
  header row stays 54pt; the smoke's GeometryReader now gets the 53pt above the hairline, so its 1.5pt rail
  (`height - 1.5`, OrcaSmoke.swift:758-760) ends on the hairline's top edge instead of half under it. Side effect, also as
  wex: the header's words and chips are centered in those 53pt (0.5pt higher than before), as `.ch`'s content box is
  53px above its 1px border-bottom with `align-items:center`.
- Artifact: `.ch{height:var(--card-header);border-bottom:1px solid var(--bar-hairline)}` (index.html:121), the smoke canvas
  fills the content box; rail `fillRect(..., S.height-1.5, ..., 1.5)` (index.html:377).
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-13-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-13-app.png
- Not verified on screen: smoke only animates while the window is visible (OrcaSmokeNSView.clockTick checks occlusion),
  and every test copy sits fully under the owner's full-screen Lostty right now; bringing it to the front would take
  focus from the owner. Built; read in code.
