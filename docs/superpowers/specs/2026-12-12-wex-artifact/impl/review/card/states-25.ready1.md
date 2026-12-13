# states-25 ready (round 1)

- Commit: 4d2fb8579
- Decision: Add .help to each mark.
- Change (PaneTaskRows.swift, Core): the mark's name ("Working", "Done", "Failed", "Maybe stuck", "Waiting", "Stopped",
  same rules as before) is now one function; it stays the mark's accessibility label and, in the Lostty window style
  only (`LosttyWindowStyle.isMockup`), becomes the mark's own `.help`. SwiftUI's inner `.help` wins over the row's
  tooltip while the pointer is on the mark. Other window styles are unchanged (no tooltip).
- Artifact: index.html:627-630, `tkMark`: title="Maybe stuck" / "Waiting" / "Working" / "Done" / "Failed" / "Stopped".
- Before crops: none (behavior).
- Not verified on screen: a tooltip needs a real pointer hover, and the owner is using this Mac. Built; read in code.
