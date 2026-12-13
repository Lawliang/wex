FAIL
The decision has two halves: keep restoring the last view (unchanged, fine) and FIRST LAUNCH AT 60%. The second half is not done: the ready file says so itself ("First launch at 60% with no saved session is app code ... not done here").
App code today: CanvasController.placeIfNeeded() uses `pendingView ?? (CanvasModel.middle, 1)`, so with no saved view the canvas still opens at zoom 1 (100%).
Should be: with no saved view, open at zoom 0.6 (index.html:271 view={x:-80,y:-80,z:.6}); the minimap then reads 60%. The fixture shot only shows a restored saved view at 0.6, not a first launch.
Do the smallest change (the fallback zoom 0.6, ideally in the Orca edition or a tiny hook) and say so if it touches a Core or another lane's file. Commits c68c8f7c8/fd8f168ac touch only tools/, so nothing else broke.
