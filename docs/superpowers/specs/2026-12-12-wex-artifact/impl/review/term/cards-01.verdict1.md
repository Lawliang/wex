PASS

Commit 99405eb4a matches the decision ("bottom-anchor short output") and index.html:135 (`.out{justify-content:flex-end}`):
- `WexBottomPin` computes empty rows below both the last non-whitespace viewport line (block selection so wrapped lines count as their rows) and the cursor row, using `cell_height_px / backingScaleFactor` which stays exact at any canvas zoom since `canvasSetSize()` renders at 100% pixels.
- `SurfaceScrollView.lowered` shifts `surfaceView` down without resizing the grid, clips the bottom, fills the top gap with the terminal background, and forwards clicks in the gap to `surfaceView`.
- Verified in `cards-01-after.png` and `term-01fg.png`: short output and post-`clear` prompts sit cleanly at the bottom with seamless terminal background above, while full output (`seq 100`) sits flush at the top with zero offset, and scrolled-back panes return 0.
