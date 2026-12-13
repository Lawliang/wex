PASS

- `OrcaBottomBar.swift` (`8072eae3b`) adds `OrcaBottomBar.memory` with the same `999.5 MiB` threshold as `PaneResourceMath.memory`, formatted as `"\(Int(mib.rounded())) MB"` and `"%.1f GB"` without touching Core.
- Verified in `r2-edge-10-after.png`: renders `1 MB` matching `index.html:504`'s space + `MB` format.
