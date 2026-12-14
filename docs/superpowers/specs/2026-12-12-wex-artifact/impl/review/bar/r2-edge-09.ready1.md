# r2-edge-09 ready (round 1)

- Commit: 7a157f3f1
- Decision: Match the artifact: lowercase k.
- Changed: OrcaBottomBar context reading uses a new `OrcaBottomBar.thousands` (Core's
  `ClaudeUsageFormat.thousands` lowercased), so "41k / 160k". Core's formatter (phone and the classic bar) unchanged.
- Artifact: index.html:504 `'41k / 160k'`.
- After: SPEC/impl/shots/bar/r2-edge-09-after.png (test copy, fixture card c4: "70k / 167k").
