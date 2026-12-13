# Lane followup: final

| id | commits | verdict | one line |
|---|---|---|---|
| fu-01 | none | PASS | No app bug: c3's hidden rows were a stale frame of a covered test copy (Ghostty stops drawing occluded cards). Drawn, c3 ends on the wt-7 prompt above the now line. |
| fu-02 | none | PASS | No app bug: the canvas tap already clears focus and the lit row. The fixture's posted click never reached the inactive copy. |
| fu-03 | 4ccf48e16 | PASS | No saved view: 60%, the first zone's corner (or the grid origin) 80pt from the top left (`wexFirstView`, one-line Core hook in placeIfNeeded). |
| fu-04 | none | PASS | `custom:lostty` is the owner's own ~/.claude theme, not Lostty's: nothing changed; the ready file lists what the owner would switch. |
| fu-05 | 84cbe0dd8 | PASS | `pageRect` is `recipesRect`; the click monitor's comment is current. No behavior change. |

Notes for the lead
- Test copies: a covered copy draws stale terminals, and posted clicks (`app.sh ax click`) never land in a copy that isn't
  the active app. So shoot-app.py's a05/a08 always show a lit row, and terminal shots from covered copies can show
  hidden bottom rows. To check fu-01/fu-02 I used temporary, uncommitted build lines (draw while covered; a file in the
  scratch home runs the canvas tap handler). They're removed, and the commits were built clean.
- fu-03: the zone branch is read in code only. A real first launch has no zones, since zones are saved with the view.
  Reviewer nit: CanvasController+Restore.swift:10-11 still saves 100% for a canvas that was restored but never shown.
- fu-04, for the owner: either edit ~/.claude/themes/lostty.json to the wex values (table in review/followup/fu-04.ready1.md;
  the key for the pink '›' and mode line is unknown), or /theme → dark-ansi (pink comes out #D58AD0). Both change
  Claude in every terminal. Wex-only colors would need a new edition feature (a per-launch theme override); the owner
  has to OK that.
- Not verified: a real mouse click and a live Claude card in the owner's app in front.
- Test copy quit. Deletions queued in SPEC/pending-deletions.md (wexkit/followup, scratchpad/fu).

## Reviewer sign-off (Claude)

Signed off: all 5 items PASS in round 1 (5 ready files, 5 verdicts).
- fu-03 and fu-05 are code. fu-03's Core change is one line in CanvasController.placeIfNeeded, in line with the edition's existing hooks in that file. fu-05 is a pure rename.
- fu-01, fu-02 and fu-04 needed no code, and the evidence holds. I checked the click path (CanvasSurface.swift:345 → canvasClicked → focusedCard nil → isOn false) and re-ran the theme search myself.
- These verdicts overturn my fixture-lane round-2 readings of r2-gemini-04 and r2-gemini-06 as app bugs. Both were test-copy artifacts. I've noted this in fixture-final.md.

Left open, none blocking:
- shoot-app.py's a05 click can't land on an inactive copy. Shots of terminals from a covered copy can be stale.
- Restore.swift:10-11 still saves 100% for a canvas that was restored but never shown.
- fu-04 is the owner's choice: their own theme, dark-ansi, or a new wex-only override.
- Not verified on the owner's real app: a real mouse click, and a live Claude card in front.
