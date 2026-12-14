# Lane card: final

| id | commits | verdict | what |
|---|---|---|---|
| cards-11 | 9d6631aa2 | PASS | Fold button and helper rows show wex's tooltips (rects on the card header, which takes the pointer) |
| cards-16 | 0aa06eac2 | PASS | Pin's Task line and rule 1.5pt higher in the wex style; measured to land on the artifact's rows at 60% |
| states-25 | 4d2fb8579 | PASS | Each task row status mark has its own tooltip in the wex style |
| states-27 | 827b9aeb0 | PASS | Task view opens and closes at once in the wex style |
| states-29 | e341e29b1 | PASS | A maybe-stuck row keeps its amber tint under the pointer in the wex style |
| states-37 | 0aa06eac2 (cards-16) | PASS | Rule-to-task-view gap is 10px at 60%, as wex; no separate change needed |
| r2-css-12 | 41602ceac | PASS | Header title runs to 10pt before the chip or fold button |
| r2-gemini-13 | 67271da40 | PASS | Header smoke and words sit in the 53pt above the hairline; full rail shows |
| r2-gemini-14 | d8fe7a671 | PASS | Working pill smoke glyphs in Menlo 6 with font smoothing (~1.5x ink) |
| r2-js-03 | e871018d3 | PASS | Folding a card's helpers folds its task rows too (Core hook: ExtensionSidebarModel.tasksFolded) |
| r2-js-19 | 8d2fa2cca | PASS | No smoke anywhere with Reduce Motion; dead still-frame paths removed |

Not seen on screen (no pointer hovers, clicks or front-most window while the owner works; all test copies sit under
the owner's full-screen Lostty, so smoke doesn't animate): tooltips (cards-11, states-25), stuck hover (states-29),
title truncation (r2-css-12), smoke (r2-gemini-13, -14, r2-js-19), the fold (r2-js-03). Each was built and read in code.

Pending deletion queued in SPEC/pending-deletions.md: a stray test ask file the card lane's hand-run `+claude-state`
wrote into the real home (the test pane's HOME is the real one).

## Reviewer sign-off (Claude)

Signed off: all 11 items PASS, every ready file has a verdict (cards-11 through states-37 by the Gemini reviewer, r2-css-12 onward by me). No objections.

- r2-gemini-14: I measured wex's own pill glyphs in headless Chromium (6px `ui-monospace,Menlo` at dpr 2 resolves to Menlo): ink sum 116 vs the app's new 112, within ~4% per glyph. So the app now matches wex's glyph weight, not just "~1.5x heavier".
- r2-js-03 touches Core (`ExtensionSidebarModel.tasksFolded`): small, default false, no change outside Orca.
- Still owed a look on screen, when a test copy can be in front: the tooltips, stuck-row hover, long-title truncation, header smoke rail, pill smoke, the fold hiding task rows, and Reduce Motion.
