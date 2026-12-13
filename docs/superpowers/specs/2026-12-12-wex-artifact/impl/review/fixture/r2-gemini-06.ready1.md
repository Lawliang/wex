# r2-gemini-06 ready (round 1)

- Commit: c68c8f7c8, fd8f168ac (fixture.py, app.sh, ax.swift); shoot-app.py in faf1cfab9
- Decision: Reshoot with a real click and check
- Changed (test data only, no app code): a01: shoot-app.py focuses c1's terminal by AX, so 'side menu' is lit. a05: a click posted to the copy's pid on empty canvas clears the focus (a05-nofocus.png: no row lit). a08: search open (a08-search.png).
- Artifact: index.html:665, :746
- Before: /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-06-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-06-app.png
- After: SPEC/impl/shots/fixture/r2-gemini-06-after.png, same crop region, from the timed copy (shoot-app.py waits for the fixture's shot time, 12.5 min after launch).
- Whole-window shots: /private/tmp/claude-501/s/928343410144/scratchpad/fx/shoot2 (at once) and fx/shoot3 (timed); shoot-app.py makes them.
- Not shown / app limit: The crop is a01's; a05 and a08 are whole-window shots in the shoot folder.
