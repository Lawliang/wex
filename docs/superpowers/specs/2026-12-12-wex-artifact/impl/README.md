# wex fixes from the owner's review board: how lanes work

The owner reviewed 145 differences between the wex artifact and the app (board:
https://claude.ai/artifact/Vw8c2kiViddhw9NkwFf5Lz) and decided each. 92 need work, split into 7 lanes
(`lane-*.md`). Each lane has one Claude implementer and one Gemini reviewer tab.

Paths below are relative to the worktree `/Users/lawliang/projectrepos/lostty/.claude/worktrees/wex-artifact-port`
(branch `wex-artifact-port`, Orca edition). SPEC = `docs/superpowers/specs/2026-12-12-wex-artifact`.
The artifact: `SPEC/index.html` (CSS at the top has exact values; the script has the behavior).

## Implementer loop (Claude)

For each item in your lane file, in order:
1. Read the item. The **Decision** line is the owner's ruling: do exactly that, nothing more. "Match the
   artifact" means the artifact's value 1:1 (read it in `SPEC/index.html`). "Keep … restyle" means keep the
   feature and restyle it to the wex palette and flat look.
2. Change the code. Edition code lives in `macos/Sources/Editions/Orca/` (wex parts in `Orca/Wex/`). Touch Core
   files only where a hook is needed, keep that small. Stay inside your lane's files; if an item needs a file
   another lane owns, do the smallest change and say so in the review request.
3. Build through the shared lock, from the worktree root:
   `SPEC/tools/build-lock.sh macos/build.nu --configuration Debug`
   If it fails in a file you didn't touch, another lane is mid-edit: wait a minute and retry. Never edit their
   files to fix their error.
4. Verify it yourself: read the result in code and, for anything visible, look at it in your own test copy:
   `SPEC/tools/app.sh <lane> start /Users/lawliang/projectrepos/lostty/.claude/worktrees/wex-artifact-port`
   then `SPEC/tools/app.sh <lane> shot <png>` (window capture by pid). Restart the copy after each build
   (`app.sh <lane> quit`, then start). A window covered by others can draw stale: if a shot looks stale, say so
   rather than guess. Drive it only by AX (`app.sh <lane> ax …`) or its tmux (`app.sh <lane> tmux …`), never
   keystrokes or clicks into the screen: the owner is using this Mac. Quit your copy when your lane is done.
5. Commit only your files: `git commit -m "lostty: orca: <what is now true> (<item id>)" -- <path> <path>`.
   One item, one commit. If git says index.lock exists, wait a few seconds and retry. Don't touch
   `macos/Sources/Editions/Orca/README.md` (the lead updates it at the end).
6. Ask for review: write `SPEC/impl/review/<lane>/<id>.ready1.md` (round 1; a fix after a FAIL is `.ready2.md`, …)
   with: the commit hash(es), the decision, what you changed in one or two lines, the artifact's value (with
   index.html line numbers), the before crops (from your lane file), your after shot path if any (save shots in
   `SPEC/impl/shots/<lane>/<id>-after.png`, crop the same region as the before crop), and anything you could not
   verify.
7. Don't wait: go to the next item. Between items, check `SPEC/impl/review/<lane>/` for verdicts
   (`<id>.verdict<N>.md`, first line PASS or FAIL). For a FAIL: if the reviewer is right, fix it and write
   `.ready<N+1>.md`; if not, write `.ready<N+1>.md` explaining why with evidence. After two rounds on one item,
   stop arguing and list it in your final note.

When every item has a PASS (or is listed as disputed), write `SPEC/impl/<lane>-final.md` (a table: id, commits,
verdict, one line), quit your test copy, then create `SPEC/impl/<lane>.done`.

## Reviewer loop (Gemini)

Every 30 seconds (a shell loop with sleep 30), look in `SPEC/impl/review/<lane>/` for a `<id>.ready<N>.md` that has
no `<id>.verdict<N>.md` yet. For each: read it, run `git show <hash>` for each commit, open the before crops and any
after shot, and check the change against the item's Decision in `SPEC/impl/lane-<lane>.md` and the artifact
(`SPEC/index.html`: exact CSS values and script behavior). Write `<id>.verdict<N>.md`: first line exactly `PASS` or
`FAIL`, then why in a few lines; for a FAIL, what exactly is wrong and the value it should be. Judge only that
item's decision. Stop when `SPEC/impl/<lane>.done` exists and every ready file has a verdict; then append your
sign-off or objections to `SPEC/impl/<lane>-final.md`.

Reviewers never edit code or any file outside `SPEC/impl/review/`, and never run rm.

## Everyone

- Deleting: never run `rm -rf`, and never let a deletion block work. If something truly must go, add a row to
  `SPEC/pending-deletions.md` (What | Command with literal paths | Why | Pros | Cons | Still needed?) and carry on.
- Never quit, kill or install over `/Applications/Lostty.app`; never run `macos/install.sh`; never merge or push.
- Kill a test tmux server only through `app.sh <lane> quit` (it uses the full socket path). Never `kill -9`.
