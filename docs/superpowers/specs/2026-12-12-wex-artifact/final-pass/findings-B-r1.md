# Area B (Canvas & Cards) — Round 1 Findings

Compared `shots/B-r1-a01-initial.png`, `shots/B-r1-a05-nofocus.png`, `shots/B-r1-a10-card-c1..c7.png`, and `shots/B-r1-a11-taskview.png` (artifact LEFT, app RIGHT, 2x sRGB, card crops at 60% zoom = 1.2 px/world pt) against `index.html` CSS/JS. App-only features (zone stats/path in header, `+` button, connection toast) and documented fixture differences (`No agent`, faked Claude process on `c3`, missing helper rows on `c1`, `Waiting` instead of `Asleep` on `c4`, empty task output, ticket chips) are excluded.

---

### B-01 — Agent cards expand vertically beyond their frame height, overlapping cards and zones below
- **Severity**: High
- **Where**: `B-r1-a01-initial.png`, `B-r1-a05-nofocus.png`, `B-r1-a10-card-c1.png`, `c2.png`, `c3.png`, `c4.png`, `c5.png`, `c6.png`, `B-r1-a11-taskview.png`
- **Artifact has**: Every card has a fixed outer height `c.h` (`display: flex; flex-direction: column; overflow: hidden`) and `.panes { flex: 1; min-height: 0 }` shrinks to make room for `.ch`, `.tabs`, `.pin`, `.pnow`, `.tstrip`, and `.cf`:
  - `c1`: `760.0pt` (`912px`)
  - `c2`: `700.0pt` (`840px`)
  - `c4`: `560.0pt` (`672px`)
  - `c5`: `760.0pt` (`912px`)
  - `c7` (shell): `480.0pt` (`576px`)
- **App has**: Only the plain shell card `c7` matches (`480.0pt` / `576px`). Every agent card grows taller by the height of its extra chrome (pin/now, task strip, bottom bar):
  - `c1`: `~892pt` (`1070px`, **+132pt**), overlapping the `Canvas` sub-zone and the top of `c3` (`Gemini 3: self-check`).
  - `c2`: `~780pt` (`936px`, **+80pt**), overlapping the `Canvas` sub-zone.
  - `c4`: `~640pt` (`768px`, **+80pt**).
  - `c5`: `~944pt` (`1133px`, **+184pt**), completely covering the header and `Task:` pin of `c6` (`push fix`) below it.
- **Fix**: Keep the card's outer height pinned to its frame height (`c.h`), with header (`54px`), pin, now line, task strip (`26px * n`, `max-height: 222px`), and bottom bar (`46px`) laid out inside it and the terminal pane (`.panes`) taking the remaining flexible height (`flex: 1; min-height: 0`).

---

### B-02 — Active/focused card ring missing on initial focused card (`c1`) and not cleared after tapping empty canvas (`a05-nofocus`)
- **Severity**: High
- **Where**: `B-r1-a01-initial.png`, `B-r1-a10-card-c1.png`, `B-r1-a05-nofocus.png`, `B-r1-a10-card-c5.png`
- **Artifact has**:
  - `.card`: `border: 1px solid #2C2833; box-shadow: 0 10px 30px rgba(0,0,0,.45)`
  - `.card.focus`: `border-color: rgba(240,236,244,.8)` (renders `#C4C0C7` on `#121015`), `box-shadow: 0 0 0 1px rgba(240,236,244,.24), 0 10px 30px rgba(0,0,0,.45)`
  - In `a01-initial` & `c1`: `c1` (`side menu`) is focused and shows the bright `#C4C0C7` ring.
  - In `a05-nofocus`: clicking empty canvas clears `focused = null`, so `c5` (`contacts sync`) shows only the unfocused `#2C2833` border.
- **App has**:
  - In `a01-initial` & `c1`: `c1` has only the unfocused `#2B2832` border (no active ring).
  - In `a05-nofocus` & `c5`: after tapping empty canvas, `c5` still displays the bright active ring (`#C4C1C8` / `#A19FA5` border with `#434547` outer halo).
- **Fix**: Apply the focused border (`rgba(240,236,244,.8)` + `1px` outer ring `rgba(240,236,244,.24)`) to the active card on initial load, and clear card focus (removing the active ring) on a click/tap on empty canvas (`!e.target.closest('.card')` with drag distance `< 4px`).

---

### B-03 — Split-pane vertical divider in `c3` is `#0C0B0E` instead of `--bar-hairline` `#26222C`
- **Severity**: High
- **Where**: `B-r1-a10-card-c3.png` (center vertical divider between left and right panes)
- **Artifact has**: `.pane { border-right: 1px solid var(--bar-hairline) }` = `#26222C` (measured `#26222C` at `x=540`, clearly lighter than `--term-bg` `#121015`).
- **App has**: Vertical divider at `x=540` measures `#0C0B0E` (darker than `#121015`, nearly invisible against the dark terminal background).
- **Fix**: Set the split-pane divider color to `#26222C` (`--bar-hairline`), `1px` wide.

---

### B-04 — Background task row ordering in `c5` is reversed (oldest/timer first instead of newest first)
- **Severity**: High
- **Where**: `B-r1-a10-card-c5.png`, `B-r1-a11-taskview.png`
- **Artifact has**: `tkOrdered` sorts failed first, then stuck, then remaining newest-first (`a.ago - b.ago`). In `c5`, top-to-bottom order is: `swift test` (newest running) → `Find every caller` (done) → `Review team` → `Watch the phone log` → `Check CI` (timer, oldest).
- **App has**: Top-to-bottom order in `c5` is `Check CI` (timer) → `Watch the phone log` → `Review team` → `swift test` (reversed).
- **Fix**: Sort `.tstrip` rows by rank (`failed` = 0, `stuck` = 1, rest = 2), then newest-first (`startedAt` descending / `ago` ascending).

---

### B-05 — Card header smoke animation uses much smaller/denser glyphs and a fainter bottom rail
- **Severity**: Medium
- **Where**: `B-r1-a10-card-c1.png`, `B-r1-a10-card-c3.png`, `B-r1-a10-card-c5.png`, `B-r1-a11-taskview.png`
- **Artifact has**: `SM = { ramp: ' ·.:;-=+#', col: 6, row: 6.5, VH: 46 }`, `9px ui-monospace, Menlo, monospace` glyphs scaled to the `54px` header, plus a prominent `1.5px` bottom rail (`fillRect(x - col*0.5, height - 1.5, col + 0.5, 1.5)` with `alpha = (.08 + .62*rail) * rf`, measuring `#2F4C7E` across 3-4 device pixels at `y=61..64` on `c1`).
- **App has**: Noticeably smaller/finer smoke glyphs (roughly half the character height, denser dot-like grid) and a thinner, fainter 1px bottom rail (`#2D344E` at `y=66` only).
- **Fix**: Match the card header smoke parameters to `col: 6`, `row: 6.5`, `9px` monospace glyphs, and `1.5px` bottom rail height with `(.08 + .62 * rail) * rf` alpha.

---

### B-06 — Zone border colors are desaturated/shifted in sRGB (likely Display P3 color-space mismatch)
- **Severity**: Medium
- **Where**: `B-r1-a01-initial.png`, `B-r1-a05-nofocus.png`, `B-r1-a10-card-c7.png`
- **Artifact has**: Exact sRGB zone tokens (`border: 2px solid var(--<color>)`):
  - `wex` (`--zone-blue`): `#4C8DF6`
  - `Berry` (`--zone-green`): `#3FB27F`
  - `Website` (`--zone-orange`): `#F08A3C`
  - `Canvas` sub-zone (`color-mix(in srgb, #4C8DF6 55%, transparent)`): `#335B9B`
- **App has**: Shifted, less saturated sRGB values on all zone borders:
  - `wex`: `#5C8BEF` (`R+16, G-2, B-7`)
  - `Berry`: `#61B083` (`R+34, G-2, B+4`)
  - `Website`: `#E28F4D` (`R-14, G+5, B+17`)
  - `Canvas` sub-zone: `#3C5996` (`R+9, G-2, B-5`)
- **Fix**: Construct zone colors in sRGB (`NSColor(srgbRed:green:blue:alpha:)` / `Color(.sRGB, ...)`) from the exact hex tokens: blue `#4C8DF6`, green `#3FB27F`, orange `#F08A3C`, purple `#9B6BF2`, pink `#E5199C`, teal `#2EB6B0`, yellow `#E0C23A`, red `#E5484D`.

---

### B-07 — Unfocused card header background is `#19171D` instead of `--surface` `#17151B`
- **Severity**: Medium
- **Where**: `B-r1-a10-card-c1.png`, `c2.png`, `c4.png`, `c7.png` (unfocused cards in app)
- **Artifact has**: `.ch { background: var(--s) }` = `#17151B` on both focused and unfocused cards, matching `.cf` (`#17151B`).
- **App has**: Focused `c5` header measures `#17151B`, but unfocused cards (`c1`, `c2`, `c4`, `c7`) measure `#19171D` (`+2` per channel lighter than `#17151B` and than the card's own bottom bar).
- **Fix**: Use `#17151B` (`--surface`) for `.ch` regardless of focus state.

---

### B-08 — Task View header divider (`.tvh`) is dimmer than `#2B2831`
- **Severity**: Low
- **Where**: `B-r1-a11-taskview.png` (horizontal rule beneath `‹ Terminal  swift test --filter ContactsSyncTests`)
- **Artifact has**: `.tvh { box-shadow: inset 0 -1px #2B2831 }` (measured `#2B2831` at `y=161`).
- **App has**: Divider measures `#232028` at `y=162..163` (visibly dimmer against `#17151B`).
- **Fix**: Set the Task View header bottom hairline color to `#2B2831` (`1px`).

---

### B-09 — `Canvas` sub-zone label (`wex › Canvas`) is obscured in `a01-initial` (re-check after B-01)
- **Severity**: Low
- **Where**: `B-r1-a01-initial.png` (top edge of `Canvas` sub-zone)
- **Artifact has**: `.zone.sub .zl` at `top: -27px; left: 6px; font: 600 14px; color: #F4F1F6` with lighter blue square (`color-mix(in srgb, var(--blue) 45%, #fff)`) and text `wex › Canvas`.
- **App has**: The top edge of `Canvas` is covered by the over-tall `c1` and `c2` cards (`B-01`), so no `wex › Canvas` label is visible.
- **Fix**: Once `B-01` is fixed, verify `wex › Canvas` renders at `top: -27px; left: 6px; font-size: 14px; font-weight: 600; color: #F4F1F6` with the lighter-tint square.
