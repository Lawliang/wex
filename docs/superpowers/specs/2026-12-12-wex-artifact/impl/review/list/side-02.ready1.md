# side-02 ready (round 1)
- Commit: 2bdd5bc30
- Decision: Use the card's clock (CanvasAttention.waitingSince) for the row.
- Change: WexMenuModel drops its own first-seen dictionary; each waiting pane's `waitingSince` is now `CanvasAttention.shared.waitingSince(pane.id)`, the same value OrcaStack.waited reads for the card chip (OrcaStack.swift:812-815). `waitedMinutes` returns 1 when there's no date, as the card does (was 0).
- Artifact: row age and card chip both read `p.since` (index.html:666 and the cardHead chip at :442).
- Before crops: scratchpad/diff/side/side-02-artifact.png, side-02-app.png
- Not verified on screen: the fixture has no waiting panes; checked in code (same source, same rounding: max(1, Int(seconds/60))).
