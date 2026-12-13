# cards-13 ready (round 1)

- Commit: c68c8f7c8, fd8f168ac (fixture.py, app.sh, ax.swift); shoot-app.py in faf1cfab9
- Decision: Keep: code matches
- Changed (test data only, no app code): c1's tasks have output: 'make lint' failed 0:07 with its error line, and the subagent shows its caption 'Find where zones load' with its last line (meta.json beside its transcript; app.sh sets CLAUDE_CONFIG_DIR to the scratch .claude so the app reads it).
- Artifact: index.html:608-609, :633
- Before: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-13-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-13-app.png
- After: SPEC/impl/shots/fixture/cards-13-after.png, same crop region, from the timed copy (shoot-app.py waits for the fixture's shot time, 12.5 min after launch).
- Whole-window shots: /private/tmp/claude-501/s/928343410144/scratchpad/fx/shoot2 (at once) and fx/shoot3 (timed); shoot-app.py makes them.
- Not shown / app limit: Owner's question (hide the agent's own task list) is not test data: not handled in this lane.
