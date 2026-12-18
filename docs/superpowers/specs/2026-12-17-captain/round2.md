# Round 2: read each other, argue, revise

Read the other helper's brainstorm.md and design.html (folders `astra/` and `gemini/`, beside this file). Write only in your own folder.

1. Write `critique.md`, 400 words at most:
   - the 3 ideas of theirs you'd take, and why
   - the 3 things they got wrong, and why
   - where you changed your mind
   - your final call on each open point:
     a. May the Captain redirect a working agent alone, or ask first?
     b. After the owner talks straight to an orchestrator: a 5-minute lock, or a check of the owner's latest instruction?
     c. Compass or helm mark?
     d. Status strip above the chat: always, only when something needs the owner, or never?
     e. Standing orders ("when X passes, hand it to the Installer") or promises ("tell me when I can try X"): which first, or are they one feature?
     f. Is the Captain a new type that retires the manager, or the manager's seat upgraded?
     g. The smallest first version, in 5 bullets at most.
2. Revise your mockup. Copy index.html to index.v1.html first, then add "versions" and "changed" to data.json as the template's README says, and rebuild.

Notes on the mockups from the terminal that opened you:
- Both: this is a friendly partner, so his personality must show in the words. Catch-up should feel like a person who was here all night. Chat stays the hero. One thing asks for the owner's attention at a time.
- Astra: "Show sources" wraps onto three lines; the notes read "project.:" (drop the period from each lead); the receipt doesn't fill the width; show how he sits in the side menu; terminal names should be tappable.
- Gemini: too much at once (status pills, standing-order bar, RAM, token counts, two approval cards). Cut what the owner doesn't act on. Remove "approve rm -rf" from the suggestions and placeholder. Two approvals at once should queue. Drop code words (digest, wex +tell, Swift, tok). The model name shown is out of date: leave it out.

Screenshots: if headless Chromium is blocked for you, skip it. The terminal that opened you takes them.
Never run or approve `rm -rf`. Finish with three lines: what you changed, what you still disagree on, and the paths.
