# r2-edge-14 ready (round 1)

- Commit: 74af5875c
- Decision: Match the artifact: 'worker 3' until the agent names itself.
- Change: `newAgent` (CanvasController+Agents.swift) names the agent `<recipe lowercased> <N+1>`, N = the terminals the side
  menu lists in that zone (each card's own panes, no stacked helpers; `WexNewAgentName.terminals`). The name goes to
  `claude --name` (so Claude's session, and the card header that reads it, carry it) and to `WexNewAgentName`, which the side
  menu row (WexMenuModel.swift, the list/fixture lanes' file: 4 lines) shows until the agent names itself: a claim, a recap,
  or a Claude title (✳/spinner) with a topic other than "Claude Code". Search reads the same row names.
- Artifact: index.html:723-731 newAgent: `name: kind.toLowerCase()+' '+(taken.length+1)`, taken = the zone's panes.
- Before crops: none (behavior).
- After: SPEC/impl/shots/canvas/r2-edge-14-after.png: + › New Agent › Worker (via AX) in wex, whose rows are side menu and
  sharpen, adds the row 'worker 3'.
- Not verified: the card header's name and the hand-over to the agent's own title, since the test copy has no `claude` on its
  PATH (the card shows a shell with 'command not found'). No real agent was started (no tokens).
