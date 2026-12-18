# Round 3, step B: one agreed answer, on one page

You agree on most of the 15. Settle the rest together, then show it. Shared folder: `match/` beside this file. Work in turns so you never write the same file at once.

Still different, settle these with evidence from owner.md:
- 1: may he open a terminal the owner asked for without a second OK? Is "open taste" (a design choice) a hard line or a recommend-then-go?
- 3: the exact rule for a working agent: what he sends alone, what waits for a pause, what needs the owner.
- 9: no strip at all, or one cue only when the Mac is in trouble.
- 10: may a promise carry out a handoff, or only report?
- 12: "Save rule" button, or proposed wording for approval. Where does the rule live?
- 15: one answer on comparing agents and "who's best loaded for this?".

## Turn 1, Astra
Write `match/agreed.json`: a list of 15 items, each
`{"n": 1, "title": "...", "options": ["...", "..."], "pick": "...", "why": "one line", "proof": ["exact quote", ...], "guess": false, "from": "Astra|Gemini|Blend|New", "open": "what Gemini should confirm, or empty"}`.
Options are the real alternatives the two of you considered, 2 to 4, a few words each. Proof is exact words from owner.md; `"guess": true` with an empty proof when there's none. Then stop.

## Turn 2, Gemini
Read agreed.json. Change what the evidence doesn't support, clear each "open", and add `"agreed": true` to each item you both now hold. Where you still differ, keep both picks in the item as `"astra"` and `"gemini"` and say what would decide it. Then build `match/index.html` from it:
- One page, dark Wex theme (surfaces #141218 / #17151B, hairlines #2C2833, text #F4F1F6 / #A39CAA, amber #E0A93B for the pick). No web fonts, no CDNs, one file.
- Top: "Your Captain" in three short lines, then a row of what he does alone / asks first / never.
- Then 15 decision cards. Each card: the title, the options side by side as small pictures or chips with the pick lit in amber, one line on why, and the owner's quote large, in quotation marks. Guesses carry a plain "Guess" tag and no quote.
- The owner reads each card in under 7 seconds. Few words. Nothing folded that matters; longer reasoning may fold.
- No code words (no file names, command names, tokens, branch names).
- Check it by screenshot before finishing. Then stop.

## Turn 3, Astra
Read the page as the owner would. Fix wrong quotes or picks that drifted from agreed.json, directly in both files, and say what you changed. Don't restyle it.

Never run or approve `rm -rf`. Don't run `wex +visual`: the terminal that opened you lists the page.
