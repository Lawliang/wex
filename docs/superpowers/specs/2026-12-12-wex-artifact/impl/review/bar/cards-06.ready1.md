# cards-06 ready (round 1)

- Commit: 32fb35e9d
- Decision: Match: turn Sharpen on for new Claude panes. Owner's note: make on/off easier to tell than the highlight alone.
- Changed:
  - New `OrcaSharpenDefault` (Orca/OrcaSharpenDefault.swift), started with the other Orca agent services
    (one line in OrcaQuietBadge.swift `OrcaAgentState.start`): the first time a pane reports a Claude session
    (`ClaudeUsageRuntime.sessions`) it calls `PaneSharpens.setOn(true)`; the pane is recorded in
    `editions/orca/sharpen-seen.json`, so a pane the owner switched off stays off. Core's Sharpener untouched.
  - Off look (owner's note): the wand is struck through (a slash with a gap cut around it, `OrcaWandIcon`) and the
    label is #A39BA9; on stays the artifact's lit #E8E2EE wand with no slash. Non-Claude panes keep the dim
    .55 look, no slash.
  - `OrcaBarAction` got `.accessibilityAction` so VoiceOver/AX press opens it (needed to drive the switch by AX).
- Artifact: index.html:493 `if(p.sharpen==null)p.sharpen=agent==='claude'`; :501-503 `.lit` → `.cf .act.lit{color:#E8E2EE}` (:154).
- Before: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-06-artifact.png,
  /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-06-app.png
- After: SPEC/impl/shots/bar/cards-06-after.png (top: a fresh fake-Claude pane, lit by default; bottom: the same
  bar after switching Sharpen off in its panel, by AX). Verified the `on/` files appear for each new session and
  `sharpen-seen.json` lists them.
- Not verified: a real `claude` run (fake LOSTTY_USAGE reports in the test copy). Existing Claude panes get Sharpen
  on once, the first time this build sees them (the app can't tell an old pane from a new one).
