# r2-edge-10 ready (round 1)

- Commit: 8072eae3b
- Decision: Match the artifact: '412 MB', '1.2 GB'.
- Changed: OrcaBottomBar RAM reading uses a new `OrcaBottomBar.memory`: same math as PaneResourceMath.memory,
  written "412 MB" under 999.5 MiB, then "1.2 GB". Core's formatter unchanged (the classic bar keeps "412M").
- Artifact: index.html:504 `'412 MB'`.
- After: SPEC/impl/shots/bar/r2-edge-10-after.png (the fixture's pane holds only a sleep: "1 MB").
- Not verified live: the GB branch (no pane that large); read in code.
