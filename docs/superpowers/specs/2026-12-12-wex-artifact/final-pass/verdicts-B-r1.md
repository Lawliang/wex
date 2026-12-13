# Area B, round 1: verdicts

Held up: **9** of 21 (B-01, B-03, B-05, C-49, C-57, C-58, C-59, C-63, C-64), plus one of my own (now line wording).
All fixed in `lostty: orca: cards keep their size, header smoke keeps screen size, and task rows and bar edits behave as wex's`.

| ID | Holds? (measured) | Kind | Fixed? |
|---|---|---|---|
| B-01 cards grow and overlap | Yes: c1 +132pt, c5 +184pt over their frames | oversight | Yes: card keeps its frame, terminal gives up the room |
| B-02 active ring | Unverified: my clicks were posted by pid and didn't focus a card | — | Re-check in r2 with real clicks |
| B-03 split divider | Yes: `#0C0B0E` vs `#26222C` (sRGB) | oversight | Yes: `split-divider-color = #26222C` |
| B-04 task order | No: same rule both sides (failed, stuck, newest); my fake started swift test first | test data | — |
| B-05 header smoke small | Yes: 7px column pitch vs 12px @2x (artifact draws at screen size) | oversight | Yes: header smoke lays out at screen size |
| B-06 zone colours | No: in sRGB wex `#4C8DF6` = `#4C8DF6`, Berry 1 level | shot profile (P3) | shots now sRGB |
| B-07 header colour | No: `#17151C` vs `#17151B`, 1 level | — | — |
| B-08 task view rule | No: code is `#2B2831`; a 1pt line at 60% zoom spreads over 2 pixels | platform limit | — |
| B-09 sub-zone label | Was B-01: label shows now | — | via B-01 |
| C-47 click zooms to 100% | Holds as a difference; SwiftUI drops clicks on its controls while zoomed | platform limit | — |
| C-49 smoke under Reduce Motion | Yes: drew a still frame; wex draws none. Also used magnification not shownZoom | oversight | Yes |
| C-53 Prompt wand → Sharpen | App-only feature in the README | owner's rule | — |
| C-55 bar middle not focusable | AppKit has no focusable spacer; Tab order follows controls | platform | — |
| C-57 target breathes .475s | Yes: wex `.95s alternate` | oversight | Yes: .95s each way |
| C-58 drag slop/threshold | Yes: wex ±6pt band, 4pt start | oversight | Yes |
| C-59 "Drag to add" slide | Yes: wex −8pt, `.14s ease` | oversight | Yes |
| C-63 second click on open row | Yes: wex toggles it shut | oversight | Yes |
| C-64 failed row auto-dismissed | Yes: wex keeps it until × | oversight | Yes |
| C-65 strip on helper tab | No in practice: the strip follows the focused pane, and a helper pane has no agent tasks | — | — |
| C-66 toast | Area A (side menu actions) | — | Area A |
| C-67/C-68 | Same | — | — |
| Own: now line "Editing index.html" | Yes: wex and the step lines say "Edit index.html" | oversight | Yes |
