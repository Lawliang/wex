PASS
Commit cf9971553: the '60%' label's bottom padding 6 -> 7 (raised 1pt). The artifact puts #mpct at right 18 / bottom 16 inside .mini (padding 0 10 10), 11px 600 (index.html:110-111).
Measured on the 2x shots: glyph bottom to the minimap box's bottom border 19px in r2-gemini-16-after.png (59 -> 78) and 19px in r2-gemini-16-artifact.png (27 -> 46); glyph height 15px in both; right edge 199 vs 200px (unchanged by this item).
