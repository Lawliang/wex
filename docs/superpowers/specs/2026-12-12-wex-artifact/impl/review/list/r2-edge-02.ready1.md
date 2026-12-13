# r2-edge-02 ready (round 1)
- Commit: c05972eb0
- Decision: Use the agent's name ('Claude') in both.
- Change: WexMenuModel's name fallback for a pane with no override, row title, or topic is now `agent?.name ?? "zsh"` (was "agent" / "zsh"), the same fallback as the card header's title (OrcaStack.swift title(of:royal:agent:), `topic.isEmpty ? agent?.name ?? "zsh" : topic`). The snapshot's name feeds the row, search and the Ask prompt, so all of them now say Claude / Codex / Gemini.
- Artifact: one name, p.name, for the row, card header, search and map (index.html:442, 664).
- Not verified on screen: the fixture's panes all have titles; checked in code; built.
