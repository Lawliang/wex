# top lane: final

| id | commits | verdict | what's now true |
|---|---|---|---|
| side-09 | ea2ef1fa2 | PASS | Side menu toggle at the artifact's x 84 (6pt left) |
| r2-css-10 | f98342cb6 | PASS | Thinking line 1.5 tall, 'Terminals' heading 1.35 |
| r2-css-11 | 7ba0b74b9 | PASS | Toast 33pt tall, wraps at half the canvas |
| r2-css-14 | 7b872cf50 | PASS | Flash ring holds, then shrinks into the edge as it fades, eased |
| r2-css-21 | 98883b819 | PASS | Result names start 13 + 9 after the icon |
| r2-js-11 | 05b37588d | PASS | One flash ring per pane/zone/card; a repeat click restarts it |
| r2-gemini-07 | df79c8949 | PASS | Open field placeholder in #A39CAA |
| r2-gemini-08 | 4aae0b287 | PASS | Open field caret: own field editor, 1pt #F4F1F6 (owner hand test pending) |
| r2-gemini-11 | ea2ef1fa2, 81115092f | PASS | Hidden-menu plate hugs the tile or block logo |
| r2-gemini-16 | cf9971553 | PASS | Minimap '60%' 1pt higher |
| r2-gemini-19 | e75df4705 | PASS | Logo is a Tab stop with the accent ring |
| side-10-top | 26708ea82 | PASS | Pointing hand on logo, toggle, search panel buttons; I-beam on the search box |
| side-11-top | dbd9ac595 | PASS | Search box accent ring, toggle lights on keyboard focus |

Not verified on screen (need the app in front or the real mouse; the owner was using this Mac): the 1pt caret, the keyboard rings and lit toggle, the pointer shapes.
Left over, not in this lane's decisions: a search result's name sits 1pt lower inside its 30pt row than Chrome's (see r2-css-10.ready1.md).

## Reviewer sign-off (Claude)

Signed off: all 13 items PASS, no objections. Gemini's verdicts (side-09, r2-css-10, -11, -14, r2-js-11) stand; I reviewed the other 8 against each decision and index.html's exact values. Every commit touches only edition files under macos/Sources/Editions/Orca/Wex/: no Core or other-edition changes.

Hand tests for the owner (they only show with the app in front, a key press or the real pointer):
- Open the search panel: a thin off-white caret (1pt, not the red 2pt one) blinks in the field.
- Tab onto the logo (square accent ring), the search box (accent ring, round corners) and the side menu button (lights up, no ring). A click shows no ring.
- Pointer: hand over the logo, side menu button, scope button, search rows, scope options and terminal chips; I-beam over the closed search box; arrow over ticket chips.

Notes, not blockers: the minimap (#msvg cursor:pointer) wasn't in side-10's list, so it still shows the arrow; WexLogoArt.tileBox width 153.8 vs the artifact's 153.6 (0.08pt, from before this lane).
