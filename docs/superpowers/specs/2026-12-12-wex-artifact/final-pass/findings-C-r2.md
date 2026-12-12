# Behavior & Motion Audit — Round 2 Verification (Tab C)

Re-checked every row marked fixed in `verdicts-A-r1.md` (12 rows) and `verdicts-B-r1.md` (6 rows) against the current worktree code after `A-final.md` and `B-final.md` landed.

## Summary

- **Verified fixed**: **17 of 18** rows marked fixed match the artifact's code and values.
- **Still partially different (1 oversight left)**: **C-49** (card header smoke does not pause for 180ms after pan/zoom, and `screenZoom` still reads `magnification` rather than `shownZoom`).
- **Remaining intentional differences (7 rows)**: all classified in `A-final.md` / `B-final.md` as owner's rule, platform limit, or test data.

---

## Still Missing or Different

| id | area | what the artifact does (values) | app: still different / missing | classification | file:line |
|---|---|---|---|---|---|
| C-49 | B | Card header smoke hides at `view.z < 0.45`, pauses while moving (`still = now - lastMove > 180ms`), and is disabled under `prefers-reduced-motion: reduce`. | **partially fixed**: Reduce Motion now draws no smoke (`if !reduceMotion`) and `< 0.45` hide now uses `shownZoom` — **still different**: (1) card header smoke does not pause for 180ms after pan/zoom; (2) `screenZoom` still reads `enclosingScrollView?.magnification` rather than `shownZoom` mid-pinch/glide. | remaining oversight | `OrcaSmoke.swift:54,350-353,397-423` |
| C-20 | A | Empty-query 3rd suggestion is `"How do deletes sync?"` (Berry) / `"How does sleep work?"` (others). | **different**: `"What’s blocked?"` (real-app adaptation vs sample-card question). | test data (`A-final.md`) | `WexSearch.swift:188-190` |
| C-29 | A | Folded zone state is in-memory only (`folded = new Set()`). | **different**: persisted across launches in `UserDefaults` (`WexListFolded`). | owner's rule (`A-final.md`) | `WexTerminalList.swift:36,40,83` |
| C-35 (size) | A | New agent card size is `420×300`. | **different**: `740×700` (`WexCanvas.agentCardSize`); placement grid, downward push, card flash, and toast are all now **same**. | owner's rule (`A-final.md`, inventory C7) | `WexCanvas.swift:24` |
| C-47 | B | Clicking a card focuses it without changing zoom. | **different**: clicking a zoomed card's SwiftUI chrome zooms to 100% (`CardView.mouseDown`). | platform limit (`B-final.md`) | `CardView.swift:256-259` |
| C-53 | B | Clicking `Prompt` (`wand`) on Claude toggles Sharpen directly. | **different**: opens `SharpenPanel` popover (toggle + latest messages). | owner's rule (`B-final.md`, `Orca/README.md`) | `OrcaBottomBar.swift:438-470` |
| C-55 | B | Bottom bar `.mid` spacer is keyboard-focusable (`tabindex="0"`, Enter/Space toggles edit). | **different**: spacer is not in AppKit's Tab key loop (only tap + accessibility action). | platform limit (`B-final.md`) | `OrcaBottomBar.swift:124-131` |
| C-65 | B | `taskStrip(c)` returns `null` when `c.tab != null \|\| c.folded`. | **different in code, same in practice**: `PaneTaskStrip` follows `focusedSurfaceID` (helper panes have no agent tasks; does not hide main pane's tasks when helpers are folded). | same in practice (`B-final.md`) | `PaneTaskStrip.swift:16`; `ExtensionSidebarLayout.swift:39` |

---

## Verification of Rows Marked Fixed (Round 1 → Round 2)

| id | area | status | verified in code |
|---|---|---|---|
| C-03 | A | **verified fixed** | `WexCanvasContent.swift:161-163` — `0.2s` with `CAMediaTimingFunction(controlPoints: 0.25, 0.1, 0.25, 1)` (CSS `ease`). |
| C-04 | A | **verified fixed** | `WexCanvasContent.swift:239,263` — plate and logo use `WexAskStyle.ease(0.2)`. |
| C-11 | A | **verified fixed** | `WexSearch.swift:107,118-121,164`, `WexCanvasContent.swift:53` — `autoScope` follows `list.page` on open until manually chosen. |
| C-13 | A | **verified fixed** | `WexSearch.swift:61-63,126,136,300,346-348` — `growNow` is `nil` under Reduce Motion; dropdown height/opacity/shadow use `WexAskStyle.ease` (`0.3s` + `0.08s`, `0.2s` + `0.12s`, `0.3s`). |
| C-18 | A | **verified fixed** | `WexSearch.swift:203-207`, `WexCanvasContent.swift:54-57` — result & source chip click closes Ask, selects & reveals row, pans, and flashes pane. |
| C-25 | A | **verified fixed** | `WexListRows.swift:327,367-386` — `WexZoneHeader` is `.focusable()`, draws 2pt accent ring on keyboard focus, handles Return/Space to pan, and reveals `›` on keyboard focus. |
| C-26 | A | **verified fixed** | `WexPaneFlash.swift:37-41,52-93`, `WexTerminalList.swift:106` — `wexFlash(zone:)` draws 4pt ring outside zone at 50% `#E8E2EE`, 0.38s delay, 1s fade (0–60% hold), skipped under Reduce Motion. |
| C-32 | A | **verified fixed** | `WexZonePage.swift:216` — clicking a ticket without a pane calls `list.toast("\(ticket.key) opens in the tickets panel")`. |
| C-34 | A | **verified fixed** | `WexCanvasContent.swift:68-71,80-83` — `Esc` closes `recipesOpen`; `leftMouseDown` outside `list.pageRect` closes `recipesOpen` (in addition to `WexZonePage` backdrop). |
| C-35 | A | **verified fixed** | `WexNewCardSpot.swift:7-54`, `CanvasController.swift:379-390`, `WexTerminalList.swift:141-149` — 40pt grid free spot (40pt pad, 20pt gap), else `wexGrowDown` shifts zones & cards below down and grows ancestors, pans, flashes card, and shows toast `"<recipe> started in <zone>"`. |
| C-36 | A | **verified fixed** | `WexTerminalList.swift:128`, `WexCanvasContent.swift:58` — `jump()` calls `closeAsk()`. |
| C-49 | B | **partial** | `OrcaSmoke.swift:54,350-353,397-423` — Reduce Motion (`if !reduceMotion`) and `shownZoom` `< 0.45` check fixed; 180ms pan/zoom pause and `screenZoom` using `shownZoom` still absent (see table above). |
| C-57 | B | **verified fixed** | `OrcaBottomBar.swift:587` — `OrcaBarTarget` breathes `.easeInOut(duration: 0.95).repeatForever(autoreverses: true)`. |
| C-58 | B | **verified fixed** | `OrcaBarEdit.swift:147,404` — drop hit zone uses `anchor.bounds.insetBy(dx: 0, dy: -6).contains(point)`; pill `DragGesture(minimumDistance: 4)`. |
| C-59 | B | **verified fixed** | `OrcaBarEdit.swift:391,397` — `"Drag to add"` slides from `-8pt` with `.timingCurve(0.25, 0.1, 0.25, 1, duration: 0.14)` (`ease`). |
| C-63 | B | **verified fixed** | `ExtensionSidebarModel.swift:160-161` — `openTask(_:)` toggles closed when `openTaskID == id`. |
| C-64 | B | **verified fixed** | `ExtensionSidebarModel.swift:168-173` — `closeTask()` leaves failed task rows in the strip until dismissed with `×`. |
| C-66 | A/B | **verified fixed** | `WexToast.swift:7-45`, `WexCanvasContent.swift:43,142,169` — centered 14pt from canvas top, `#211E26` fill, hairline border, radius 18, 12.5pt text, 0.2s `ease` fade, 2.2s duration. |
