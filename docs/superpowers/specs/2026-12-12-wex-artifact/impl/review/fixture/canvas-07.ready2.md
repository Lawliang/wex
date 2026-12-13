# canvas-07 ready (round 2): argued, no change

- Commit: none new (c68c8f7c8, fd8f168ac set the test copy's saved view).
- Argument: this lane changes no app code. The lead's brief for the fixture lane: "you change no app code. ... The owner
  ruled: 'it's a mock data alignment issue, not a UI issue', so whatever each item's Decision line says, your job is to
  make the test copy's data match the artifact's sample data". The test copy now opens at the artifact's view
  (zoom 0.6 on world (1000, 710), c1 focused), so app and artifact compare one to one.
- The first-launch half (no saved view: zoom 0.6 instead of 1) is a one-line app change in
  `CanvasController.placeIfNeeded()` (`pendingView ?? (CanvasModel.middle, 1)` -> 0.6). It belongs to the canvas
  lane (Core file), which has finished (canvas.done). Lead: hand it there, or rule it out.
- After: SPEC/impl/shots/fixture/canvas-07-after.png (unchanged).
