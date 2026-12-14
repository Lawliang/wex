# canvas-07 ready (round 1)

- Commit: c68c8f7c8, fd8f168ac (fixture.py, app.sh, ax.swift); shoot-app.py in faf1cfab9
- Decision: Keep restoring the last view (real use), first launch at 60%
- Changed (test data only, no app code): The test copy's saved session opens at the artifact's view: zoom 0.6 centred on world (1000, 710), window 1566x948, with c1 focused (shoot-app.py focuses its terminal by AX). Minimap reads 60%.
- Artifact: index.html:271 (view {x:-80,y:-80,z:.6}, focused c1)
- Before: /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-07-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-07-app.png
- After: SPEC/impl/shots/fixture/canvas-07-after.png, same crop region, from an at-once copy (WEX_SHOT_DELAY=0, shoot-app.py --now).
- Whole-window shots: /private/tmp/claude-501/s/928343410144/scratchpad/fx/shoot2 (at once) and fx/shoot3 (timed); shoot-app.py makes them.
- Not shown / app limit: First launch at 60% with no saved session is app code, not test data: not done here.
