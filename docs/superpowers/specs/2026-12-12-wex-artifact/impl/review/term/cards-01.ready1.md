# cards-01 ready (round 1)

- Commit: 99405eb4a
- Decision: Match: bottom-anchor short output (pad the grid from the top)
- Artifact: index.html:135 `.out{flex:1;...;justify-content:flex-end}`: lines stack from the bottom, blank space above them.

## What changed
- New `macos/Sources/Editions/Orca/Wex/WexBottomPin.swift`: every 50 ms it reads each canvas pane's viewport (block
  selection, so wrapped lines count as their rows) and its cursor row, and counts the empty rows below both.
- Core hook, `SurfaceScrollView.lowered` (Surface View/SurfaceScrollView.swift): the surface is drawn that many rows lower,
  its bottom clipped, the gap filled with the terminal's background; a click in the gap goes to the surface.
  The grid size never changes, so the shell, tmux and Claude see nothing (no resize, no redraw).
- Started from `orcaStartBoard` (one line). Only in the wex (Mockup) window style; off when scrolled back.

## Why this approach (researched alternatives)
- Shell/agent side (print newlines, move the cursor to the last row at start): breaks on `clear`, Claude's `/clear`,
  and tmux redraws; tmux has no bottom-anchor option. Rejected as fragile.
- Engine change (pad the grid in Ghostty): not needed; a view offset does it without touching Zig.

## Shots
- Before: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-01-artifact.png,
  /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-01-app.png
- After (c2, short output, shell prompt at the bottom): SPEC/impl/shots/term/cards-01-after.png
- Also checked: `seq 100` fills the pane (no offset, first row right under the header), then `clear` puts the prompt
  back at the bottom: /private/tmp/claude-501/s/928343410144/scratchpad/term-01fg.png

## Not verified
- The test window is covered by the owner's app, so Ghostty pauses drawing; for the shots I made the test copy draw
  while hidden with a temporary local line that is NOT in the commit.
- No live Claude in the fixture: the Task pin is absent in the after shot. Claude's box and mode line are text rows,
  so they count as the last lines and sit at the bottom.
- Idle cost: the test copy sat at ~2% CPU with the 50 ms reads (other test copies 1.5-2.6%).
