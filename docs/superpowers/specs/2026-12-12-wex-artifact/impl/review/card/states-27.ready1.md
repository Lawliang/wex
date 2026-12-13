# states-27 ready (round 1)

- Commit: 827b9aeb0
- Decision: Match the artifact: no fade.
- Change (Core, Lostty window style only): PaneTaskOverlay's transition is `.identity` instead of `.opacity`
  (PaneTaskStrip.swift), and ExtensionSidebarLayout's `.animation(..., value: model.openTaskID)` is nil, so opening or
  closing a task swaps the view in one frame. Other window styles keep the 0.15 s ease-out fade.
- Artifact: `.tview` has no transition (index.html:200); `fillCard` re-renders the card with the view in or out (index.html:650).
- Before crops: none (behavior).
- Checked: built; in the test copy a task row opened by AX press (c2 "swift build -c release") shows its view
  (`SPEC/impl/shots/card/states-37-after.png`, bottom half). A still shot can't show the absence of a 150 ms fade; the
  change is read in code.
