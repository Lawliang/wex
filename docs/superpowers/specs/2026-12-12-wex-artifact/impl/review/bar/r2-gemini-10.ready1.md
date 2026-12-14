# r2-gemini-10 ready (round 1)

- Commit: 10baf017e
- Decision: Match the artifact: use each module's own icon.
- Changed: OrcaBarPill.icon: model, wand, context (pie), ram (stick), and cpu; usage keeps the CPU chip, as
  wex's `ART.usage=ART.cpu`. All at wex's pill stroke 1.25 × 20/16 (CPU was 1.2 × 20/16). The 78 → 66 width
  this item also mentions is r2-css-23 (bd9dd27bb).
- Artifact: index.html:478-482 ART, :553 `art(m,20,1.25*20/16)`.
- After: SPEC/impl/shots/bar/r2-gemini-10-after.png (pills Usage, Context window, CPU, RAM at 60% zoom).
