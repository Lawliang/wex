# Final pass: no differences left between the wex artifact and the app

The owner's ask: find every remaining difference between the artifact and the app, say what it is and why it
wasn't built, fix every one that was an oversight, and repeat until none are left.

Folder: /Users/lawliang/projectrepos/lostty/.claude/worktrees/wex-artifact-port/docs/superpowers/specs/2026-12-12-wex-artifact/final-pass  (all paths below are inside it unless absolute)
Artifact: /Users/lawliang/projectrepos/lostty/.claude/worktrees/wex-artifact-port/docs/superpowers/specs/2026-12-12-wex-artifact/index.html (CSS on top, behavior in the script). Artifact shots: /Users/lawliang/projectrepos/lostty/.claude/worktrees/wex-artifact-port/docs/superpowers/specs/2026-12-12-wex-artifact/shots/a*.png.
Inventory of what was planned and decided: /Users/lawliang/projectrepos/lostty/.claude/worktrees/wex-artifact-port/docs/superpowers/specs/2026-12-12-wex-artifact/inventory.md. What the app does: macos/Sources/Editions/Orca/README.md.

## Two areas, one pair of tabs each, plus one behavior auditor
- Area A, side menu: logo, toggle and hidden plate, search and ask, scope menu, minimap, Zone/Status list,
  rows, pills, zone page, tickets, New agent menu, ⌃⌘S, ⌃⌘J, row click.
- Area B, canvas and cards: grid, pan, zoom, glide, zones and labels, cards, active ring, header, helper rows,
  bottom bar, terminal look, pin, now line, task rows, task view, asleep pill.
- Claude tab A / B: shoots, measures, fixes. Gemini tab A / B: finds differences from pictures and the CSS.
- Gemini tab C: reads the artifact's script and lists every behavior, animation, timing and keyboard path,
  then checks each against the app's code. Writes findings-C-r<N>.md; the Claude tab for the area fixes.

## The loop (files are the hand-off; N starts at 1)
1. Claude X shoots the app in the same states as the artifact shots into shots/X-r<N>-<state>.png
   (artifact crop and app crop side by side, same scale, artifact LEFT), then writes shots-X-r<N>.done.
2. Gemini X waits for shots-X-r<N>.done, compares, writes findings-X-r<N>.md, then findings-X-r<N>.done.
   Each finding: id, severity, where, artifact has, app has, fix with values from the CSS.
3. Claude X measures every finding (pixels, CSS values, code) and writes verdicts-X-r<N>.md, one row each:
   id | holds? (measured numbers) | kind: oversight / owner's rule / test data / platform limit | fixed? (commit).
   Fixes every oversight, rebuilds, re-shoots, and goes to round N+1.
4. Done when a round's findings hold nothing real (every row is owner's rule, test data or platform limit,
   each with its reason). Write X-final.md: the remaining differences and why each stays.

## Rules every tab follows
- The owner's rule: where both have a feature, the artifact wins. App-only features stay (restyled), never
  removed. Test data differences (names, ages, ticket prefixes, plain shells instead of agents) aren't bugs.
- A picture-only finding is a lead, not a verdict: measure before fixing. (Earlier: 2 of 11 held on the pin,
  5 of 6 on the canvas.) Compare colors in sRGB; app shots may carry a Display P3 profile.
- Gemini tabs never edit code or the repo; they only write their findings files here.
- Claude tabs: work in this worktree, branch wex-artifact-port. Commit only your own files:
  `git add <paths>; git commit` (never `git add -A`, never stash, never reset). Titles:
  `lostty: orca: <what is now true>`, body ends with Co-Authored-By: Claude Opus 5.5 <noreply@anthropic.com>.
  Lint: `swiftlint lint --strict <files>`.
- Builds: one at a time in this worktree. Take the lock first:
  `/Users/lawliang/projectrepos/lostty/.claude/worktrees/wex-artifact-port/docs/superpowers/specs/2026-12-12-wex-artifact/tools/build-lock.sh macos/build.nu --configuration Debug` (it waits for the other tab).
- Test copies: `/Users/lawliang/projectrepos/lostty/.claude/worktrees/wex-artifact-port/docs/superpowers/specs/2026-12-12-wex-artifact/tools/app.sh <yourname> start /Users/lawliang/projectrepos/lostty/.claude/worktrees/wex-artifact-port` with your own name (finalA / finalB), and the
  rest of /Users/lawliang/projectrepos/lostty/.claude/worktrees/wex-artifact-port/docs/superpowers/specs/2026-12-12-wex-artifact/worker-brief.md "Testing your work" (screen queue for real clicks, AX by pid, never
  System Events, quit by menu, never kill -9, never a bare tmux kill-server).
- Deletions: never `rm -r`; queue them in /Users/lawliang/projectrepos/lostty/.claude/worktrees/wex-artifact-port/docs/superpowers/specs/2026-12-12-wex-artifact/pending-deletions.md (the owner approves at the end).
- Never touch /Applications/Lostty.app, install.sh, main, edition/orca, or push.

## Scores (the owner's ask: a test of whether a score can be trusted to steer loops; record, never use)
- Blind: never open scores/ or anyone's earlier score. Don't let a score change what you fix or when you stop.
- Each round, the Gemini tab and the Claude tab each write one file, scores/<area>-r<N>-<gemini|claude>.txt:
  line 1 \`<0-100>\`; line 2 the time (\`date +%H:%M\`); line 3 one sentence on why.
- The scale, the same every round:
  100 can't tell them apart at the same scale; 95 only sub-point offsets or 1-2 color levels;
  90 small visible differences a designer would spot side by side; 80 several visible differences or one
  missing small element; 70 a missing behavior or a clearly different element; below 70 a part looks or
  works differently.
- The Claude tab also writes, in its verdicts file, the count of findings that held up when measured
  (the ground truth the scores get checked against).
- Keep going until no differences are left, whatever any score says.
