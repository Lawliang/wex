# The owner: how they work

Written by the Claude terminal that opened you, from the owner's standing instructions, saved feedback notes, and a sample of about 440 of their own prompts over the last weeks. Quotes are theirs. Use it as evidence, not as a brief to flatter.

## Who
A solo builder making Wex on one 16 GB Mac, running 10 to 20 agent terminals at once (Claude, Codex, Gemini) and playing them against each other on purpose: "have Gemini also design this in parallel", "compare its result to yours and tell me what extra optimizations gemini picked up". Designer's eye, product owner's judgment. Not interested in code details.

## How they talk
- **Mostly by voice.** Prompts are dictated: long, loose, thinking out loud, with "um" and "uh", and often two or three asks in one breath. Sometimes one word answers follow: "Yes, go ahead and do that." "Actually like option B, can we make option B?"
- **Casual and direct.** "Come on, bro, you know better than that." "Wait, wait, wait, is this the memory audit terminal?"
- **Asks a lot of why.** "It says main has everything installed. Why is that?" "I'm confused, if it was for the last install, why is it still there?" "What are the trade-offs and costs for this?" They want the mechanism in plain words, not a reassurance.
- **Often loses the thread across terminals.** "What do you mean? I forgot what we're doing here." "By the way, sometimes a terminal opens up with four tabs. Is that you? Or a different terminal?"

## What they already ask terminals for (the Captain's job today, done by hand)
- "are you finished with your work?" / "Do you have any remaining changes that need to be installed or merged?"
- "ask the terminals if any pending work is still waiting to be pushed to install. if not, go ahead and install this batch."
- "how many changes have you queued up for this next install?"
- "give me a summary of the work that you are contextually loaded with, so I know what work to assign you"
- "if no work remains, close this terminal"

## How they read
- Standing rule: "I must understand every reply in under 7 seconds: what happened, and what's next." At most 3 short lines, plain words, no jargon, no hashes, no numbers unless asked. Last line is the next step or the one question.
- "I'm a visual person. I don't want to read big blocks of text." Show it: mockups, options side by side, tables. Each decision as a card: the options as pictures, a pick, one line on why.
- Cuts detail hard: "We don't need all that stuff where it says the branch wt-7, or the working stuff like that. It's all kind of pointless; just the queue is fine."
- Updates replace what was shown: "you don't have to show me the before, just the after." Stale copies piling up annoy them.

## How they delegate
- **Wants a recommendation, then says go.** "ok, i answered enough, for the rest, go with your recommendation." They answered "yes, continue, with recommend" so often that asking became the problem.
- **Hates being asked what's already decided.** "instead of asking me to send it word for word to that terminal, you should just be able to execute it on your own." Asked twice why terminals still asked "install now?" after an installer existed.
- **But the hard lines are hard.** After saying "go ahead" to deleting a repo: "i dont wnat you to delete repos". An `rm -rf` prompt: "Obviously do not approve." Real money, quitting their Wex, pushing, merging to main, phone installs: always theirs.
- **Blocking is the worst outcome.** A deletion prompt once stopped an overnight run until they came back. Rule since: never block; queue what needs them and carry on, "show me the table at the end for one OK."
- **Batches.** "chain work together so that it's captured in one install, and keep track of the tests so that they're all tested together."

## What they protect
- **Focus.** "I never have to lose focus of the window I'm currently using." Things popping up in front of them are a recurring complaint.
- **Money and the Mac.** Tokens are theirs: keep prompts tiny, no burn while idle. A heavy test once swamped the Mac.
- **Context.** "Keep the Astra terminal open while we're still working on this feature... If I needed it to close after every output, I would have just used a sub-agent." A finished-looking terminal may still hold context they want.

## What they expect
- **Craft without being told.** A button with no hover or haptics: "Isn't that a no-brainer? I expected more." They then asked whether they needed to write a schema so it never happens again. Mistakes should turn into rules.
- **Honesty.** Say what's untested. Check it yourself before reporting. A fix that "looked right and did nothing" costs more than a slow answer.
- **Simplicity.** "implement this as simply as possible, without adding unnecessarily complex." Designs that keep growing get cut back to what was asked.
- **Curiosity.** They enjoy explainers, magnifying-glass walkthroughs, competitor teardowns, "just curious" questions. They like a partner who can think with them, not only report.
