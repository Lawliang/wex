# cards-16 ready (round 1)

- Commit: 0aa06eac2
- Decision: Match: raise 2pt.
- Change (TurnPin.swift, Core): in the Lostty window style only (`LosttyWindowStyle.isMockup`), the Task words and the
  pin's rule in the terminal margin move up by `mockupRaise` = 1.5pt. Other styles keep `top + 1` exactly as before.
- Why 1.5 and not 2: measured, not guessed. In 2x shots at 60% (1pt = 1.2px) against `SPEC/shots/a01-initial.png` card c2,
  rows measured from the first pane row under the header hairline:
  | | text first row | text big-ink row | rule row |
  |---|---|---|---|
  | artifact (a01, pane top y=304) | 19 | 22 | 50 |
  | app before (pane top 226) | 21 | 24 | 52 |
  | app raised 2pt (tried) | 18 | 21 | 49.5 |
  | app now, raised 1.5pt (pane top 234) | 20 (faint 19) | 22 | 50 |
  The gap was 2px at 60% = 1.67pt; 2pt overshot by a pixel, 1.5pt lands on every row.
- Artifact: `.pin` padding 12px 14px 4px, line-height 20px, `.pr` height 8px, `.pin .pa+.pr{margin-top:6px}` (index.html:184).
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-16-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-16-app.png
- After: `SPEC/impl/shots/card/cards-16-after.png` (top: artifact a01 c2 pin, rows 290-370; bottom: app c2 pin, rows 220-300,
  same 80px band offset by the header's place; x differs because the test window is narrower), and `cards-16-after-app.png` (app only).
- Note for states-37: raising the rule leaves the task view's top where it was, so the rule-to-task-view gap grows by the
  same 1.5pt (states-37 asks for that gap to grow); that item is checked on its own.
