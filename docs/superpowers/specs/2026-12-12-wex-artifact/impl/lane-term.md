# Lane: term

Terminal look inside cards: where short output sits, font weight and width, cursor.

Do the items in this order. Each is its own commit and its own review.

## cards-01: Short output sits at the top of the terminal; the artifact pins it to the bottom
- Where: Cards › Card › terminal body
- Artifact: Lines stack from the bottom, blank space above them (index.html:135 .out{justify-content:flex-end}); c2's text starts ~y 390 of 840px
- App now: Ghostty draws from the top row down; c2's text starts right under the Task rule, the lower half empty (every card in B-r2 shots)
- **Decision (owner): Match: bottom-anchor short output (pad the grid from the top)**
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-01-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-01-app.png

## cards-05: Terminal text is thinner and a little wider: one column fewer
- Where: Cards › Card › terminal › type
- Artifact: 13px JetBrains Mono drawn by the browser: 7.8pt advance, heavy strokes; c1 wraps at 'protot|ype' (93 cols), c4 at '24.1 |ms' (57)
- App now: Ghostty rounds the cell to 8.0pt and draws thinner strokes (about half the full-ink pixels on the same words); c1 wraps at 'prot|otype' (92), c4 at '24.1| ms' (56)
- **Decision (owner): Turn on Ghostty's font-thicken to match the weight; accept the 0.2pt cell**
- Owner's note: match the artifact as close as possible 1:1
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-05-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-05-app.png

## cards-09: Cursor is a full-cell box, brighter when unfocused
- Where: Cards › Card › terminal › cursor
- Artifact: 7×14pt: solid #E8E2EE on the active card, 1px #8C8496 outline on others (index.html:140-141)
- App now: Ghostty block, full cell 8×20pt (10×24px at 60%); unfocused is a hollow box in the cursor color #E8E2EE (reads #A09BA5 at 60%)
- **Decision (owner): Match: shorten it with Ghostty's adjust-cursor-height (and width)**
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-09-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-09-app.png
