# cards-19 ready (round 1)

- Commit: c68c8f7c8, fd8f168ac (fixture.py, app.sh, ax.swift); shoot-app.py in faf1cfab9
- Decision: Keep: re-shoot a real sleeping pane to confirm
- Changed (test data only, no app code): c4 starts asleep (handoff/sleeping.json): 'Asleep' chip, the dimmed pane and 'Asleep · click to wake' pill; its Task: and Replied: lines come from its ask file.
- Artifact: index.html:146, :444, :464
- Before: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-19-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-19-app.png
- After: SPEC/impl/shots/fixture/cards-19-after.png, same crop region, from an at-once copy (WEX_SHOT_DELAY=0, shoot-app.py --now).
- Whole-window shots: /private/tmp/claude-501/s/928343410144/scratchpad/fx/shoot2 (at once) and fx/shoot3 (timed); shoot-app.py makes them.
- Not shown / app limit: Its terminal text does not draw in a copy whose window is under other windows (it shows the pane's first frame). One earlier run drew it, dimmed as asleep: shots/fixture/cards-19-after-text.png.
