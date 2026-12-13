# cards-24 ready (round 1)

- Commit: c68c8f7c8, fd8f168ac (fixture.py, app.sh, ax.swift); shoot-app.py in faf1cfab9
- Decision: Keep: show only with a known request
- Changed (test data only, no app code): Each agent's request is known (busy hook with the prompt, plus task-summaries.json for its short form), so 'Task: match canvas terminals to the real one, turn view first' and the now line show.
- Artifact: index.html:582-599
- Before: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-24-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-24-app.png
- After: SPEC/impl/shots/fixture/cards-24-after.png, same crop region, from an at-once copy (WEX_SHOT_DELAY=0, shoot-app.py --now).
- Whole-window shots: /private/tmp/claude-501/s/928343410144/scratchpad/fx/shoot2 (at once) and fx/shoot3 (timed); shoot-app.py makes them.
