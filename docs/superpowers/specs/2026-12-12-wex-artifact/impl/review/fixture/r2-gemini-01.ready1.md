# r2-gemini-01 ready (round 1)

- Commit: c68c8f7c8, fd8f168ac (fixture.py, app.sh, ax.swift); shoot-app.py in faf1cfab9
- Decision: Fix the fixture and reshoot
- Changed (test data only, no app code): Nothing is typed into panes any more: each pane's zsh sources its fake from the scratch .zshrc (app.sh sets ZDOTDIR), which clears and prints the artifact's text, so no setup command leaks. Cursor sits after 'GET /custom 200 in 46ms'.
- Artifact: index.html:428 (TERM c7), :459 (cursor on the last line)
- Before: /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-01-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-01-app.png
- After: SPEC/impl/shots/fixture/r2-gemini-01-after.png, same crop region, from a copy opened on c7 (WEX_VIEW=c7).
- Whole-window shots: /private/tmp/claude-501/s/928343410144/scratchpad/fx/shoot2 (at once) and fx/shoot3 (timed); shoot-app.py makes them.
- Not shown / app limit: A copy whose window sits under other windows draws only the cards in view at launch, so c7 comes from a copy opened on it (WEX_VIEW=c7).
