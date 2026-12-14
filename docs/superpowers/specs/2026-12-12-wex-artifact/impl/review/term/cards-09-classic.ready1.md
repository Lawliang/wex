# cards-09-classic ready (round 1)

- Commit: e553297e9 (engine: src/font/Metrics.zig, src/font/sprite/draw/special.zig). macos/engine.sh (Debug) run, app built
  through the lock.
- Decision (owner, via coordinator): Classic windows keep their cursor exactly as before. The cursor changes only when
  adjust-cursor-height or adjust-cursor-width is set; a config with only adjust-cell-height (owner's Classic: 30%) draws
  the full stretched cell.

## What changed
- Height: new `Metrics.cursor_height_set` (true only when the modifier set has `.cursor_height`), and
  `Metrics.blockCursorHeight(cell)`: the whole cell unless set, then `cursor_height` (at most the cell). The cursor
  sprites (cursor_rect, cursor_hollow_rect) use it. The field is last in Metrics because `Key` is built from the
  number fields before it. Upstream's cell-height tests (cursor_height stays 100) are untouched.
- Width already met this: with no adjust-cursor-width, cursor_width equals the cell width (f7e7675ac moves it with
  adjust-cell-width), so the cursor fills the cell.
- wex config unchanged (adjust-cursor-height = -18%, adjust-cursor-width = -12.5%).

## Tests (zig build test -Dtest-filter="Metrics:": 83/83 pass)
- "adjust-cell-height alone keeps the cursor the whole cell": 34px cell, +30% -> cell 44, cursor 44.
- "adjust-cursor-height sets the cursor under a taller cell": +17% and -18% -> cell 40, cursor 28 (wex's 14pt).
- Round 3's width tests still pass.

## Checked in the app (60% zoom, same pane)
- Classic with adjust-cell-height = 30% (test home's config): hollow cursor 27px tall and 10px wide, the full row
  pitch (~26.4px) and full cell: as before my commits.
- wex: unchanged, 17px tall (14pt) x 9px, x 1240..1248.
- Shot: SPEC/impl/shots/term/cards-09-classic-after.png (left: Classic + 30%, right: wex).
- Same caveat as before: the test window is behind the owner's app; a temporary local draw-while-hidden line was used
  for the shots, not committed, removed.
