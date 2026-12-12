# Worker brief: wex artifact port

You are one of five builders making the Lostty Mac app (Orca edition) match the HTML prototype
"wex side menu" one to one. The owner is asleep; work unattended and finish your slice.

## The spec
- The artifact: `docs/superpowers/specs/2026-12-12-wex-artifact/index.html` (CSS at the top, all
  behavior in the script). Read the parts for your slice closely: exact sizes, colors, radii, fonts,
  durations and curves come from there.
- Reference shots of it: `docs/.../shots/a*.png` (1600×1000 at 2x).
- Record more yourself with Playwright (Python, `python3 -I`, Chromium, viewport 1600×1000,
  device_scale_factor 2): `docs/.../tools/shoot-artifact.py` is a working example. Use
  `pg.locator(...).screenshot` for close-ups; drive clicks, wheel and keys to see behavior.
- Owner's rule: where both have a feature and the artifact changed it, the artifact wins. A feature
  only the app has stays, restyled to fit the artifact's look. Remove nothing just because the
  artifact lacks it (hide it behind the new look if it clashes, and say so in your report).

## Where you work
- Your own worktree and branch (given below), branched from `wex-artifact-port`. Commit there only.
  Never touch other worktrees, `main`, `edition/orca`, or push.
- Edition code goes in `macos/Sources/Editions/Orca/` (wex parts in `Editions/Orca/Wex/`).
  Change Core files (`macos/Sources/Features/...`) only where a hook is needed, and keep it small.
- Shared pieces already there: `WexTheme` (tokens), `WexCanvasContent` (window: side menu + canvas),
  `WexSideMenu` (layout), `WexMenuModel`/`WexSnapshot` (zones, cards, panes, status),
  `CanvasController.wexPan(to:)` (pan, zoom unchanged), `WexLogoView`, `SVGPath`.
  You may extend them; keep changes to files outside your slice minimal so merges stay clean.
- Build: `macos/build.nu --configuration Debug` (from the worktree root; output
  `macos/build/Debug/Lostty.app`). Don't touch `src/` (Zig). Lint your files:
  `swiftlint lint --strict <files>`.
- Commit titles: `lostty: <area>: <what is now true>`, body ends with
  `Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>`. Small commits.
- Comments: plain words, only where the why isn't obvious. No commented-out code.

## Deletions (owner's rule, strict)
- Never run `rm -r`/`rm -rf`, and never approve a permission prompt about a dangerous `rm`.
  If one appears, cancel, and ask whether the deletion is needed at all (write to a new file name
  instead, or leave the file). If it is needed, don't run it: add a row (exact command with literal
  paths, why, pros, cons) to
  `/Users/lawliang/projectrepos/lostty/.claude/worktrees/wex-artifact-port/docs/superpowers/specs/2026-12-12-wex-artifact/pending-deletions.md`
  and carry on. The owner approves that list at the end. Nothing may block on a deletion.

## Testing your work (strict rules)
- Use the port's copy of the tool, which never deletes anything:
  `/Users/lawliang/projectrepos/lostty/.claude/worktrees/wex-artifact-port/docs/superpowers/specs/2026-12-12-wex-artifact/tools/app.sh <name> start <your worktree path>` launches an isolated test copy of your worktree's build with
  its own bundle id (`com.lawliang.lostty.wex<name>`), process name, scratch home and tmux socket,
  loaded with a canvas laid out like the artifact (zones wex/Canvas/Berry/Website, 8 cards, a split).
  Use YOUR name (given below). Then: `app.sh <name> shot <out.png>` (window screenshot),
  `app.sh <name> ax tree 12` / `ax press <label>` / `ax activate` / `ax front` (accessibility by pid),
  `app.sh <name> tmux <args>` (its own tmux server, e.g. `send-keys -t <session>: 'echo hi' Enter`),
  `app.sh <name> quit`, `app.sh <name> clean` (always at the end).
- Rebuild → `app.sh <name> quit` then `start` again.
- Never touch `/Applications/Lostty.app`, never `macos/install.sh`, never Restart to Update.
- Never type with System Events keystrokes, never use System Events to click menus (it resolves
  processes by name and hits the owner's app). Prefer AX by pid (`app.sh ax`) and screenshots.
- Real mouse/keyboard events (CGEventPost to the HID/session tap, which moves the real pointer)
  need the screen: add your name to `/Users/lawliang/projectrepos/lostty/.claude/worktrees/wex-artifact-port/docs/superpowers/specs/2026-12-12-wex-artifact/screen-queue.md`
  (the copy in the main port worktree, not yours), wait until you're first, check
  `app.sh <name> ax front` says true right before each event, and remove your name when done.
  Posting events to your app's pid only (CGEventPostToPid) needs no turn.
- Never run a bare `tmux kill-server`; `app.sh` kills only its own socket.
- At the end, `tmux -L lostty ls -F '#{pane_current_path}'` must show nothing from your test home.
- Agent status for testing: panes are plain shells. To make one look like a Claude agent working
  or waiting, you can fake attention in code paths only behind a DEBUG-only env var if you truly
  need it; prefer driving real hooks: inside a pane, `lostty +claude-state busy` (needs stdin `{}`)
  marks it working. Keep any fake strictly test-only.

## Validate before you report
Compare the artifact and the app side by side at the same scale for every element of your slice:
screenshot both, crop the same element, look at them together, fix until they match. Check that
the test really happened (the pan moved, the click landed).

## Your report (your final message)
Short: per element — matches / close (what differs) / not done (why) — the commit list, and the
paths of your best before/after screenshots (save them under
`docs/superpowers/specs/2026-12-12-wex-artifact/shots/` in YOUR worktree, named `<name>-*.png`,
and commit them). Say anything you changed outside your slice.
