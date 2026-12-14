# states-05 ready (round 1)

- Commit: c68c8f7c8, fd8f168ac (fixture.py, app.sh, ax.swift); shoot-app.py in faf1cfab9
- Decision: Give the test task real output and re-shoot
- Changed (test data only, no app code): c5's 'swift test --filter ContactsSyncTests' task has a real output file (tasks/d1.output) with the artifact's three 'Test Case … passed' lines; shoot-app.py opens it by AX (a11).
- Artifact: index.html:611 (TASKS c5 d1 out), :644, :203
- Before: /private/tmp/claude-501/s/928343410144/scratchpad/diff/states/states-05-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/states/states-05-app.png
- After: SPEC/impl/shots/fixture/states-05-after.png, same crop region, from an at-once copy (WEX_SHOT_DELAY=0, shoot-app.py --now).
- Whole-window shots: /private/tmp/claude-501/s/928343410144/scratchpad/fx/shoot2 (at once) and fx/shoot3 (timed); shoot-app.py makes them.
