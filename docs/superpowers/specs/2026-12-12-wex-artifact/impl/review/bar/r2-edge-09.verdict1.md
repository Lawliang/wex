PASS

- `OrcaBottomBar.swift` (`7a157f3f1`) formats context readings with `OrcaBottomBar.thousands` (lowercased `ClaudeUsageFormat.thousands`), leaving Core's formatter untouched.
- Verified in `r2-edge-09-after.png`: renders `70k / 167k` with lowercase `k`, matching `index.html:504`.
