# r2-css-15 ready (round 1)

- Commit: c4a12b235
- Decision: Match the artifact: left-align.
- Changed (OrcaBarPills): the "Drag to add" overlay sits at the pill's bottom-leading corner and its 110pt box
  aligns text top-leading, so it starts at the pill's left edge, 3pt under it (padding-top 3 kept).
- Artifact: index.html:173 `.pl em{position:absolute;left:0;top:100%;padding-top:3px}`.
- Not verified live: it shows on hover only (no pointer use allowed); read in code.
