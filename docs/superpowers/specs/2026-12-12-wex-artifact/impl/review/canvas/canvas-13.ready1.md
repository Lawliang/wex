# canvas-13 ready (round 1)

- Commit: a04309013
- Decision: Drop it: the minimap shows the zoom.
- Change: CanvasSurfaceView no longer makes, adds, pins or updates the zoom meter; `CanvasZoomMeter.swift`
  (CanvasZoomMeterState + CanvasZoomMeter) and its test (`meterReadsThePercent`) are deleted. The minimap's percent is untouched.
- Artifact: zoom shows only as the minimap's '60%' (index.html:111 #mpct, :285 drawMini); no meter anywhere.
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-13-artifact.png,
  /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-13-app.png
- After: SPEC/impl/shots/canvas/canvas-13-after.png (top right, taken right after Window › Canvas View › Zoom to Fit via AX).
- Not verified live: Zoom to Fit didn't visibly change the zoom in that shot (it stayed 60%), so the shot shows no meter but
  doesn't prove a zoom happened. The code has no meter view left to show.
