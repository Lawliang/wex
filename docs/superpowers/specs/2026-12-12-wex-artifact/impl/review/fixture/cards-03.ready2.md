# cards-03 ready (round 2)

- Commits: 203a3b235 (c6's box on screen from launch), de1ae4e94 (box colors).
- Fixed in the test data:
  - c6 now draws its question box too. A copy under other windows stops drawing a few seconds after launch, so the
    box printed at T-270 never showed. Now the box is printed at launch, and a concealed working line (SGR 8:
    tmux and the app's working-line check read it, the card doesn't draw it) keeps c6 reading as working until its
    question hook at T-270, which also erases that line. Result: 'Waiting 4m' and its box, 'Waiting 12m' on c2.
  - The box border is the artifact's rgba(224,162,58,.45) over #121015 = #6F5226 (24-bit), the inside has the 5%
    amber fill over #121015 = #1C1717, corners rounded (╭╮╰╯). '❯ 1.' stays amber (ANSI 3), the hint dim.
- After: SPEC/impl/shots/fixture/cards-03-after.png (same crop as before, c2, timed copy fx/shoot5), and
  SPEC/impl/shots/fixture/cards-03-c2-c6.png (c2 and c6 whole cards, timed: Waiting 12m / Waiting 4m).
- Argued, not done: restyling real Claude's AskUserQuestion box via the turn-view mod. The turn-view design leaves
  questions alone: docs/superpowers/specs/2026-12-11-lostty-turn-view-design.md:199, "Permission prompts, questions,
  plans, to-dos | Claude Code's own, untouched". Changing that is a mod change outside this lane (no app or mod code
  here; the owner ruled this lane data alignment). For the lead to route.
- Not possible with terminal cells: the 8px radius, the 8x12 padding and the 3px gaps; the box is cell-aligned.
