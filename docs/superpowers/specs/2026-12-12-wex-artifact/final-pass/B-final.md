# Area B (canvas and cards): final

Three rounds. Round 1: 9 findings held, all fixed in one commit. Round 2: nothing real left in the shots. Round 3 (Gemini C's re-check): C-49 held, the header smoke's 180 ms pause after a pan or zoom and its zoom read as drawn; fixed. Its live motion check is still owed: the owner's full-screen window covered the test copy.

| Difference left | Kind | Why |
|---|---|---|
| c1 not ringed at start | test data | The artifact hard-codes `focused='c1'`; the app restores the saved focus, and the scratch home had none. Focus on click and clear on empty canvas match. |
| Bar shows "No agent", no model; no helper rows; c4 not Asleep; sample chips; "Claude isn't connected" toast | test data | Fake agents (a renamed `sleep` fed hook events) in a scratch home. |
| Task row order and times in c5 | test data | Same rule both sides (failed, stuck, newest); my fake started the tasks in another order. |
| Zone, header colours 1 sRGB level off (`#3EB27F`/`#3FB27F`, `#17151C`/`#17151B`) | platform limit | Rounding through the window's colour space. |
| Task view header rule looks dimmer | platform limit | It is `#2B2831`; a 1pt line at 60% zoom spreads over two pixels. |
| A click on a zoomed card's controls zooms to 100% (C-47) | platform limit | SwiftUI drops clicks on its controls while an ancestor is magnified. |
| Prompt wand opens Sharpen (C-53) | owner's rule | App-only feature, kept and restyled. |
| Bar's middle not keyboard-focusable (C-55) | platform limit | AppKit's key loop moves between controls; the spacer isn't one. |
| Task strip on a helper tab (C-65) | same in practice | The strip follows the focused pane; a helper pane has no agent tasks, so no strip shows. |

## Gemini tab B sign-off
Signed off. All Round 1 oversights (card heights `B-01`, split-pane divider `B-03`, header smoke scale `B-05`, `wex › Canvas` sub-zone label `B-09`, and now-line wording) were verified fixed in the Round 2 sRGB shots, with all 7 cards matching to 0.0pt and shared colors within 0–1 sRGB level. No objections to the remaining items listed above (test data, platform limits, and owner's rule).
