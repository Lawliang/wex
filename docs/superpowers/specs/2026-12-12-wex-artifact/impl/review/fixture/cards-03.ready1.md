# cards-03 ready (round 1)

- Commit: c68c8f7c8, fd8f168ac (fixture.py, app.sh, ax.swift); shoot-app.py in faf1cfab9
- Decision: Draw wex's amber box (restyle via the turn-view mod)
- Changed (test data only, no app code): c2's fake draws the question as the artifact shows it: amber rounded box, bold question, '❯ 1. Skip (Recommended)' in amber, the other options, dim 'Enter to select · Esc to cancel', then the mode line; plus the real AskUserQuestion hook so the app shows 'Asks you:'.
- Artifact: index.html:143-144, :461
- Before: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-03-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-03-app.png
- After: SPEC/impl/shots/fixture/cards-03-after.png, same crop region, from an at-once copy (WEX_SHOT_DELAY=0, shoot-app.py --now).
- Whole-window shots: /private/tmp/claude-501/s/928343410144/scratchpad/fx/shoot2 (at once) and fx/shoot3 (timed); shoot-app.py makes them.
- Not shown / app limit: The box is drawn by the fake (ANSI amber, ANSI 3), not by a turn-view restyle of real Claude; real Claude draws its own question UI. The 1px rgba border and 5% fill can't be drawn with terminal characters.
