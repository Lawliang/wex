# Lane bar: final

| id | commits | verdict | one line |
|---|---|---|---|
| cards-06 | 32fb35e9d | PASS | A Claude pane starts with Sharpen on (once per pane; switched off stays off); off shows a struck-through wand. |
| cards-08 | 782678622 | PASS | Prompt's tooltip: wex's on, off and non-Claude words. |
| states-21 | d4aa2e6cf | PASS | Native model menu kept; "Don’t Switch to …" with a curly apostrophe. |
| r2-css-04 | 809dbe2c0 | PASS | Edit pills scale with the canvas zoom and sit 16 world pt under the card. |
| r2-css-15 | c4a12b235 | PASS | "Drag to add" starts at the pill's left edge. |
| r2-css-16 | c5cc6fa4a | PASS | The dragged pill casts wex's 0 8 20 rgba(0,0,0,.45) shadow. |
| r2-css-23 | bd9dd27bb | PASS | Prompt's drop gap estimate 66 (+8 = 74). |
| r2-edge-09 | 7a157f3f1 | PASS | Context reads "41k / 160k" (Orca bar only; Core formatter unchanged). |
| r2-edge-10 | 8072eae3b | PASS | RAM reads "412 MB" / "1.2 GB" (Orca bar only). |
| r2-gemini-10 | 10baf017e | PASS | Each edit pill draws its own module's icon. |

Not checked live (need a real pointer or data): hover "Drag to add", the drag shadow, the drop gap, the
"Don’t Switch" item, the GB branch, the non-Claude tooltip. Existing Claude panes get Sharpen on once, the first
time this build sees them.


## Reviewer sign-off (Gemini)

Signed off — 10/10 items in `lane-bar.md` reviewed against the owner's decisions and `index.html`, all **PASS** on round 1. Every commit is cleanly scoped to `Editions/Orca/` without touching Core formatters or Core's `Sharpener`, and all visual after-shots (`cards-06`, `r2-css-04`, `r2-edge-09`, `r2-edge-10`, `r2-gemini-10`) match the artifact and owner notes.
