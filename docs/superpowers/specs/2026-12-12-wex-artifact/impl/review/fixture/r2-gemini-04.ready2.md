# r2-gemini-04 ready (round 2): the hidden rows are an app layout bug (card lane)

- Commit: none new.
- Measured in the test copy: c3's right pane's tmux window is 52x18 and its 18 rows hold the whole tail, row 18 is
  '~/projectrepos/lostty/.claude/worktrees/wt-7 %' (`tmux capture-pane -p -t lostty`, rows 14-18: '-h, --help ...',
  'and', '--scheme ...', 'S, DockTilePlugin) ...', the prompt). The card shows rows 1 to about 15: the last ~3 rows of
  the 18-row terminal sit under the card's now-line strip ('Thinking'). The left pane (wt-7-7, 18 rows, last row
  '? for shortcuts ... Gemini 4 Neon · medium') loses the same rows.
- So the text is printed after the final size (tmux has it at 18 rows, the size the app gave it); the terminal is
  sized taller than its visible area in a card with a now line. c1 has the same: 20 rows, mode line on row 17,
  rows 18-20 hidden (blank there, so it doesn't show). That is app layout, for the card lane, not test data.
- Not worked around in the fixture (padding blank rows would hide the bug).
- After: SPEC/impl/shots/fixture/r2-gemini-04-after.png (unchanged).
