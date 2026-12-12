# Area A (side menu): final

Stopped after round 2: no finding held up. Fix commits: 6b889f82a (behaviors), f76cb7eff (flashes, placement,
New agent button).

## Differences that remain

| difference | kind | why |
|---|---|---|
| Traffic lights are macOS's own (shaded) vs the artifact's flat dots | platform limit | the window buttons are AppKit's |
| Waiting ages 1m vs 4m/12m | test data | the fake panes started a minute ago |
| "canvas pan perf" is waiting, not asleep; no Asleep group in Status | test data | asleep needs a real Claude conversation that went quiet |
| No branch line ("lostty/main") on the zone page | test data | the test home's folder isn't a git repo |
| No "manager" pill; zone page lists 2 terminals vs the artifact's 2 with one manager | test data | the fixture has no manager agent |
| Ticket prefix WE vs LT in the zone page header | test data | the prefix comes from the fixture's zone name |
| Third search suggestion "What’s blocked?" vs "How does sleep work?" | test data | the artifact's question is about its own sample cards |
| Cards show "No agent" and plain shells | test data | fake panes, not agents (a real `claude` is killed on this Mac) |
| New cards are 740×700 vs 420×300 | owner's rule | the canvas slice's card-size decision (inventory C7) |
| Folded zones are remembered across launches | owner's rule | app-only memory, kept |
| Pan lands cards at the same center but a different height | owner's rule | follows from the card sizes above |

## How it was checked

Artifact LEFT, app RIGHT at 2x for a02, a03, a04, a06, a07 (tile and block), a08, a09; colors compared in sRGB.
Flashes, toasts, Esc, scope and placement were driven live on a Debug test copy (AX presses, one real click for the
zone header) and measured from window captures.


## Gemini tab A sign-off

Signed off — no objections. All 8 Round 2 side-by-side shots (`A-r2-a02` through `A-r2-a09`) match the artifact's CSS and layout within `0.0–0.5pt` and `0–1` sRGB levels after Display P3 normalization (including the block `WEX` logo at `40.0×12.0pt`, minimap focus ring and viewport framing, and the `39.0pt` `New agent in wex` button with `3/2pt` dashes). Every remaining difference listed above is accurately classified as platform limit, test data, or owner's rule.
