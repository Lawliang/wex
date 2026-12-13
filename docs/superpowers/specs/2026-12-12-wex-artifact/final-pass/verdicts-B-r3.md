# Area B, round 3: verdicts

Held up: **1** (C-49, both parts). Fixed in `lostty: orca: a card header's smoke holds still while the canvas moves and for 180 ms after, as wex's`.

| ID | Holds? (measured) | Kind | Fixed? |
|---|---|---|---|
| C-49 (1) no pause after a move | Yes. wex `smokeTick`: a header skips step and redraw unless `now - lastMove > 180` (`lastMove` set in every `apply()`). The app ticked headers every frame. | oversight | Yes: the header compares `CanvasScrollView.shownRect` each tick; on a change it notes the time and skips ticks until 180 ms have passed |
| C-49 (2) screenZoom read magnification | Yes: `enclosingScrollView?.magnification`, which lags the drawn zoom mid-pinch and mid-glide | oversight | Yes: `CanvasSelectionRing.shownZoom(of:)` |

Live check: not done. The owner's Lostty Beta window is full screen and frontmost, so my test copy is covered and draws nothing (the canvas also takes no pid-posted scrolls while covered). AX raise can't lift it above the active app, and activating it would take the owner's keyboard focus. Built, linted; the logic matches wex line for line.
