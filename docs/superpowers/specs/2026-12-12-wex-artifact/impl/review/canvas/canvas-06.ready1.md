# canvas-06 ready (round 1)

- Commit: 5658be870
- Decision: Drop it: the side menu's amber pills and ⌃⌘J cover it.
- Change: CanvasController no longer installs the title bar accessory (`installTitleAccessory` and its call removed);
  `CanvasTitleAccessory.swift` (the Jump button + the focused card's ProjectPill) and `OrcaJumpCount` (the orange count
  badge, CanvasAttentionViews.swift) are deleted. `CanvasController.jump()` stays: ⌃⌘J still jumps.
  Note: CanvasController.swift is the fixture lane's file; my change there only deletes those 9 lines.
- Artifact: the title bar's right side is empty (index.html:213-215 .chrome has the lights, the side menu toggle and the logo);
  ⌃⌘J is only a key in the hint line (index.html:211).
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-06-artifact.png,
  /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-06-app.png
- After: SPEC/impl/shots/canvas/canvas-06-after.png (title bar right side, empty).
- Not verified: ⌃⌘J pressed (no keystrokes into the screen); its menu item and handler are untouched.
