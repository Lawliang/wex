# r2-edge-15 ready (round 1)
- Commit: c860e6c26
- Decision: Reserve the branch line's room while it loads.
- Change: when the zone has a start folder, the page always draws the branch line: "⎇ <branch>" once git answers, an empty line of the same height (meta's minHeight 16.2 + 2 + 2) until then, so the folder line, brief and everything under them no longer move down when the branch arrives. A folder that isn't a git repo keeps the empty line (the artifact always has both lines). A zone with no folder still shows neither; the brief box is r2-gemini-17.
- Artifact: both .meta lines always, '⎇ <branch>' then the folder (index.html:703).
- Verified: built; the wex page's text rows in the copy are unchanged after the branch loads (same rows as r2-edge-05's check). The loading moment itself is too short to catch in a shot (git answers in a few ms here).
