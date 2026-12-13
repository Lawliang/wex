# Lane fixture: final

Test data only (tools/fixture.py, app.sh, ax.swift, shoot-app.py); no app code. Commits: c68c8f7c8 (fixture, app.sh,
ax.swift), faf1cfab9 (shoot-app.py), fd8f168ac (task times, c6 timing, WEX_VIEW), 203a3b235 (c6 box at launch),
de1ae4e94 (box colors).

| id | commits | verdict | one line |
|---|---|---|---|
| states-05 | c68c8f7c8 | PASS | swift test task has real output; a11 shows its three lines |
| r2-css-01 | c68c8f7c8 | PASS | c1 is a stack with its two Gemini helpers |
| r2-gemini-01 | c68c8f7c8 | PASS | c7 prints the artifact's text, nothing typed into panes |
| r2-gemini-04 | c68c8f7c8 | PASS (r2) | right pane prints CAPS.shell; OPEN: card hides a terminal's last ~3 rows under the now line (card lane) |
| cards-03 | c68c8f7c8, 203a3b235, de1ae4e94 | PASS (r2) | amber question box on c2 and c6; OPEN: turn-view mod restyle conflicts with its design (owner) |
| canvas-07 | c68c8f7c8 | PASS (r2) | copy opens at 60% on wex, c1 focused; OPEN: first launch without saved view still 100% (one line, canvas lane) |
| cards-04 | c68c8f7c8 | PASS (r2) | dark-ansi theme in the scratch home only; OPEN: real Claude uses the owner's custom:lostty theme |
| cards-12 | c68c8f7c8 | PASS | nothing to change |
| cards-13 | c68c8f7c8 | PASS | task output and subagent caption show (CLAUDE_CONFIG_DIR) |
| cards-15 | c68c8f7c8, fd8f168ac | PASS | c5 rows in the artifact's order and times |
| cards-17 | c68c8f7c8 | PASS | bars show the model and ring |
| cards-18 | c68c8f7c8 | PASS | c3 is Gemini: blue spark, Gemini bar |
| cards-19 | c68c8f7c8 | PASS | c4 asleep: chip, dim, wake pill |
| cards-21 | c68c8f7c8 | PASS | prompt box and mode line drawn |
| cards-23 | c68c8f7c8 | PASS | jobs set on every pane |
| cards-24 | c68c8f7c8 | PASS | Task: and now lines show |
| side-05 | c68c8f7c8 | PASS | pill counts match |
| side-07 | c68c8f7c8 | PASS | LT · 3 open |
| side-08 | c68c8f7c8 | PASS | manager pill on side menu |
| r2-css-02 | c68c8f7c8, fd8f168ac | PASS | c2's quiet swift build row |
| r2-gemini-05 | c68c8f7c8 | PASS | canvas pan perf asleep in the list |
| r2-gemini-06 | c68c8f7c8 | PASS (r2) | a01 lit right; OPEN: row stays lit after an empty-canvas tap (list lane) |
| r2-gemini-09 | c68c8f7c8, fd8f168ac | PASS | 12m / 4m waits, 0:07 / 0:44 task times (timed copy) |
| canvas-16 | c68c8f7c8 | PASS | minimap: c1 outlined, c4 dark |
| cards-20 | c68c8f7c8 | PASS | nothing to change |
| cards-28 | c68c8f7c8 | PASS | c1 ringed at start |
| cards-30 | c68c8f7c8 | PASS | fake text in the wex ANSI palette |
| states-38 | none | PASS | nothing to change |

Notes for the lead:
- shoot-app.py <name> <out> [--now] [--raise]: waits for the fixture's shot time (12.5 min) unless --now.
- A test copy under other windows draws only the terminals in view at launch: cards it pans to keep a stale frame,
  and asleep c4's text often never draws. WEX_VIEW=<card> opens a copy on one card; --raise (untested) raises it.

## Reviewer sign-off (Claude)

Signed off: all 28 items have a verdict (33 ready files, 33 verdicts). 23 passed in round 1. canvas-07, cards-03, cards-04, r2-gemini-04 and r2-gemini-06 failed round 1 and passed round 2 on this lane's scope (test data only). The lane's commits touch only `SPEC/tools/`, so Core and the other editions are unaffected.

A round-2 PASS does not close the owner's decision. These stay open for the lead:
- **canvas-07**: first launch with no saved view still opens at 100%. `CanvasController.placeIfNeeded()`: `pendingView ?? (CanvasModel.middle, 1)` should use 0.6. The canvas lane is done.
- **cards-03**: the owner's "restyle via the turn-view mod" conflicts with the turn-view design (2026-12-11 design :199, "questions … Claude Code's own, untouched"). The owner must choose. Real Claude's box is unchanged.
- **cards-04**: real Claude in wex still uses the owner's theme `custom:lostty` (promptBorder #3A3A3A, userMessageBackground #1C1C1C). To carry out the decision, either wex's Claude panes run with `dark-ansi` (an edition change) or the owner switches their theme. Even then, '›' and the mode line are #D58AD0, not #F27BC4.
- **r2-gemini-04**: app bug for the card lane. In a card with a now-line strip, the terminal is sized about 3 rows taller than what shows, so its last rows sit under the strip. c3 loses its prompt and cursor.
- **r2-gemini-06**: app bug for the list lane. After an empty-canvas tap the card loses focus, but the pane row stays lit (#35303D), and in a08 its band shows under the search panel.
- **cards-13**: the owner's question is unanswered and missing from the table above: can the agent's own task list be hidden, so tasks show only in wex's rows?

Seen in the shots, outside any item's decision (check before the next comparison):
- Working cards and rows lose the working shimmer in the timed copy: c1 and c3 headers, side-menu rows in a01/a08. The fakes print once and go quiet. That fits states-38, but the shots no longer match the artifact here. A real working Claude keeps redrawing its spinner, so a fake that ticks would be more faithful.
- The timed copy's minimap status fills look washed out: working (77,138,104) against (51,140,101), waiting (170,136,77) against (177,135,65). No minimap commit explains it (canvas lane).
- c4's asleep pane shows 'Last login …' and '[sentry] …' lines, not its text, in cards-19-after.png.
- A floating gear/meter pill at the window's bottom right covers c3's model name in the a10 shots.
- r2-gemini-09's table row says 0:44. The copy reads 0:42, which is right: the artifact's ago:42.

Correction (Claude reviewer, after the followup lane): r2-gemini-04 and r2-gemini-06 are not app bugs. fu-01 showed the hidden rows were a stale frame from a covered test copy. fu-02 showed the posted click never reached the inactive copy, and the real tap path clears the lit row. See review/followup/fu-01.verdict1.md and fu-02.verdict1.md.
