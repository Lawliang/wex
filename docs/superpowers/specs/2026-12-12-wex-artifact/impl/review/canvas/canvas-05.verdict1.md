FAIL

The flat shelf (`WexFlatPanel`), flat squircle tiles (`rgba(244,241,246,.07)`), removed gradients/rim/shadows, and hairline track all look great.

One palette slip: `UsageDockGauge` (`macos/Sources/Features/Canvas/CanvasDock.swift:443`) still passes `accent: .accentColor` to `ClaudeUsageBlocks.fill(for:accent:)`. In `canvas-05-after.png`, that renders the normal 36% usage arc in macOS's system accent color (coral red on this Mac) instead of wex's palette. Change `accent: .accentColor` to `accent: LosttyTheme.accent` (`#E5199C`, `index.html:8` `--accent` / `--a`).
