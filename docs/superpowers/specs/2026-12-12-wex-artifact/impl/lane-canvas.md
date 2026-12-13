# Lane: canvas

Canvas chrome: zone labels, floating buttons, notifications, zoom meter, scroll, new-agent names.

Do the items in this order. Each is its own commit and its own review.

## canvas-01: App adds '● N need(s) you · N working' and the project folder after the zone name
- Where: Canvas › Canvas › top-level zone label
- Artifact: Square + name only: '■ wex' (index.html:274 drawWorld builds .zl from the square and z.name; .zl CSS index.html:119)
- App now: '■ wex' + amber 9pt dot + '1 needs you' (or '2 need you · 2 working', 11.5pt medium #A39CAA) + 12pt gap + '~/projectrepos/lostty' (11.5pt monospaced #A39CAA). CanvasZoneView.swift:146-196 (CanvasZoneTitle adds OrcaZoneRollup and CanvasZoneCaptionView), CanvasAttentionViews.swift:52-107
- **Decision (owner): Match the artifact: drop the rollup and the folder**
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-01-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-01-app.png

## canvas-02: Sub-zone label adds a rollup and the zone's brief ('Panning, zoom and card layout.')
- Where: Canvas › Canvas › sub-zone label
- Artifact: '■ wex › Canvas' only, 14px semibold, lighter square (index.html:119 .zone.sub .zl, :274)
- App now: '■ wex › Canvas' + amber dot '1 needs you · 1 working' (11pt medium) + 'Panning, zoom and card layout.' (11pt regular #A39CAA). Same for Berry: '1 needs you · 1 working ~/projectrepos/berry'. CanvasZoneView.swift:172-196, :363 (domainFont 11), CanvasAttentionViews.swift:81
- **Decision (owner): Match the artifact: name only**
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-02-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-02-app.png

## canvas-03: App shows notification bubbles: 'LT-41 stopped without reporting' (Show) and 'Claude isn't connected' (Connect)
- Where: Canvas › Canvas › top right, floating
- Artifact: No notification stack. The only floating message is the small centered toast (index.html:208 .toast), used for 'LT-43 opens in the tickets panel' and 'Worker started in wex'
- App now: 320pt-wide glass bubbles at the canvas's top right, radius 16, 28pt icon tile, 13pt semibold title, 12pt body, time ('4m ago'/'now'), a red capsule button 'Show' / 'Connect'. CanvasSurface.swift:527-567 (CanvasNotificationsView pinned top-trailing), NotificationStackView.swift:217-277, CanvasController+OrcaBoard.swift:49, HookNotifications.swift:36
- **Decision (owner): Keep the bubbles, restyle them in wex's palette (#211E26 fill, hairline, no glass)**
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-03-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-03-app.png

## canvas-04: App adds the round '+' button with a glowing cyan/blue ring
- Where: Canvas › Canvas › bottom right, floating
- Artifact: Nothing at the bottom right. New agents start from the zone page's 'New agent in …' button
- App now: 44pt glass circle, 20pt from the bottom and right edges, bold 18pt '+', prism ring; opens a pill menu (terminal, agent recipes, zone…). CanvasAddMenu.swift:6-47, :189-225
- **Decision (owner): Keep it, restyle it flat in wex's palette (no glow)**
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-04-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-04-app.png

## canvas-05: App adds the dock (Settings and Usage icons) at the bottom center
- Where: Canvas › Canvas › bottom center, floating
- Artifact: Nothing at the bottom center
- App now: A miniature glass shelf with a gear tile and a usage gauge tile, 6pt from the bottom; grows to full size when the pointer nears or D is pressed; icons magnify under the pointer and can be dragged off. CanvasDock.swift:6-30, :180-200; CanvasSurface.swift:610
- **Decision (owner): Keep it, restyle it flat**
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-05-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-05-app.png

## canvas-06: App adds a 'Jump to What Needs You' button with an orange count badge (and the project pill) in the title bar
- Where: Canvas › Window chrome › title bar, right
- Artifact: Title bar right side is empty; ⌃⌘J is only a key (hint line)
- App now: SF Symbol arrow.down.forward.circle, borderless, with a 14pt orange capsule count ('1', '3'); the focused card's ProjectPill beside it. CanvasTitleAccessory.swift:6-23, CanvasAttentionViews.swift:111-127, CanvasController.swift:211-218
- **Decision (owner): Drop it: the side menu's amber pills and ⌃⌘J cover it**
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-06-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-06-app.png

## canvas-13: App shows a zoom meter capsule while you zoom; the artifact shows zoom only in the minimap
- Where: Canvas › Canvas › top right, while zooming
- Artifact: Zoom only as the minimap's '60%' (index.html:111 #mpct, :285 drawMini)
- App now: Glass capsule at the top right: 120pt pink→cyan bar, a 100% tick, 12pt semibold monospaced '%'; fades in .15s, out .3s after 1.2s. CanvasZoomMeter.swift:6-80, CanvasSurface.swift:534-567
- **Decision (owner): Drop it: the minimap shows the zoom**
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-13-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-13-app.png

## r2-edge-18: A zone whose name was cleared reads 'Untitled' in the side menu but shows no name on the canvas
- Where: Text and edge cases › Side menu › zone with an empty name
- Artifact: Every zone has a name; no empty case (index.html:236-241).
- App now: Side menu, search scope and zone page say 'Untitled' (WexMenuModel.swift:149); the canvas label draws the square with nothing after it (CanvasZoneView.swift:174, 224-233); a shell card's header leaves the zone out (OrcaStack.swift:795-799).
- **Decision (recommended, owner accepted): Show 'Untitled' on the canvas label too**
- Before crops: none (behavior)

## r2-js-01: Scrolling over the focused card scrolls its terminal; ⌃-scroll there doesn't zoom
- Where: Behavior › Canvas › scrolling over a card
- Artifact: The wheel always pans the canvas, over cards too; ⌃ or ⌘ always zooms (index.html:748)
- App now: Over the focused pane the scroll goes to the terminal's scrollback; ⌥ swaps that; ⌃-scroll there also goes to the terminal, only ⌘ zooms; a scroll within 1 s of a pan keeps panning (SurfaceView_AppKit.swift:1214-1230, CanvasSurface.swift:52-91)
- **Decision (recommended, owner accepted): Make ⌃-scroll zoom over the focused pane too**
- Before crops: none (behavior)

## r2-edge-14: A new agent from 'New agent in …' isn't named 'worker 3'
- Where: Text and edge cases › Side menu › new agent › its name
- Artifact: The new card's terminal is named after the recipe, lowercased, with a count: 'worker 3', 'coordinator 4'; that name shows in the row, the card and search (index.html:723-731).
- App now: No numbering: the card starts the recipe's agent named 'Worker' (CanvasController+Agents.swift:18-25), and the row shows whatever title the pane gets, 'agent' until then (WexMenuModel.swift:176-184). Two Workers in a zone read alike.
- **Decision (recommended, owner accepted): Match the artifact: 'worker 3' until the agent names itself**
- Before crops: none (behavior)
