# side-01 ready (round 1)
- Commit: 8540c77b7
- Decision: Match the artifact: list only each card's main pane(s), not helpers.
- Change: WexMenuModel builds each card's rows from `WexSnapshot.mainPanes(of:)`: the split tree's panes minus the helpers stacked on it (a pane whose spawn parent is in the same card, the same test OrcaStack.rows uses). Splits the owner made still list every pane. Since the snapshot feeds the counts, search and minimap, the wex total pill counts main panes only.
  Follow-ons in WexTerminalList (needed so nothing points at a row that no longer exists): a focused helper selects its card's main row; ⌃⌘J picks only among listed panes.
- Artifact: index.html:311 `allPanes=()=>cards.flatMap(c=>c.panes...)` (helpers live in `c.tabs`, line 246, never in panes); counts at :686.
- Before crops: scratchpad/diff/side/side-01-artifact.png, side-01-app.png
- After: impl/shots/list/side-01-after.png (fixture has a split card, c3, which still lists both panes; wex total 5).
- Not verified: the fixture has no helper stack, so the helper-hidden case is checked in code only.
