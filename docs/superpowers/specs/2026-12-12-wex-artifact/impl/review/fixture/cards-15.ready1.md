# cards-15 ready (round 1)

- Commit: c68c8f7c8, fd8f168ac (fixture.py, app.sh, ax.swift); shoot-app.py in faf1cfab9
- Decision: Keep: same ordering rule
- Changed (test data only, no app code): c5's tasks are handed on as by a restart, backdated against the shot time: swift test 1:37, Find every caller of deleteContact (done, ended just before the shot), Review team · 3 agents 5:02, Watch the phone log 25:02, Check CI in 12m. Same order as the artifact.
- Artifact: index.html:612-615
- Before: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-15-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-15-app.png
- After: SPEC/impl/shots/fixture/cards-15-after.png, same crop region, from the timed copy (shoot-app.py waits for the fixture's shot time, 12.5 min after launch).
- Whole-window shots: /private/tmp/claude-501/s/928343410144/scratchpad/fx/shoot2 (at once) and fx/shoot3 (timed); shoot-app.py makes them.
- Not shown / app limit: The team row's line is the app's 'N of 3 agents done', not the artifact's last agent line (TaskFeed.team).
- Not shown / app limit: A done row stays 5 s in the app, so shoot-app.py ends the subagent right before c5's shots; its time reads from start to that end, not 0:38.
