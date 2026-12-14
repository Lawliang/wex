# r2-css-02 ready (round 1)

- Commit: c68c8f7c8, fd8f168ac (fixture.py, app.sh, ax.swift); shoot-app.py in faf1cfab9
- Decision: Re-shoot with a quiet task in c2
- Changed (test data only, no app code): c2 has a running 'swift build -c release' whose output stopped 6.5 min before the shot: the maybe-stuck row '[412/980] Compiling LosttyKit PaneSharpens.swift', 'quiet 6m · <start time>'.
- Artifact: index.html:610, :189-198
- Before: /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-css/r2-css-02-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-css/r2-css-02-app.png
- After: SPEC/impl/shots/fixture/r2-css-02-after.png, same crop region, from an at-once copy (WEX_SHOT_DELAY=0, shoot-app.py --now).
- Whole-window shots: /private/tmp/claude-501/s/928343410144/scratchpad/fx/shoot2 (at once) and fx/shoot3 (timed); shoot-app.py makes them.
- Not shown / app limit: The time after 'quiet 6m' is the clock time it started, so it reads the shot's time, not 12:42.
