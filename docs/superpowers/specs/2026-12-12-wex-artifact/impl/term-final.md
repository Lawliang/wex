# Lane term: final

| id | commits | verdict | one line |
|---|---|---|---|
| cards-01 | 99405eb4a | PASS (r1) | Short output sits at the bottom of a card's terminal: the surface is drawn lower by its empty rows (SurfaceScrollView.lowered), the grid, shell and tmux untouched. |
| cards-05 | 4cb4bfe44 | PASS (r1) | font-thicken on in the wex base config; lit-pixel weight now matches the artifact's ratio (1.57 vs 1.58). Cell stays 8.0pt as accepted. |
| cards-09 | 461429fe8, 44085286a, f7e7675ac | PASS (r3) | Cursor 7x14pt, centered vertically, 1pt in from the cell's left. Engine: adjust-cursor-height now draws; new adjust-cursor-width. |
| cards-09-classic | e553297e9 | PASS (r1) | Classic cursors exactly as before: the block cursors shrink only when adjust-cursor-height/-width are set (only wex sets them). |
| cards-09-unfocused | 6c4d30715 | PASS (r1) | Unfocused wex cursor is a 1pt #8C8496 outline: new engine option cursor-color-unfocused, set only by wex. |
| cards-05-rows | 1eb470943 | PASS (r1) | wex rows stay 20pt over the user's own adjust-cell-height (owner's 30%); Classic and Core keep the user's. |

## Notes for the lead and owner
- Engine (Zig) changed: Config.zig (adjust-cursor-width, cursor-color-unfocused), Metrics.zig, SharedGridSet.zig,
  sprite/draw/special.zig, renderer/cursor.zig, renderer/generic.zig, renderer.zig, all marked "Lostty:". macos/engine.sh
  (Debug) was run after each change. Metrics tests 83/83 and the new unfocusedColor test pass.
- Core hooks: SurfaceScrollView.swift (`lowered`), LosttyWindowStyle.swift (wex base config, the rows override),
  Ghostty.Config.swift and SkinsRuntime.swift (one override call each), CanvasController+OrcaBoard.swift (one start line).
- Classic and Core: cursor and row height as before (cards-09-classic, cards-05-rows). The owner's config file was not
  touched.
- Minor: wex's adjust-cursor-thickness = 1 also makes a bar or underline cursor 2px if a program asks for one.
- Test copy: the window sits behind the owner's app, so Ghostty paused drawing; I used a temporary local line to draw
  while hidden for shots. It was never committed and is removed from the working copy. Test copy quit.

## Reviewer sign-off (Claude)

Signed off: all three items PASS, every ready file has a verdict. Gemini reviewed cards-01; I reviewed cards-05 and cards-09.
- cards-05: font-thicken only in the wex (Mockup) base config, so Classic and Core are untouched.
- cards-09: took three rounds. Round 1 added the height but left out the width the decision names. Round 2's new
  adjust-cursor-width made cursors narrower than their cell for anyone using adjust-cell-width. Round 3 fixed that,
  with tests. The engine diff is small and marked "Lostty:", but it is upstream code to watch at the next Ghostty merge.
- Still open, for the owner (not blockers):
  1. The unfocused cursor outline should be #8C8496 (index.html:141). It is drawn in the cursor color, and fixing it
     needs another engine option.
  2. The owner's ~/.config/lostty/config sets adjust-cell-height = 30%, and it loads after the wex base config. So in
     the owner's own app, wex rows are 30% taller than the font, not the 17% (20pt) the artifact asks for. That isn't
     this lane's decision, but every row-height and bottom-pin check here used a test copy without that config.

### Sign-off update (Claude), after the lead's three follow-up items
All PASS in round 1: cards-09-classic (e553297e9), cards-09-unfocused (6c4d30715), cards-05-rows (1eb470943).
- Classic cursors are exactly as before. Without adjust-cursor-height/-width set, the block and hollow cursors fill
  the cell under any adjust-cell-height/-width. Only wex sets them (7×14pt).
- An unfocused wex cursor is the artifact's #8C8496 1pt outline, through a new engine option `cursor-color-unfocused`.
  It's unset everywhere else, and tmux's hide-while-scrolling still works.
- wex rows are 20pt even with the owner's adjust-cell-height = 30%; Classic and Core keep the 30%.
- This replaces my earlier two open points: both are now done.
- Engine diff to watch at the next Ghostty merge: Config.zig (adjust-cursor-width, cursor-color-unfocused),
  Metrics.zig, SharedGridSet.zig, sprite/draw/special.zig, renderer/cursor.zig, renderer/generic.zig, renderer.zig.
  All marked "Lostty:".
- Minor, not blocking: wex's adjust-cursor-thickness = 1 also makes a bar or underline cursor 2px if a program asks
  for one.
