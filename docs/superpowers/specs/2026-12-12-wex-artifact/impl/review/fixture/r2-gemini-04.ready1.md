# r2-gemini-04 ready (round 1)

- Commit: c68c8f7c8, fd8f168ac (fixture.py, app.sh, ax.swift); shoot-app.py in faf1cfab9
- Decision: Feed the fixture the same output and reshoot
- Changed (test data only, no app code): c3's right pane prints CAPS.shell (git log, 'git status -sb', 'macos/build.nu --help | head -6', ending at the wt-7 prompt), converted from the artifact's spans to ANSI.
- Artifact: index.html:397 (CAPS.shell), :417
- Before: /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-04-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-04-app.png
- After: SPEC/impl/shots/fixture/r2-gemini-04-after.png, same crop region, from an at-once copy (WEX_SHOT_DELAY=0, shoot-app.py --now).
- Whole-window shots: /private/tmp/claude-501/s/928343410144/scratchpad/fx/shoot2 (at once) and fx/shoot3 (timed); shoot-app.py makes them.
- Not shown / app limit: The app's pane is taller than the artifact's, so the same text sits lower and the crop shows its upper part; the prompt line is below the crop (whole card: a10-card-c3.png).
