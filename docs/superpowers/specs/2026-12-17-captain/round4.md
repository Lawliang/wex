# Round 4: one Captain mockup, from the agreed picks

The owner said yes to one mockup built from `match/agreed.json`. It's a clickable picture of the Captain's chat as it would look in Wex, with canned replies: no app code.

Shared folder: `mockup/`. Use the owner's template (~/.claude/skills/artifact-templates/templates/ui-design/README.md): design.html + data.json, then build.py to index.html. Work in turns.

Every one of the 15 picks that shows on screen must show:
- Chat is the hero. No status strip. One pinned Captain row with the compass at the top of the zone in the side menu, with one quiet dot when something waits.
- Replies: three short lines, warm and casual, outcome first, last line the next step or one question. Terminal names tappable, no branch names, no code words, no numbers unless asked. Sources folded. One reply updates in place (a receipt that fills in), one decision at a time.
- VIEW states: Catch-up; Away (the one table of parked approvals, for one OK); Close a batch (checkboxes, each with one line on what that terminal still remembers, folders kept); A promise ("tell me when I can try scrolling", pinned under the message, updating); Quiet.
- Canned exchanges that work by typing or tapping: "what's left?", one instruction sent to three terminals, a "why?" answered with the mechanism in plain words, a long dictated ramble with three asks split into three (two done, one question), a refusal on a hard line with the safe next move, a correction that offers "Review and save" as a rule, and "who should take this on?".
- Real size, dark Wex theme, real-feeling names from this zone. Every control has hover, press, pointer cursor, focus ring and an animated state change.

## Turn 1, Astra
Build it, starting from your own v2 design (it's the closest to the picks). Then stop.

## Turn 2, Gemini
Improve the craft and feel without adding chrome: spacing, type, motion, the side menu, the decision cards. Fix anything that breaks a pick. Check by screenshot in every state, rebuild, then stop.

## Turn 3, Astra
Check each pick against the page and fix drift. Say which picks the mockup can't show.

Never run or approve `rm -rf`. Don't run `wex +visual`.
