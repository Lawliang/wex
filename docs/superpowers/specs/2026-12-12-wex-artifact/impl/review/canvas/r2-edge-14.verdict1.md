PASS

74af5875c names a new agent `<recipe lowercased> <N+1>`, matching index.html:723-731 (`kind.toLowerCase()+' '+(taken.length+1)`).
The count also matches the artifact's:
- `taken` = allPanes in the card's innermost zone (index.html:268 zoneOf, :311 allPanes). Those are cards' own panes; helpers are separate.
- The app counts `WexSnapshot.mainPanes` (no stacked helpers) of cards whose `model.zone(for:)` (the sub-zone first) equals the target zone.
The after shot shows wex's side menu and sharpen, then 'worker 3': correct.
The name reaches `claude --name` (card header, search) and the row until a claim, a recap or a real Claude title arrives. That is the "until the agent names itself" part of the decision.
The Core hook (CanvasController+Agents.swift) is 2 lines. The WexMenuModel touch is 4 lines and flagged as another lane's file.
Notes, not fails:
- `WexNewAgentName.byPane` is in memory only. After a relaunch, an agent that never named itself falls back to `agent?.name`.
- The hand-over to the agent's own title wasn't seen live (no claude on the test copy's PATH). I checked it by reading `shown()`.
