# cards-09 ready (round 2)

- Commits: 461429fe8 (height, round 1), 44085286a (width). Engine rebuilt with macos/engine.sh.
- Decision: Match: shorten it with Ghostty's adjust-cursor-height (and width)

## Width (the FAIL)
- New engine option `adjust-cursor-width` (Config.zig, Metrics.cursor_width, SharedGridSet), same pattern as
  adjust-cursor-height. `cursor_rect` / `cursor_hollow_rect` draw that width at the cell's right, so the gap is on
  the left: a wide character's cursor loses the same amount. Bar and underline untouched.
- wex base config: `adjust-cursor-width = -12.5%`: 16px x 0.875 = 14px at 2x = 7pt (7px at 1x), covering x 1pt..8pt
  of the 8pt cell, as index.html:140 `.cur{width:7px;...;margin-left:1px}`.
- Measured at 60% zoom, same pane: before x 1239..1248 (10px = 8pt cell), after x 1240..1248 (9px ~ 7pt x 0.6 x 2 =
  8.4); height 17px (14pt). Shot: SPEC/impl/shots/term/cards-09-after2.png (left: before, right: after, 4x).

## Unfocused color and outline: outside this decision
The owner's ruling names the method, "shorten it with adjust-cursor-height (and width)": size only. Ghostty draws the
unfocused hollow cursor in cursor-color with no config for another color, so #8C8496 would need a further engine
option in the renderer. I'm not adding it under this item; it's listed in my final note as a follow-up for the owner.

## Still unverified
- The focused (solid) cursor: the test window never becomes key. Same sprite code path (cursor_rect), same size.
- Note for the owner (from round 1 review): their own config has adjust-cell-height = 30%, so Classic-style
  terminals will now show a font-height block cursor instead of the stretched cell, as Ghostty's docs describe.
