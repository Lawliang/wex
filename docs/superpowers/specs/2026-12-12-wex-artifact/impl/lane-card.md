# Lane: card

Card header, helper rows, Task line, task rows, task view, smoke.

Do the items in this order. Each is its own commit and its own review.

## cards-11: No tooltips on the fold button or helper rows
- Where: Cards › Card › header fold button and helper rows
- Artifact: Fold: 'Hide helpers'; helper row: 'Show this helper' / 'Back to the main terminal' (index.html:445, 649)
- App now: Only accessibility labels/hints; no .help (WexCardParts.swift:171, OrcaStack.swift:732)
- **Decision (recommended, owner accepted): Add the three tooltips**
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-11-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-11-app.png

## cards-16: 'Task:' line and its rule sit ~2pt lower
- Where: Cards › Card › Task: line
- Artifact: Pin padding-top 12px; at 60%: Task text top 85px, rule 50px under the header (index.html:184)
- App now: Task text top 87–88px, rule 52px under the header (TurnPin.swift:14-45, top 12+1)
- **Decision (recommended, owner accepted): Match: raise 2pt**
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-16-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-16-app.png

## states-25: Status marks have no tooltip of their own
- Where: Task view and behavior › Card › task row › mark
- Artifact: Hovering the mark shows 'Working', 'Done', 'Failed', 'Maybe stuck', 'Waiting' or 'Stopped' (index.html:627-630).
- App now: Mark has only an accessibility label; hover shows the row's tooltip instead (Features/Claude/PaneTaskRows.swift:157-171).
- **Decision (recommended, owner accepted): Add .help to each mark**
- Before crops: none (behavior)

## states-27: Task view fades in and out
- Where: Task view and behavior › Card › task view
- Artifact: Opens and closes at once (no transition on .tview, index.html:200, 650).
- App now: 0.15 s ease-out opacity fade both ways (Features/Extensions/ExtensionSidebarLayout.swift:51; PaneTaskStrip.swift:160).
- **Decision (recommended, owner accepted): Match the artifact: no fade**
- Before crops: none (behavior)

## states-29: Hovering a maybe-stuck row replaces its amber tint
- Where: Task view and behavior › Card › task row › hover
- Artifact: A stuck row keeps rgba(230,199,132,.07) under the pointer (.trow.stuck comes after .trow:hover, index.html:190-191).
- App now: Hover gray #1C1A21 wins over the stuck tint (Features/Claude/PaneTaskRows.swift:115).
- **Decision (recommended, owner accepted): Match the artifact: tint wins**
- Before crops: none (behavior)

## states-37: Task view starts 2px closer under the pin's rule
- Where: Task view and behavior › Card › task view › top
- Artifact: 10px (8.3pt at 60%) from the rule to the view's top (pin padding-bottom 4px, index.html:184).
- App now: 8px (6.7pt) (TurnPin.overlap, Features/Extensions/ExtensionSidebarLayout.swift:26; Features/Claude/TurnPin.swift:40). Pin rule also sits 4px lower (y 120 vs 116).
- **Decision (recommended, owner accepted): Match the 4px**
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/states/states-37-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/states/states-37-app.png

## r2-css-12: The title truncates 16pt sooner
- Where: Styles › Card › header title
- Artifact: .mt is flex:1, so the title runs to 10pt before the chip/fold (or the header's padding) (index.html:121, 124)
- App now: Spacer(minLength: 6) between two 10pt gaps: 26pt before the chip, 16pt of dead room at the right when there's none (OrcaStack.swift:661-670)
- **Decision (recommended, owner accepted): Match the artifact: drop the spacer's 6 and its gap**
- Before crops: none (behavior)

## r2-gemini-13: The smoke's bottom rail is half hidden under the header hairline
- Where: Second look › Card › working header › smoke rail
- Artifact: Smoke canvas fills the 53px content box above the 1px #26222C border, so the full 1.5px rail shows (index.html:121, 377)
- App now: Smoke spans the full 54pt and the 1pt hairline is drawn on top (OrcaStack.swift:693-694), leaving about 0.5pt of rail: 2 lit pixel rows vs 3 (B-r2-a10-card-c1.png)
- **Decision (recommended, owner accepted): Match the artifact: stop the smoke 1pt above the hairline**
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-13-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-13-app.png

## r2-gemini-14: Smoke inside the working count pills is about half as strong
- Where: Second look › Side menu › zone header working pill
- Artifact: 6px Menlo glyphs with font smoothing, boost 1.9 (index.html:361-365, 689); mean deviation from fill 25/42/22 (Berry/wex/Canvas, a02)
- App now: 6pt system mono bitmaps drawn without font smoothing (OrcaSmoke.swift:139-140, 193); mean deviation 10/20/15; Berry's pill looks nearly flat
- **Decision (recommended, owner accepted): Match the artifact: heavier fine glyphs**
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-14-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-14-app.png

## r2-js-03: Folding a card's helpers leaves its task rows showing
- Where: Behavior › Card › fold helpers button
- Artifact: The fold hides the helper rows and the task rows together (index.html:641 `taskStrip` returns null while c.folded)
- App now: Only the helper rows fold away; the task rows above the bar stay (OrcaStack.swift:458-470; ExtensionSidebarLayout.swift:38)
- **Decision (recommended, owner accepted): Match the artifact: fold the task rows too**
- Before crops: none (behavior)

## r2-js-19: With Reduce Motion, smoke shows frozen everywhere
- Where: Behavior › Reduce Motion › smoke
- Artifact: Rows and card headers get no smoke; the zone header's working pill keeps animating (index.html:381, 689: the pill's canvas skips the `calm` check)
- App now: Every smoke draws one still frame (OrcaSmoke.swift:296-345)
- **Decision (recommended, owner accepted): Match the artifact's intent: no smoke at all**
- Before crops: none (behavior)
