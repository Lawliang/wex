# r2-gemini-09 ready (round 1)

- Commit: c68c8f7c8, fd8f168ac (fixture.py, app.sh, ax.swift); shoot-app.py in faf1cfab9
- Decision: Backdate the fixture's waits and tasks and reshoot
- Changed (test data only, no app code): The fixture schedules against a shot time T 12.5 min after launch: sharpen asks at launch (12m at T), push fix asks at T-270 s (4m), tasks start at T minus their artifact age. shoot-app.py waits for T.
- Artifact: index.html:247, :251, :608-609
- Before: /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-09-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-09-app.png
- After: SPEC/impl/shots/fixture/r2-gemini-09-after.png, same crop region, from the timed copy (shoot-app.py waits for the fixture's shot time, 12.5 min after launch).
- Whole-window shots: /private/tmp/claude-501/s/928343410144/scratchpad/fx/shoot2 (at once) and fx/shoot3 (timed); shoot-app.py makes them.
- Not shown / app limit: Waits start on the app's own clock when it first sees them, so they can't be backdated: the copy really waits 12.5 min.
