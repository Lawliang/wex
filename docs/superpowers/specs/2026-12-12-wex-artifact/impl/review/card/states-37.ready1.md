# states-37 ready (round 1)

- Commit: 0aa06eac2 (the cards-16 commit; no separate change was needed)
- Decision: Match the 4px.
- What happened: the gap came from the pin's rule sitting low, not the task view. cards-16 raised the rule 1.5pt in the
  Lostty window style and left the task view's top (TurnPin.overlap) where it was, so the gap now matches.
- Measured (2x shots at 60%, rows from the first pane row under the header hairline):
  | | rule row | task view top | rule to view |
  |---|---|---|---|
  | artifact `SPEC/shots/a11-taskview.png` (pane top y=66) | 50 | 60 | 10px |
  | app now, c2 with "swift build -c release" open (pane top 234) | 50 | 60 | 10px |
  The app before had the rule at 52 (cards-16 measurement), so 8px.
- Artifact: `.pin` padding-bottom 4px, `.pr` 8px high, `.pin .pa+.pr{margin-top:6px}` (index.html:184); `.tview` follows the pin.
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/states/states-37-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/states/states-37-app.png
- After: `SPEC/impl/shots/card/states-37-after.png` (top: artifact a11 rows 40-200; bottom: app c2 rows 208-368, same scale).
