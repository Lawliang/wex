# Area B (Canvas & Cards) — Round 2 Findings

Compared all 10 Round 2 sRGB shots (`shots/B-r2-a01-initial.png`, `a05-nofocus.png`, `a10-card-c1..c7.png`, `a11-taskview.png`, artifact LEFT, app RIGHT, 2x sRGB) against `index.html` CSS/JS and `verdicts-B-r1.md`.

## Round 1 verification
- **B-01 (card heights)**: Verified fixed — all 7 cards match to the exact pixel (`c1` 760.0pt, `c2` 700.0pt, `c3` 560.0pt, `c4` 560.0pt, `c5` 760.0pt, `c6` 640.0pt, `c7` 480.0pt; 0.0pt diff). No overlaps with cards or sub-zones below.
- **B-03 (split divider)**: Verified fixed — `c3` vertical divider is now `#26222C` (`--bar-hairline`), cleanly separating left and right panes.
- **B-05 (header smoke)**: Verified fixed — card header smoke glyphs now match the artifact's `9px` monospace screen-size scale and have a crisp bottom rail above `#26222C`.
- **B-09 (`wex › Canvas` sub-zone label)**: Verified fixed — now clearly visible above `Canvas` with lighter-tint square (`#AFCBFA` vs `#ADCBFA`) and `wex › Canvas` label.
- **Now line wording**: Verified fixed — `c1` now reads `Edit index.html`.
- **Verdicts agreement**: No disagreements with `verdicts-B-r1.md`. In the sRGB Round 2 shots, `B-06` zone borders match (`wex` `#4C8DF6` = `#4C8DF6`, `Berry` `#3EB27F` vs `#3FB27F`, `Canvas` `#335A9B` vs `#335B9B`) and `B-07` card header background matches (`#17151C` vs `#17151B`, 1 level).

## Remaining / unverified items
- **B-02 (active ring on initial focus and empty-canvas tap)** — Still unverified in Round 2 shots because clicks were posted by pid (`shots-B-r2.done`). Visually, `a05-nofocus.png` no longer shows a stray focus ring on `c5`, and `c1` has no focus ring in `a01-initial.png` due to synthetic clicks not focusing the card. Recommend verifying with a real click (or code check) before signing off `B-final.md`.

## New findings
None. Every shared visual element across canvas, dot grid, zones, sub-zones, cards, headers, smoke, pins, now lines, split panes, task rows, task view, and bottom bars matches the artifact within 0–1px and 0–1 sRGB level (excluding documented test-data and app-only differences).
