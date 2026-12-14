# Deletions waiting for the owner's OK

Owner's rule (2026-12-12): never approve an `rm -rf` prompt, and never block work on one. Cancel it,
ask whether it's needed at all (write to a new name instead, or leave it). If it is needed, add a
row here with the exact command and literal paths, and carry on. The owner approves the list at the
end; drop rows that stopped being relevant before showing it.



Done with the owner's yes (2026-12-12): the pin, canvas, list and top builders' DerivedData and build folders (about 12 GB).

Done with the owner's yes (2026-12-12, second batch): every lane's test copy, the cards builder's caches,
the stray turn-view files and link, and the stray --help shots folder (about 36 GB). Queue is empty.
| wexkit finalB | `rm -rf /private/tmp/claude-501/s/928343410144/scratchpad/wexkit/finalB` | Test copies of the 'finalB' builder: app copies, scratch homes, tmux sockets | Frees disk; AGENTS.md asks test copies to be cleaned | None: nothing in it is used after the run; the scratchpad is temporary anyway | yes |
| wexkit scaleB | `rm -rf /private/tmp/claude-501/s/928343410144/scratchpad/wexkit/scaleB` | Test copies of the 'scaleB' builder: app copies, scratch homes, tmux sockets | Frees disk; AGENTS.md asks test copies to be cleaned | None: nothing in it is used after the run; the scratchpad is temporary anyway | yes |
| Old Beta app icon | `rm -r /Users/lawliang/projectrepos/lostty/.claude/worktrees/wex-artifact-port/macos/Assets.xcassets/LosttyMacBetaIcon.appiconset` (then commit) | Wex Beta now uses the Wex icon; nothing names this set any more | Removes the old axolotl Beta art from the app | None: install.sh and release.sh no longer use it | yes |
| Icon check app copy | `rm -r /private/tmp/claude-501/s/928343410144/scratchpad/icon/IconCheck.app` | The copy I made to read the icon macOS shows | Frees disk | None: the check is done | yes |
