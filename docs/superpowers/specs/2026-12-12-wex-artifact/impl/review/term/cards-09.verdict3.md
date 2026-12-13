PASS

f7e7675ac fixes round 2's regression exactly as asked:
- `Metrics.apply` moves `cursor_width` by the same signed amount when `cell_width` changes (integer diff, saturating via addFloatToInt). With no `adjust-cursor-width` the cursor fills the cell for any `adjust-cell-width`, and the wex 1pt gap stays. Metrics built without calc (cursor_width = 0) still take the "fill the cell" path in `cursorWidth()`.
- The two new tests cover the regression case (16 → 18, cursor 18) and the wex value (-12.5% of 16 → 14). Filter run reported 81/81.
- With 461429fe8 and 44085286a the cursor is 7 × 14pt, 1pt in from the cell's left, centered vertically (index.html:140), and bar and underline cursors are untouched.
- Follow-ups for the final note, not blockers: the unfocused #8C8496 1px outline (index.html:141) is still drawn in the cursor color. The owner's `adjust-cell-height = 30%` makes Classic block cursors font-height, as upstream documents.
