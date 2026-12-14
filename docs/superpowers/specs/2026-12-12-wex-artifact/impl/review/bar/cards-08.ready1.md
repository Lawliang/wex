# cards-08 ready (round 1)

- Commit: 782678622
- Decision: Match the artifact's three tooltips.
- Changed: OrcaBottomBar wandAction `.help`: not Claude → "Sharpens prompts in a Claude terminal."; on →
  "Sharpening this terminal's prompts. Click to send them as typed."; off → "Sharpen this terminal's prompts: a
  sloppy one is rewritten before Claude reads it." Empty while editing, as before (artifact: `barEdit?'':tip`).
- Artifact: index.html:501-502.
- Before: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-08-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-08-app.png
- After: no shot (a tooltip needs a real hover). Checked by AX in the test copy (AXHelp of the Sharpen button):
  on → "Sharpening this terminal's prompts. Click to send them as typed."; after switching off in its panel →
  "Sharpen this terminal's prompts: a sloppy one is rewritten before Claude reads it."; back on → the on text.
- Not verified live: the non-Claude text (the fixture's Gemini card didn't open in my copy); read in code.
- Note: in the app a click on Prompt opens the Sharpen panel (its switch is there), not a direct toggle; the
  words "Click to send them as typed" are the artifact's, as decided.
