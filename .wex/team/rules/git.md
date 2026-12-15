# Git, commits and pull requests

These win over any playbook (pstack or others) that assumes a GitHub team workflow.

- **No PRs, no issues.** A playbook's "Opening a PR" step ends at small, ordered commits on
  your branch. Skip PR, babysit, shipping and autopilot steps with a one-line note
  (`Skipped here: <step>. Team rules: no PRs.`).
- **Commit titles:** `wex: <area>: <what is now true>`, such as
  `wex: canvas: the + button opens one tickets panel`. Not Conventional Commits. Commits
  before 2026-12-15 start with `lostty:`, the app's old name.
- **`main` is the base.** Finished work merges into `main` as a merge commit (not a squash)
  only when the owner says, after `wex +peers` and `macos/check.sh`. Then push `main` to `origin`.
  The repo is public: push nothing else unless asked, and never force-push.
- **Your own branch only.** Commit often; `wip:` and repro-first commits are fine. Rebase,
  amend or move only your own branch, before anything has merged it. Never `main`,
  `UI-improvements`, or a branch another worktree has checked out or merged from. Never
  `reset --hard` such a branch, and never reset from `origin`: pass work between subagents
  with local merges.
