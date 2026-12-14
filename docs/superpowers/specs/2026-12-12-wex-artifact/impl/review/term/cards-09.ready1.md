# cards-09 ready (round 1)

- Commit: 461429fe8 (engine change: src/font/sprite/draw/special.zig; macos/engine.sh run, Debug engine rebuilt)
- Decision: Match: shorten it with Ghostty's adjust-cursor-height (and width)
- Artifact: index.html:140 `.cur{width:7px;height:14px;...;vertical-align:-3px}`, :141 unfocused `box-shadow:inset 0 0 0 1px #8C8496`

## What changed
- Ghostty 1.3.1 computes `adjust-cursor-height` (Metrics.cursor_height) but never drew with it: the block and hollow
  cursor sprites always filled the whole cell. `cursor_rect` and `cursor_hollow_rect` now draw `cursor_height`
  (at most the cell), centered vertically. The only way: no config reaches the sprite.
- wex style base config: `adjust-cursor-height = -18%`. The base is the font's line (34px at 2x, before
  adjust-cell-height's +17%), so 34 x 0.82 = 28px = 14pt (14px at 1x too). Centered in the 20pt row: 3pt above and
  below; the artifact's sits at 3.7 / 2.3 (baseline-aligned), under 1pt off.

## Measured (60% zoom, test copy, same pane)
- Before: cursor 24px tall = full 20pt cell. After: 17px = 14pt x 0.6 x 2 (artifact at 60%: 16.8px).

## Shots
- Before: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-09-artifact.png,
  /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-09-app.png
- After: SPEC/impl/shots/term/cards-09-after.png (left: before, right: after; c3's unfocused hollow cursor, 4x)

## Not done / not verified
- Width: Ghostty has no cursor-width option; the block stays the cell's 8pt (artifact 7pt). Adding one means a new
  engine config key (Config.zig, Metrics, SharedGridSet): I left it out to keep the engine diff to the fix above. Say
  if it's wanted.
- Unfocused color (#8C8496 outline in the artifact, Ghostty uses the cursor color) is outside this decision.
- The focused (solid) cursor isn't in my shots: the test window never becomes key (owner's app in front). Same sprite
  code path, same height.
- Core effect: with adjust-cell-height and no adjust-cursor-height, the block cursor is now the font's line height
  rather than the stretched cell (Classic style is unchanged unless the user sets adjust-cell-height).
