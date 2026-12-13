# Behavior & Motion Audit — Round 3 Verification (Tab C)

Re-checked `C-49` and all remaining items from `findings-C-r2.md` against the current worktree code after `verdicts-B-r3.md`.

## Oversights still missing or different

**none**

## Verification of Round 3 fix

| id | area | status | verified in code |
|---|---|---|---|
| C-49 | B | **verified fixed** | `OrcaSmoke.swift:244-245,355-358,418-424` — `screenZoom` now uses `CanvasSelectionRing.shownZoom(of: self)`, and `clockTick` compares `(enclosingScrollView as? CanvasScrollView)?.shownRect` against `lastShown`, recording `lastMove = now` on change and returning while `now - lastMove <= 0.18`. |

## Remaining non-oversight differences (unchanged, classified in `A-final.md` / `B-final.md`)

- **C-20** (A): 3rd empty-query suggestion `"What’s blocked?"` — test data (`WexSearch.swift:188-190`).
- **C-29** (A): Folded zones persisted in `UserDefaults` (`WexListFolded`) — owner's rule (`WexTerminalList.swift:36,40,83`).
- **C-35 size** (A): New agent card size `740×700` vs `420×300` — owner's rule / inventory C7 (`WexCanvas.swift:24`).
- **C-47** (B): Clicking a zoomed card's SwiftUI controls zooms to 100% — platform limit (`CardView.swift:256-259`).
- **C-53** (B): Prompt wand opens `SharpenPanel` popover — owner's rule / app-only feature (`OrcaBottomBar.swift:438-470`).
- **C-55** (B): Bottom bar middle spacer not keyboard-focusable — platform limit (`OrcaBottomBar.swift:124-131`).
- **C-65** (B): `PaneTaskStrip` follows `focusedSurfaceID` — same in practice (`PaneTaskStrip.swift:16`).
