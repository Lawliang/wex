PASS

`a04309013`: the zone page's h2 drops `lineLimit(1)`, so a long name wraps; Back and New agent keep their one-line layouts, as "wrap the title only" says. Line height: `.lineSpacing(2.95)` plus `.padding(.vertical, 1.475)` on SwiftUI's ~20pt 17pt-bold line gives about 23pt a line (CSS: 17 × 1.35 = 22.95, index.html:6, 100); the implementer's measure (shots/list/r2-edge-05-measure.swift) shows 23 / 46 for one / two lines. The HStack's default centre alignment keeps the 12pt square centred on the title block, as `.zh{align-items:center}`. A one-line title is unchanged at 2x.
