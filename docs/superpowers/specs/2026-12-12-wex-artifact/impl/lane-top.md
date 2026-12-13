# Lane: top

Side menu top and chrome: search, logo, toggle, minimap, toast, pane flash.

Do the items in this order. Each is its own commit and its own review.

## side-09: Native shaded traffic lights; toggle sits 6pt further right
- Where: Side menu › Title bar › traffic lights and side menu toggle
- Artifact: Flat 12px dots at x 14 (index.html:14,17); toggle 10px after them
- App now: AppKit's 14pt lights; toggle at x 90 (WexCanvasContent.swift:229), 6pt right of the artifact's
- **Decision (owner): Move the toggle 6pt left to match the artifact's absolute x**
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/side/side-09-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/side/side-09-app.png

## r2-css-10: The 'Reading N terminals…' line is ~4pt shorter and 'Terminals' ~2pt shorter
- Where: Styles › Search panel › thinking line and 'Terminals' heading
- Artifact: .think sits in .ans (line-height 1.5): 20.25pt line + 4+4 padding; .ah2 inherits 1.35: 14.85pt line + 8+4 (index.html:40, 48, 50)
- App now: WexAskThinking: Text 13.5 at SF's own ~16pt line (WexSearch.swift:622-643); 'Terminals' Text 11 at ~13pt (:411-414)
- **Decision (recommended, owner accepted): Match the artifact: pad the lines to 1.5 / 1.35**
- Before crops: none (behavior)

## r2-css-11: Toast is ~4pt shorter and never wraps
- Where: Styles › Canvas › toast
- Artifact: .toast inherits line-height 1.35: 16.9pt line + 7+7 + 2 border ≈ 33pt; no nowrap (index.html:208)
- App now: Text 12.5 at SF's ~15pt line + 7+7 ≈ 29pt, lineLimit(1) (WexToast.swift:26-33)
- **Decision (recommended, owner accepted): Match the artifact: 33pt tall**
- Before crops: none (behavior)

## r2-css-14: Flash ring fades in place; the artifact's shrinks into the edge as it fades
- Where: Styles › Canvas › flash after a side menu jump
- Artifact: @keyframes flash/flashin: ring holds to 60%, then its spread goes 4→0 (zone, card) or 2→0 (pane) while fading, 1s ease (index.html:207)
- App now: A fixed 4pt band (2pt for a pane) whose opacity goes 1,1,0 at 0, .6, 1 with linear timing (WexPaneFlash.swift:16-32, 52-92)
- **Decision (recommended, owner accepted): Match the artifact: shrink the band too, ease**
- Before crops: none (behavior)

## r2-css-21: Result names start 1pt further right
- Where: Styles › Search panel › results
- Artifact: icon() is a bare 13pt svg, then gap 9 (index.html:806)
- App now: WexAskMark in a 14pt frame, then 9 (WexSearch.swift:417)
- **Decision (recommended, owner accepted): Match the artifact: 13pt slot**
- Before crops: none (behavior)

## r2-js-11: Repeated clicks stack flashes: a brighter, longer ring
- Where: Behavior › Side menu › clicking the same row again quickly
- Artifact: Clicks within .38s give one flash; a click while it plays cuts it off and starts it again (index.html:282: one class per element)
- App now: Every click adds its own ring layer: two clicks overlap two 60% rings (brighter) and the flash runs on past the first (WexPaneFlash.swift:20-35)
- **Decision (recommended, owner accepted): Match the artifact: one ring per pane, restarted**
- Before crops: none (behavior)

## r2-gemini-07: 'Search or ask' placeholder is a darker neutral grey
- Where: Second look › Search panel › open field placeholder
- Artifact: #A39CAA, same as the magnifier (index.html:33 .aq input::placeholder{color:var(--t2)})
- App now: #8E8E8F, no purple tint, dimmer than the magnifier #9F9AA6 beside it; macOS ignores the prompt's color (WexSearch.swift:307)
- **Decision (recommended, owner accepted): Match the artifact: draw the placeholder as an overlay Text in #A39CAA**
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-07-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-07-app.png

## r2-gemini-08: Caret is a 2pt red bar
- Where: Second look › Search panel › open field caret
- Artifact: Caret follows the text color #F4F1F6, 1px (index.html:32 .aq input color:var(--t)); none caught in the shot
- App now: 2pt wide, 16pt tall, rgb(177,73,72) (A-r2-a08-search.png x 3232-3235); system accent caret on the plain TextField (WexSearch.swift:307)
- **Decision (recommended, owner accepted): Match the artifact: off-white 1pt caret**
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-08-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-08-app.png

## r2-gemini-11: The plate is 5.5pt wider with the logo 6pt further right, and it stays tile-wide when the block logo is on
- Where: Second look › Hidden side menu › top-left plate
- Artifact: Plate is a flex box: padding 0 8 0 14, logo margin-left 4; right edge at x 191.5pt, logo 124.5-182pt; shrinks to fit the 13px block logo (index.html:14-16, 215, 333)
- App now: Right edge at x 197pt, logo 130.5-188pt (A-r2-a06-hidden.png); plateWidth is fixed to the tile logo's width (WexCanvasContent.swift:231, 240), so with the block logo ~18pt of empty plate stays
- **Decision (recommended, owner accepted): Match the artifact: size the plate to the logo shown**
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-11-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-11-app.png

## r2-gemini-16: '60%' sits 1pt lower
- Where: Second look › Side menu › minimap zoom label
- Artifact: right 18px, bottom 16px, 11px semibold (index.html:111): glyphs y 1840-1855
- App now: padding trailing 8, bottom 6 (WexMinimap.swift:91-98): glyphs y 1842-1857
- **Decision (recommended, owner accepted): Match the artifact: raise it 1pt**
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-16-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-16-app.png

## r2-gemini-19: The logo shows no focus ring on Tab
- Where: Second look › Side menu › logo › keyboard focus
- Artifact: role=button, tabIndex 0, default browser focus ring (index.html:835)
- App now: Plain Button, no focus look (WexLogo.swift:13-18)
- **Decision (recommended, owner accepted): Match the artifact: add the accent ring**
- Before crops: none (behavior)
