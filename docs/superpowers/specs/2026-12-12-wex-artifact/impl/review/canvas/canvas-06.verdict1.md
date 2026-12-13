PASS

Commit `5658be870` deletes `CanvasTitleAccessory.swift`, removes `OrcaJumpCount` from `CanvasAttentionViews.swift`, and removes `installTitleAccessory()` and its call in `CanvasController.swift` while keeping `jump()` intact for `⌃⌘J`. The after screenshot (`canvas-06-after.png`) matches `canvas-06-artifact.png` and `index.html:213-215`: the right side of the title bar is completely empty.
