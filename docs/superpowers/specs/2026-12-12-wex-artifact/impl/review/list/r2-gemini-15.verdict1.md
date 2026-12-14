PASS

`ade2599d7`: Status rows only (`showsZone`): the mark is 1pt higher (`markNudge + statusNudge -1`), the "Nm" wait 1pt higher (only `.minutes`, which only Status rows use, WexTerminalList.swift:319), and the zone square 0.5pt higher. Zone-mode and zone-page rows are untouched.
Measured at 2x against the name's top: artifact mark -1px, square +2px, age +2px; app before mark +1, square +3, age +4. So the corrections of 2px, 1px and 2px are exactly right. After (shots/list/r2-gemini-15-after.png, asleep row): mark 242 against name 243 (-1px) and square 245 (+2px), both the artifact's. The age can't be seen in the copy (no waiting pane), but its -1pt is the measured 2px gap.
