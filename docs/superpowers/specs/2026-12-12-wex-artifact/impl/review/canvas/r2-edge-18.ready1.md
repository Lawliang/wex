# r2-edge-18 ready (round 1)

- Commit: 300434fe8
- Decision: Show 'Untitled' on the canvas label too.
- Change: new `CanvasZone.shownName` (CanvasZoneView.swift): the name, or "Untitled" when empty, the side menu's word
  (WexMenuModel.swift:148). The canvas label uses it for the zone and, on a sub-zone, its project ("Untitled › Canvas").
- Artifact: every zone has a name, no empty case (index.html:236-241); the label is square + (parent ›) name (index.html:274).
- Before crops: none (behavior).
- Not verified live: the test fixture has no nameless zone, and renaming one needs the zone settings popover's text field,
  which I can't type into without keystrokes. Read in code: `label.show(parent.map { "\($0) › \(zone.shownName)" } ?? zone.shownName, …)`
  with `parent` passed as `parent.map(\.shownName)`. The card header and other places are left as they were (the decision names
  the canvas label only).
