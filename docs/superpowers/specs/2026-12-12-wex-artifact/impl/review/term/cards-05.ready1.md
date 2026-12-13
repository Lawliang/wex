# cards-05 ready (round 1)

- Commit: 4cb4bfe44
- Decision: Turn on Ghostty's font-thicken to match the weight; accept the 0.2pt cell. Owner: match 1:1 as close as possible.
- Artifact: 13px JetBrains Mono drawn by the browser (index.html:7 `--term-size:13px`, :134 `.pane{font:var(--term-size)/var(--term-cell) "JetBrains Mono"}`).

## What changed
`font-thicken = true` in the wex (Mockup) style's base Ghostty config (LosttyWindowStyle.mockupColors), under the
user's own config. Strength stays at Ghostty's maximum (255, the default): it is the closest to the artifact (below).
The cell stays 8.0pt, as the owner accepted (Ghostty cells are whole pixels: 15.6px can't be drawn).

## Measured (same text, same 60% zoom, only font-thicken toggled by a config reload in my test copy)
| | lit px (>150) | full-ink px (>200) |
|---|---|---|
| app, thicken off | 4821 | 864 |
| app, thicken on | 7573 | 2276 |
| ratio on/off | 1.57 | 2.6 |
| before crops: artifact / app | 1.58 | 4.3 |
So lit-pixel weight now matches the artifact's ratio; full-ink is closer but the browser is still a bit heavier
(max strength already).

## Shots
- Before: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-05-artifact.png,
  /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-05-app.png
- After: SPEC/impl/shots/term/cards-05-after.png (top: thicken off, bottom: on; c3 "zsh · build" text, since the
  fixture's c7 card was mid-change by the fixture lane when I shot).

## Not verified
- c7's exact lines (fixture in flux). Wrap columns are unchanged (cell width unchanged, as decided).
- Test window is covered by the owner's app; a temporary local line (not committed) makes it draw while hidden.
