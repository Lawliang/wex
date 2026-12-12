# Deletions waiting for the owner's OK

Owner's rule (2026-12-12): never approve an `rm -rf` prompt, and never block work on one. Cancel it,
ask whether it's needed at all (write to a new name instead, or leave it). If it is needed, add a
row here with the exact command and literal paths, and carry on. The owner approves the list at the
end; drop rows that stopped being relevant before showing it.

| What | Command | Why (summary) | Pros | Cons | Still needed? |
|---|---|---|---|---|---|
| wexkit pin | `rm -rf /private/tmp/claude-501/s/928343410144/scratchpad/wexkit/pin` | Test copies of the 'pin' builder: app copies, scratch homes, tmux sockets | Frees disk; AGENTS.md asks test copies to be cleaned | None: nothing in it is used after the run; the scratchpad is temporary anyway | yes |
| wexkit canvas | `rm -rf /private/tmp/claude-501/s/928343410144/scratchpad/wexkit/canvas` | Test copies of the 'canvas' builder: app copies, scratch homes, tmux sockets | Frees disk; AGENTS.md asks test copies to be cleaned | None: nothing in it is used after the run; the scratchpad is temporary anyway | yes |
| Cards builder's stopped test build | `rm -rf /private/tmp/claude-501/s/928343410144/scratchpad/cards/dd` | A bar-test xcodebuild (own derivedData) stopped half way when the disk warning came (2.4 GB) | Frees 2.4 GB at once | None: a partial cache nothing uses | yes |
| wexkit cards | `rm -rf /private/tmp/claude-501/s/928343410144/scratchpad/wexkit/cards` | Test copies of the 'cards' builder: app copies, scratch homes, tmux sockets | Frees disk; AGENTS.md asks test copies to be cleaned | None once the cards test copy is quit | yes |
| Cards builder's Xcode cache | `rm -rf ~/Library/Developer/Xcode/DerivedData/Lostty-gdtfqymqnmoxodhavyvuaroyjvye` | The finished cards builder's DerivedData (1.8 GB); its work is merged | Frees 1.8 GB | None: rebuildable | yes |
| Cards builder's build folder | `rm -rf /Users/lawliang/projectrepos/lostty/.claude/worktrees/wex-cards/macos/build` | The finished cards builder's app build (1 GB) | Frees 1 GB | None: rebuildable | yes |
| wexkit list | `rm -rf /private/tmp/claude-501/s/928343410144/scratchpad/wexkit/list` | Test copies of the 'list' builder: app copies, scratch homes, tmux sockets | Frees disk; AGENTS.md asks test copies to be cleaned | None: nothing in it is used after the run; the scratchpad is temporary anyway | yes |
| pin stray link | `unlink "/Users/lawliang/Library/Application Support/Lostty/turn-view/asks/asks"` | A symlink the pin builder's test script made by mistake inside the real turn-view asks folder, pointing at that folder itself | Tidies the real folder | None: the app reads only <pane>.jsonl files there, so it is harmless if left | yes |
| pin test turn file | `unlink "/Users/lawliang/Library/Application Support/Lostty/turn-view/asks/273CDD1A-1F09-4784-948D-D54037A4C76E.jsonl.gone"` | The pin builder's last test turn: the hook wrote it into the real turn-view folder for a test pane that no longer exists | Tidies the real folder | None: no pane has that id | yes |
| wexkit top | `rm -rf /private/tmp/claude-501/s/928343410144/scratchpad/wexkit/top` | Test copies of the 'top' builder: app copies, scratch homes, tmux sockets | Frees disk; AGENTS.md asks test copies to be cleaned | None: nothing in it is used after the run; the scratchpad is temporary anyway | yes |


Done with the owner's yes (2026-12-12): the pin, canvas, list and top builders' DerivedData and build folders (about 12 GB).| wexkit finalB | `rm -rf /private/tmp/claude-501/s/928343410144/scratchpad/wexkit/finalB` | Test copies of the 'finalB' builder: app copies, scratch homes, tmux sockets | Frees disk; AGENTS.md asks test copies to be cleaned | None: nothing in it is used after the run; the scratchpad is temporary anyway | yes |
| wexkit finalA | `rm -rf /private/tmp/claude-501/s/928343410144/scratchpad/wexkit/finalA` | Test copies of the 'finalA' builder: app copies, scratch homes, tmux sockets | Frees disk; AGENTS.md asks test copies to be cleaned | None: nothing in it is used after the run; the scratchpad is temporary anyway | yes |
