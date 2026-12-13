# cards-17 ready (round 1)

- Commit: c68c8f7c8, fd8f168ac (fixture.py, app.sh, ax.swift); shoot-app.py in faf1cfab9
- Decision: Keep: live shows the real bar
- Changed (test data only, no app code): Every Claude pane reports its model through +claude-usage (Opus 5.5; c5 Sonnet 5.5) and Gemini panes through their hooks (Gemini 4 Neon (Medium)): bars show the model, lit Prompt and the ring.
- Artifact: index.html:487-503
- Before: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-17-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-17-app.png
- After: SPEC/impl/shots/fixture/cards-17-after.png, same crop region, from an at-once copy (WEX_SHOT_DELAY=0, shoot-app.py --now).
- Whole-window shots: /private/tmp/claude-501/s/928343410144/scratchpad/fx/shoot2 (at once) and fx/shoot3 (timed); shoot-app.py makes them.
