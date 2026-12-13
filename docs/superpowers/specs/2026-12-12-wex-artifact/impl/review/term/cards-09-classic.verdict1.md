PASS

e553297e9 meets the owner's ruling: Classic keeps its cursor exactly as before, and only adjust-cursor-height/-width change it.
- Height: `cursor_height_set` is set only when the modifier set has `.cursor_height`. `blockCursorHeight` returns the whole cell otherwise, so y = (h-h)/2 = 0 and the height is the full cell: the same rect upstream draws. `calc()` builds a new Metrics each time, so the flag can't carry over from an old config.
- Width: with no adjust-cursor-width, `cursor_width` follows `cell_width` (f7e7675ac), so x = 0 and the width is the full cell, as upstream.
- Putting the bool last is correct: `Key` writes `enumFields[i]` by field index and slices `[0..count]`, so a non-number field in the middle would leave a gap. Upstream's cell-height tests are untouched, and the two new tests cover both sides (30% → 44/44; 17% + -18% → 40/28).
- Shot cards-09-classic-after.png: Classic + 30% draws the full stretched hollow cell; wex is still the short 7×14pt box.
