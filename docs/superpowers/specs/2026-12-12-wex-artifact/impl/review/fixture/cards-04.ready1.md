# cards-04 ready (round 1)

- Commit: c68c8f7c8, fd8f168ac (fixture.py, app.sh, ax.swift); shoot-app.py in faf1cfab9
- Decision: Set Claude's theme to 'Dark mode (ANSI colors only)' so the wex palette applies
- Changed (test data only, no app code): Only in the scratch home: .claude/settings.json has theme 'dark-ansi' (the owner's real config untouched). The fake's prompt box uses ANSI colors like that theme: rules ANSI 0 (#2C2832), '›' and mode line ANSI 5, dim text ANSI 8 (#8C8496).
- Artifact: index.html:137-142
- Before: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-04-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-04-app.png
- After: SPEC/impl/shots/fixture/cards-04-after.png, same crop region, from an at-once copy (WEX_SHOT_DELAY=0, shoot-app.py --now).
- Whole-window shots: /private/tmp/claude-501/s/928343410144/scratchpad/fx/shoot2 (at once) and fx/shoot3 (timed); shoot-app.py makes them.
- Not shown / app limit: Pink #F27BC4 has no slot in the wex palette; ANSI magenta is #D58AD0. The fake stands in for Claude, so this shows the palette, not a real Claude under the theme.
