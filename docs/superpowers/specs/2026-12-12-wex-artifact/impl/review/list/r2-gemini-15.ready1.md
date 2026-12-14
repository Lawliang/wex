# r2-gemini-15 ready (round 1)
- Commit: ade2599d7
- Decision: Match the artifact: drop the extra nudge in Status rows.
- Change: in Status rows only (WexPaneRow with showsZone), the mark moves up 1pt (markNudge 0.5 + statusNudge -1), the wait ("12m") up 1pt, the zone square up 0.5pt. Zone-mode rows unchanged (they already line up).
- Artifact (2x, from the lane's before crops): mark 321-344, name 323-345, age 324-339; app before: mark 323-346, age 326-341, square 1px lower. Measured on the crops: artifact Status rows draw the mark 2px above the name's top, Zone rows level with it (side-02-artifact.png), so the artifact itself sits Status marks a point higher.
- Verified in the copy at 2x (Status mode, the asleep 'canvas pan perf' row, same rows before and after): mark 494→492 (up 2px), square 496→495 (up 1px), name 494→494 (unchanged). impl/shots/list/r2-gemini-15-after.png
- Not verified on screen: the wait's "Nm" text (the copy has no waiting terminal).
