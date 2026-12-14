# Lane: bar

Card bottom bar and bar editing: Prompt/Sharpen, tooltips, model menu, pills, units.

Do the items in this order. Each is its own commit and its own review.

## cards-06: Prompt starts unlit; the artifact lights it on every Claude card
- Where: Cards › Card › bottom bar › Prompt
- Artifact: Claude panes start with Sharpen on, so 'Prompt' and the wand are #E8E2EE (index.html:493 p.sharpen=agent==='claude', 501-503 .lit)
- App now: Sharpen is off until switched on per pane (Sharpener.swift:197-205), so 'Prompt' is #A39BA9 (live: #A29BA8)
- **Decision (owner): Match: turn Sharpen on for new Claude panes**
- Owner's note: also add it so its easier to know if its on or off instead of just active highlight
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-06-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-06-app.png

## cards-08: Prompt's tooltip words differ
- Where: Cards › Card › bottom bar › Prompt tooltip
- Artifact: Off: "Sharpen this terminal's prompts: a sloppy one is rewritten before Claude reads it." On: "Sharpening this terminal's prompts. Click to send them as typed." Other agents: "Sharpens prompts in a Claude terminal." (index.html:502)
- App now: "Sharpen: tidies rambly messages before Claude reads them." / "Sharpens messages in a Claude terminal." (OrcaBottomBar.swift:467-468); no on/off variant
- **Decision (recommended, owner accepted): Match the artifact's three tooltips**
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-08-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-08-app.png

## states-21: Model menu is the stock macOS menu at the pointer
- Where: Task view and behavior › Card › bottom bar › model menu
- Artifact: Custom dark menu under the button's left edge (above if no room): rgba(40,37,45,.97), border #49444F, radius 8, 13px, ✓ column 14px, hover #3478F6; 'Don’t Switch to …' with a curly ’ (index.html:164-166, 537-545).
- App now: NSMenu.popUpContextMenu at the mouse: system look and spacing; 'Don't Switch to …' with a straight ' (Editions/Orca/OrcaBarEdit.swift:480-497; OrcaBottomBar.swift:428).
- **Decision (owner): Keep the native menu, fix the apostrophe**
- Before crops: none (behavior)

## r2-css-04: Pills don't shrink with the zoom and sit 8pt closer to the card
- Where: Styles › Card › bottom bar › edit pills
- Artifact: .bpills lives in the world: scaled with the canvas, top = card bottom + 8, then padding-top 8, so 16 world pt below the card (index.html:167, 552)
- App now: Pills are a floating panel in screen points: full size at any zoom, top at the card's bottom edge + padding 8 (OrcaBarEdit.swift:105-108, 384-412, OrcaFloat)
- **Decision (owner): Match the artifact: scale with the zoom, 16pt gap**
- Before crops: none (behavior)

## r2-css-15: 'Drag to add' is centered under the pill; the artifact starts it at the pill's left edge
- Where: Styles › Card › bottom bar › edit pills › 'Drag to add'
- Artifact: .pl em: position absolute, left 0, top 100%, padding-top 3 (index.html:173)
- App now: Overlay at .bottom in a 110pt frame, text centered (OrcaBarEdit.swift:385-397)
- **Decision (recommended, owner accepted): Match the artifact: left-align**
- Before crops: none (behavior)

## r2-css-16: The dragged pill has no drop shadow
- Where: Styles › Card › bottom bar › dragged pill
- Artifact: .bghost .pl box-shadow 0 8px 20px rgba(0,0,0,.45) (index.html:175)
- App now: OrcaBarPill in a panel with hasShadow = false, no .shadow (OrcaBarEdit.swift:131, 262, 335-347)
- **Decision (recommended, owner accepted): Match the artifact: add the shadow**
- Before crops: none (behavior)

## r2-css-23: Dragging Prompt in from the pills opens a 12pt wider gap
- Where: Styles › Card › bottom bar › drop gap
- Artifact: barW: wand 66 + 8 = 74 (index.html:517)
- App now: OrcaBarPill.estimate(.wand) 78 + 8 = 86 until it has been in the bar (OrcaBarEdit.swift:360-369, 220-223)
- **Decision (recommended, owner accepted): Match the artifact: 66**
- Before crops: none (behavior)

## r2-edge-09: Context reads '41K / 160K' with a capital K; the artifact '41k / 160k'
- Where: Text and edge cases › Card › bottom bar › Context
- Artifact: '41k / 160k', lowercase k (index.html:504).
- App now: ClaudeUsageFormat.thousands → UsageMeter.thousands: rounded thousands + 'K', grouped past 999 ('1,000K') (OrcaBottomBar.swift:294-297; LosttyRemote/SessionContext.swift:50-53).
- **Decision (recommended, owner accepted): Match the artifact: lowercase k**
- Before crops: none (behavior)

## r2-edge-10: RAM reads '412M' or '1.2G'; the artifact '412 MB'
- Where: Text and edge cases › Card › bottom bar › RAM
- Artifact: '412 MB': a space and MB (index.html:504).
- App now: PaneResourceMath.memory: '412M' under 999.5 MiB, then '1.2G' (Features/Claude/PaneResources.swift:244-248; OrcaBottomBar.swift:300-301).
- **Decision (recommended, owner accepted): Match the artifact: '412 MB', '1.2 GB'**
- Before crops: none (behavior)

## r2-gemini-10: Bar-edit pills for Context window, RAM (and Usage) show the CPU icon
- Where: Second look › Card › bottom bar edit › pills
- Artifact: Each pill draws its own art: context pie, RAM stick (index.html:482 art(), 553 barPills, ART.context/ram)
- App now: OrcaBarPill.icon handles .model and .wand only; every other module falls to OrcaBarArt.cpu (OrcaBarEdit.swift:350-356) though OrcaBarArt.context/.ram exist (:509, :520). Also Sharpen's drop gap estimate is 78pt vs the artifact's 66 (OrcaBarEdit.swift:363, index.html:517)
- **Decision (recommended, owner accepted): Match the artifact: use each module's own icon**
- Before crops: none (behavior)
