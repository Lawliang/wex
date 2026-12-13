# Lane list: final

| id | commits | verdict | one line |
|---|---|---|---|
| side-01 | 8540c77b7 | PASS | Side menu lists each card's own panes; stacked helpers aren't rows or counted. |
| side-02 | 2bdd5bc30 | PASS | A waiting row's age reads CanvasAttention.waitingSince, the card chip's clock. |
| side-10 | fba51f4ad | PASS (r2) | Pointing hand on rows, headers, chevrons, ›, Zone/Status, back, New agent, menu items. Search box, logo, toggle: top lane. |
| side-11 | 9bc226b54, b2e5afda4 | PASS (r2) | Keyboard accent ring on Zone/Status, chevrons, ›, back; New agent lights. Search box, toggle: top lane. |
| side-13 | 3a765cf39 | PASS | Agent menu items as tall as the artifact's (menu 325 vs 326px at 2x); user recipes kept. |
| r2-css-05 | d9ba4cefe | PASS | Agent menu shrinks to its longest line, 190 min, button width max. |
| r2-css-19 | 88886a437 | PASS | Zone list ends 22pt under its last group. |
| r2-css-20 | 7075fcebc | PASS | A keyboard-focused row hides the hairlines on both sides. |
| r2-css-22 | 0ae21ca40 | PASS | New agent 12pt under the Tickets heading with no tickets. |
| r2-edge-02 | c05972eb0 | PASS | Untitled agent terminal is 'Claude' (its agent's name) in the list, as on its card. |
| r2-edge-05 | a04309013 | PASS | Zone page title wraps at the 22.95pt line; back and New agent stay one line. |
| r2-edge-15 | c860e6c26 | PASS | Branch line keeps its room while git loads. |
| r2-edge-19 | 3b17b0bcc | PASS | 'No zone' header isn't focusable. |
| r2-js-08 | b5863d8a5 | PASS | Opening a zone page or going back starts at the top. |
| r2-js-09 | a82d3a8f2 | PASS | First ⌃⌘J goes to the head (oldest) of the order; reveal scroll kept. |
| r2-js-12 | 855cb466b | PASS | Click with the agent menu open closes it and lands; rows keep hover. |
| r2-gemini-15 | ade2599d7 | PASS | Status rows' mark and wait 1pt up, square 0.5pt up. |
| r2-gemini-17 | 702460f31 | PASS | Meta lines cut at the end; brief box always shows. |
| r2-gemini-20 | 567a5ce5e | PASS | .circular corners on every rounded shape in the list files and the toast. |

Notes for the lead
- Cross-lane: side-10/11's search box, logo and toggle parts are the top lane's (per the brief); lane-top.md doesn't list them.
- WexToast.swift touched once (r2-gemini-20, two lines, file was clean).
- WexCanvasContent.swift:80's comment ("click anywhere off the zone page") is stale after r2-js-12, and `pageRect` now holds the agent menu's rect; renaming needs that file (another lane's).
- Not seen on screen (no keystrokes/mouse on the owner's Mac, or the fixture lacks the case): keyboard rings and cursors, the helper-hidden list, waiting ages, empty brief/tickets, long names, scroll resets.
- The test copy restored only 3 of the fixture's cards in later runs (wex showed 0 terminals); looks like a fixture/restore issue, not this lane's.

## Reviewer sign-off (Claude)

Signed off: all 19 items PASS. I took over from Gemini at r2-edge-05; Gemini's earlier verdicts stand. I reviewed r2-edge-05, r2-edge-15, r2-edge-19, r2-gemini-15, r2-gemini-17, r2-gemini-20, r2-js-08, r2-js-09 and r2-js-12 against each commit and index.html. For r2-gemini-15 I also measured the before crops and the after shot at 2x: the mark, square and age offsets now match the artifact against the name's top.
- No objections. The search box, logo and toggle parts of side-10 and side-11 landed in the top lane (`26708ea82` side-10-top, `dbd9ac595` side-11-top), so those decisions are covered in full.
- For the lead, not blocking: the stale comment at WexCanvasContent.swift:80, and `pageRect` now holding the agent menu's rect (r2-js-12). The only continuous corners left in `Wex/` are WexCardParts.swift:95,145, which are card parts outside r2-gemini-20.
- Still to check by hand on the Mac (no mouse or keys used here): a click through the open agent menu (r2-js-12), Tab skipping 'No zone' (r2-edge-19), and the scroll reset on open and back (r2-js-08).
