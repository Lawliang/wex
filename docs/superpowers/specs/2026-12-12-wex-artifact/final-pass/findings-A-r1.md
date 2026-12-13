# Area A — Round 1 Findings (Gemini tab A)

Reviewed all 8 side-by-side shots (`shots/A-r1-*.png`, artifact LEFT, app RIGHT, 2x Retina) against `index.html` CSS/JS.
Note on color space: the app half of the composite PNGs carries Display P3 RGB values without an ICC tag (e.g., sRGB `#3FB27F` reads as `#61B083`, `#4C8DF6` as `#5C8BEF`). All color comparisons below were performed after converting the app half from Display P3 to sRGB.

---

## Findings

### A-r1-01
- **Severity**: high
- **Where**: `A-r1-a07-logo-block.png` — top bar logo (`.brand svg.logo`)
- **Artifact has**: Tapping `.brand` switches to the all-block `WEX` logo (`height: 13px`, `viewBox="-1 11 138 44"`, `LOGO_BLOCK` path filled `#F4F1F6`, persisted in `wexLogoBlock`).
- **App has**: Still renders the tile `[X] wex` logo (`17pt` tall, `LOGO_PRO_VB`) instead of the block `WEX` wordmark.
- **Fix**: Ensure tapping the logo in the top bar toggles to the block `WEX` vector (`LOGO_BLOCK`, `viewBox="-1 11 138 44"`, `height: 13pt`, `fill: #F4F1F6`) and persists the choice (verify click hit-testing / toggle action in the title bar).

### A-r1-02
- **Severity**: medium
- **Where**: Minimap (`#msvg`) in `A-r1-a02-side.png`, `A-r1-a03-side-status.png`, `A-r1-a04-rowclick.png`, `A-r1-a08-search.png`, `A-r1-a09-zonepage.png`
- **Artifact has**: In the initial state (`a02-side`), `c1` (`side menu`, top-left card in `wex`) is focused and carries the minimap focus outline (`stroke: rgba(232,226,238,.75)`, `stroke-width: 1.5`); unfocused cards (including `zsh ~`, bottom-right loose card) have no stroke (`fill-opacity: .75`). Clicking another row (`a04-rowclick`) pans without changing focus, so `c1` keeps the outline.
- **App has**: Across all five shots, `c1` has no outline in the minimap while `zsh ~` (bottom-right loose card) has the `rgba(232,226,238,.75)` outline — even in `a02-side` and `a03-side-status` where `side menu` (`c1`) is selected (`.row.on`) in the list. (On the canvas in `a04-rowclick`, `zsh ~` also has the active focus ring.)
- **Fix**: Ensure the focused card state matches `c1` initially (or that the minimap focused card outline `stroke: rgba(232,226,238,.75)`, `stroke-width: 1.5` tracks the active focused card rather than remaining on the last-created loose card).

### A-r1-03
- **Severity**: medium
- **Where**: Minimap (`#msvg`) viewport rectangle in `A-r1-a02-side.png` and `A-r1-a03-side-status.png`
- **Artifact has**: Initial view (`view = {x: -80, y: -80, z: 0.6}`) places the viewport rect (`stroke: #F4F1F6`, `stroke-width: 1.5`, `rx: 3`, `fill: rgba(244,241,246,.07)`) fully inside the minimap box with all 4 borders and top `rx: 3` corners visible, framing `wex` and the left edge of `Berry`.
- **App has**: The viewport rect is shifted up and left so its top edge and top rounded corners are clipped off at the top border of the minimap (and does not overlap `Berry`).
- **Fix**: Match the initial canvas viewport origin (`x: -80, y: -80, z: 0.6`) and/or minimap bounds padding (`pad = 120`) so the viewport rect sits cleanly inside the minimap frame with all four sides and `rx: 3` corners visible.

### A-r1-04
- **Severity**: low
- **Where**: Search/Ask dropdown (`.ab .sug`, 3rd suggestion row) in `A-r1-a08-search.png`
- **Artifact has**: When the query is empty and scope is `All projects`, the 3rd suggestion reads `How does sleep work?` (`index.html:804`: `[`Catch me up on ${scope?zById(scope).name:'everything'}`, 'What’s waiting on me?', scope==='berry'?'How do deletes sync?':'How does sleep work?']`).
- **App has**: The 3rd suggestion reads `What’s blocked?`.
- **Fix**: Change the 3rd default suggestion to `How does sleep work?` (matching `index.html:804`), unless `What’s blocked?` is an intentional app-side replacement for real data.

### A-r1-05
- **Severity**: low
- **Where**: Zone page `Tickets` key pills (`.pill`) in `A-r1-a09-zonepage.png`
- **Artifact has**: `.pill` (`font-size: 10.5px; padding: 0 6px; border-radius: 8px; height: 16pt`) sizes naturally to each key: `LT-39` is `56.5pt`, `LT-41` is `56.0pt`, `LT-43` is `57.5pt`.
- **App has**: All three ticket key pills measure `59.0pt` wide (`+1.5pt` to `+3.0pt` wider, suggesting extra horizontal padding or a fixed min-width).
- **Fix**: Use `padding: 0 6pt`, `font-size: 10.5pt`, `border-radius: 8pt` with natural content width on ticket key `.pill` (no fixed min-width).

### A-r1-06
- **Severity**: low
- **Where**: Zone page `New agent in wex` button (`.newbtn`) in `A-r1-a09-zonepage.png`
- **Artifact has**: `.newbtn` measures `39.0pt` tall (`padding: 8px 12px`, `border: 1px dashed #4a4452`, `border-radius: 8px`) with a `3pt` dash / `2pt` gap pattern.
- **App has**: `.newbtn` measures `40.0pt` tall (`+1.0pt`) with a `2.5pt` dash / `2.5pt` gap pattern (border color `#4A4452` matches).
- **Fix**: Reduce vertical padding by `0.5pt` per side to match `39pt` height, and optionally adjust dash pattern to `[3, 2]`.

---

## Verified Matching (no diff)
- **Sidebar geometry & vertical rhythm** (`a02-side`, `a03-side-status`): Search box `32pt`, Zone|Status `31pt`, zone headers `30pt`, rows `28pt`, minimap `140pt` — all match to `0.0–0.5pt`. Right hairline `#2C2833` matches.
- **Colors (true sRGB)**: Sidebar `#17151B`, inputs/minimap `#0C0B0E`, selected row `#35303D`, zone header tints (`Berry` `#1D2C2A` vs `#1D2D2A`, `Website` `#382620` vs `#382720`, `wex` `#1F273C`, `Canvas` `#1F273C`, `No zone` `#232128` vs `#242128`), minimap viewport fill `#1C1B1E`, `newbtn` border `#4A4452` — all within 0–1 RGB level.
- **Zone header pills & chevrons** (`a02-side`): Chevron `7.0×4.5pt` matches; waiting/working/total pills match in size, radius, colors, and fine ASCII smoke inside `.cnt.work`.
- **Hidden chrome plate** (`a06-hidden`): `.chrome.over` ends at `224.5pt × 39.5pt` with `#2C2833` bottom/right border and `12pt` bottom-right radius — exact match.
- **Title bar toggle gap** (`a07-logo-tile`): Gap from green traffic light to toggle icon is `24.5pt` in both (the `6pt` absolute x-shift is macOS native 14pt traffic lights vs CSS 12px circles). Tile logo position/size (`58.5×16pt`, `14.5pt` right padding) matches.
- **Search panel geometry** (`a08-search`): Expanded right edge `649pt`, dropdown `y=79..212.5pt` (`134pt` tall), `#1B1920` bg, `#3D3846` border, `In` + `All projects ▾` (`91×22pt`) all match.
- **Zone page layout** (`a09-zonepage`): `‹ Back`, `12×12` zone square, `239×50pt` brief box, `Canvas` sub-zone indent (`x=32pt`, `#AECCFB` square), right status pills (`review`, `working`, `queued`) match.
- **Row click** (`a04-rowclick`): Clicking `push fix` highlights `push fix` (`#35303D`), clears `side menu` (`#17151B`), and pans the canvas and minimap viewport to `push fix`.
