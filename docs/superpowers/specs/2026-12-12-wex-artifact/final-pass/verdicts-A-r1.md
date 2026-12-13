# Area A, round 1 verdicts (Claude tab A)

Held up when measured: **4 of 6** Gemini A findings (1 oversight, 3 test data), and **15 of 15** findings-C-r1
rows for Area A that claimed a difference (12 oversights, 3 not: test data / owner's rule). Plus 3 found by
this tab while checking fixes. All oversights fixed; commits below.

## Gemini A (findings-A-r1.md)

| id | holds? (measured) | kind | fixed? |
|---|---|---|---|
| A-r1-01 logo block | **No.** My driver pressed a label that doesn't exist ("wex \| wexLogo"), so no tap happened. Pressing `wexLogo`: pref WexLogoBlock 0→1, AX frame 59×17 → 41×13, shot shows the block WEX. | test procedure | n/a (r2 shoots it right) |
| A-r1-02 minimap focus outline on zsh ~ | Yes in the shot. Cause: the fixture restores focus on the last card (zsh ~); the artifact starts with c1 focused. The outline follows the focused card correctly. | test data | r2 focuses c1 first |
| A-r1-03 view box clipped at top | Yes in the shot. Cause: my driver selected "side menu" by its row, which pans to c1; the artifact's a02 is the untouched start view. | test data | r2 selects c1 by clicking its card |
| A-r1-04 3rd suggestion | Yes: "What’s blocked?" vs "How does sleep work?". The artifact's third question is about its sample data (Berry: "How do deletes sync?"). | test data | kept |
| A-r1-05 ticket key pill width | **No.** LT-39 pill spans the same 2x pixels in both halves (left edge 12, right edge ~99 in a 240px crop). | — | n/a |
| A-r1-06 New agent button | Yes: 78px vs 80px tall at 2x (39pt vs 40pt); dashes 6px on/4px off vs 5/5 (3/2pt vs 2.5/2.5). | oversight | yes: line 21pt, dash [3, 2] |

## findings-C-r1 rows for Area A

| id | holds? | kind | fixed? |
|---|---|---|---|
| C-03 hide/show curve | Yes: `.easeInEaseOut` vs CSS `ease`. The reduce-motion half doesn't hold: the artifact's reduced-motion rule leaves `.side`'s transition on. | oversight | yes: `controlPoints(0.25, 0.1, 0.25, 1)` |
| C-04 plate/logo curve | Yes: `.easeInOut(0.2)` vs `ease .2s`. | oversight | yes |
| C-11 auto-scope to zone page | Yes: `open()` never read the page. | oversight | yes: scope follows the page until picked |
| C-13 dropdown curve, reduced motion | Yes: opacity `.easeInOut` vs `ease`; grow ignored Reduce Motion (artifact: `.ask{transition:none}`). Dropdown keeps its transition, as the artifact's `.ad`. | oversight | yes |
| C-18 result click: row + flash | Yes: only panned. | oversight | yes: selects and reveals the row, pans, flashes |
| C-20 3rd suggestion | Yes (same as A-r1-04). | test data | kept |
| C-25 zone header keyboard | Yes: not focusable. | oversight | yes: focusable, Return/Space pan, 2pt accent ring, › shows on keyboard focus |
| C-26 zone flash | Yes: none. | oversight | yes: 4pt ring outside the zone at 50% (measured 2.4pt at 60%, sRGB 121,119,126 over the canvas) |
| C-29 folds remembered | Yes: app remembers folds, artifact doesn't. | owner's rule (app-only memory kept) | kept |
| C-32 ticket with no terminal | Yes: did nothing. | oversight | yes: toast "LT-43 opens in the tickets panel" (verified on screen) |
| C-34 agent menu Esc/outside click | Yes. | oversight | yes: Esc closes it, a click off the zone page closes it, a click on the button keeps it open (as the artifact re-opens it) |
| C-35 new agent placement, flash, toast | Yes: card dropped in the zone's middle, no flash/toast. Card size 740×700 vs 420×300 is the canvas slice's decision (inventory C7). | oversight (size: owner's rule) | yes: first free spot on a 40pt grid, else the zone grows down and pushes zones and cards below; card flash + toast "Worker started in wex" |
| C-36 ⌃⌘J closes search | Yes. | oversight | yes |
| C-66 toast | Yes: none (its two uses are Area A's). | oversight | yes: WexToast, 14pt from the canvas top, #211E26, hairline, radius 18, 12.5pt, .2s fade, 2.2s |

## Found by this tab

| what | measured | kind | fixed? |
|---|---|---|---|
| Row-click pane flash ring | 2 screen pt at any zoom; the artifact's is 2pt of the zoomed world (1.2pt at 60%) | oversight | yes |
| Toast sat 55pt down | title bar safe area; artifact 14pt | oversight (new code) | yes |
| Zone flash first drew nothing | ring placed with a mirrored y in the unflipped zone layer | oversight (new code) | yes: a flash view AppKit places |

Commits: 6b889f82a (behaviors), and the round-1 fix commit after this file.
