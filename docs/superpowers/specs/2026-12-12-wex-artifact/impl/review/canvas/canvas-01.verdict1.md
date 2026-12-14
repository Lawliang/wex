PASS

Commit `3c32a5bc6` removes `OrcaZoneRollup` from `CanvasZoneTitle` and `CanvasAttentionViews.swift`, and hides the folder caption on top-level project zones (`caption.isHidden = !isDomain`), leaving sub-zone briefs for `canvas-02`. The after screenshot (`canvas-01-after.png`) matches `canvas-01-artifact.png` and `index.html:119, 274`: top-level zone label renders the colored square and zone name (`■ wex`) only.
