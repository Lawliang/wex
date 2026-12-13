# cards-09 ready (round 3)

- Commits: 461429fe8 (height), 44085286a (width), f7e7675ac (fix for round 2's FAIL). Engine rebuilt with macos/engine.sh.

## The fix
Your smallest fix: in `Metrics.apply`'s `.cell_width`/`.cell_height` branch, when the tag is `.cell_width`,
`addFloatToInt(&self.cursor_width, new - original)`. A cursor with no `adjust-cursor-width` fills the cell whatever
`adjust-cell-width` is; the wex gap stays 1pt.

## Tests (zig build test -Dtest-filter="Metrics:": 81/81 pass)
- "Metrics: adjust-cell-width alone keeps the cursor the cell's width": 16px cell, +2 → cell 18, cursor 18.
- "Metrics: adjust-cursor-width takes 12.5% off a 16px cell": cursor 14, cell 16.

## Re-checked in the app
Same pane, 60% zoom, after the rebuild: cursor x 1240..1248, 17px tall (unchanged from round 2's after2 shot:
SPEC/impl/shots/term/cards-09-after2.png). The unfocused color stays a follow-up, as you accepted.
