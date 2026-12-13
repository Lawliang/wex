PASS

Commit `e341e29b1` extracts `PaneTaskRow.background(stuck:)` so that in `LosttyWindowStyle.isMockup`, a maybe-stuck row returns `look.quiet.opacity(0.07)` (`rgba(230,199,132,.07)`) ahead of the hover gray (`#1C1A21`), matching `.trow.stuck` winning over `.trow:hover` in `index.html:190-191`. Open-row shading and non-mockup styles remain unchanged.
