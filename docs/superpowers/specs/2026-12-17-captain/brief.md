# Brainstorm: the Captain terminal

Brainstorm and design only. Don't change app code, don't build, don't commit.

## The owner's request, word for word
> We're creating a new overlord type terminal: a captain type terminal. Have gemini and astra brainstorm the captain's role: what he is in charge of, what his limits are, and how to design him and his interface.
>
> The captain's job is to be the project manager of the orchestrators. He is the most client-facing, friendly AI with a personality. The user speaks to him when they don't want to communicate with each individual feature branch separately to coordinate work, get updates, etc.
>
> My preference is that the captain's UI is a chat experience with a friendly partner who is more aware of what's going on in the zone or project than you. He can do everything you can do in terms of coordinating agents and giving them directives, as well as collecting information about what's remaining work, closing terminals, etc.

("You" is the Claude agent in an ordinary feature terminal.) The chat interface is the owner's preference: design for it. Don't argue for a dashboard instead.

## Wex today
Wex is a Mac terminal app: terminals are cards on a canvas, grouped in zones (a zone is usually a project), with a side menu listing them. Each card runs an agent (Claude, Codex, Gemini). The owner runs 10 to 20 at once.

- **Orchestrators** ("royal" cards): terminals the owner opened, one feature or branch each. They may open helper terminals, which are tabs in their card. A helper can't open more (macos/Sources/Editions/Orca/SpawnCap.swift).
- **Special terminal types** are set with `wex +job`. Two exist, and both show a panel above the shell: Monitor (the Mac's load, OrcaMonitor*.swift) and Installer (the queue of finished branches; does every install and merge, OrcaInstallQueue.swift, .wex/team/skills/wex-installer/SKILL.md). The Captain is the next type.
- **An older "manager" role exists**: a project zone's manager turns requests into tickets on a board (`managerBrief` in macos/Sources/Features/Canvas/CanvasZoneAgents.swift, OrcaHarness.swift). Say whether the Captain replaces, absorbs or sits beside it.
- **Search or ask** (Wex/WexAsk.swift) already answers one-off questions about terminals with Haiku, with no memory and no power to act. Say how the Captain differs.
- **What an agent can do today:** list the zone's terminals and file clashes (`wex +peers`), message another agent (Claude's SendMessage; delivery doesn't prove it was read), open a terminal (`wex +open-terminal`), close only helpers it opened itself (`wex +close-terminal`), add and list tickets (`wex +ticket`), list pages (`wex +visual`), show a card (`wex +card`), read a terminal's screen (tmux capture-pane), and answer a "can you close?" check (`wex +close-check`). So closing any terminal in the zone is a new power.

More, if useful: macos/Sources/Editions/Orca/README.md, AGENTS.md, .wex/team/rules/*.md, and these pages:
- Terminal types today: /Users/lawliang/Library/Application Support/Wex/editions/orca/pages/150AB7BF-5CD2-4143-BD89-DA911E7BDE4C/6a70c908a9ed/jobs.html
- Installer type, profile: /Users/lawliang/Library/Application Support/Wex/editions/orca/pages/150AB7BF-5CD2-4143-BD89-DA911E7BDE4C/7265f068773e/profile.html

## Standing rules the Captain must respect
- The Installer does all installs and merges. Merging into main happens only when the owner says.
- Ask the owner first for: Restart to Update, iPhone installs, benchmarks, anything public or outside the Mac, any deletion.
- Nobody quits the owner's Wex. An agent with unfinished work isn't closed behind the owner's back.
- A peer agent must not be used to get around a permission the owner refused.
- The owner wants replies they can grasp in under 7 seconds: about 3 short lines, plain words, then one next step or one question. They are visual and dislike blocks of text.

## Answer these, with a pick for each
1. **In charge of:** his jobs, most valuable first.
2. **Limits:** a table of actions in three columns: does alone / asks first / never. Cover closing terminals, redirecting an agent mid-task, opening terminals, changing priorities, answering an agent's question for the owner, approving permissions, writing code.
3. **Chain of command:** Captain, orchestrators, helpers, Installer, Monitor. What if the owner talks straight to an orchestrator? What if the Captain and the owner give clashing orders? One per zone, or one for all zones?
4. **How he knows more than anyone:** what he reads, when, what he remembers, how he avoids stale or wrong claims, how he survives a long context and a restart, and what it costs in tokens. Separate what exists from what must be built.
5. **Personality:** name or just "Captain", voice, warmth without wasting the owner's time, how he gives bad news. Write 6 sample exchanges, including a morning catch-up, "what's left?", a directive sent to three terminals, closing finished terminals, a conflict between two branches, and something he refuses or can't do.
6. **Interface:** the chat itself, where it lives (card, side menu, both), how live facts and actions appear inside the chat, how approvals work, when he speaks first and when he stays quiet, and what he looks like on the canvas.
7. **What goes wrong:** the 5 likeliest failures and the guard for each.
8. **First version:** the smallest one worth using, and what waits.
9. **One idea the owner hasn't thought of.**

## Deliver two files in your own folder
1. `brainstorm.md`: the answers, 1,200 words at most besides the sample exchanges. Be opinionated. Mark guesses as guesses.
2. `index.html`: a working mockup of the Captain's interface, made with the owner's template. Follow ~/.claude/skills/artifact-templates/templates/ui-design/README.md (design.html + data.json, then build.py). Dark Wex theme, real size, real-feeling content from a zone like this one. Typing or tapping a suggestion should work with canned replies. Include at least these states in VIEW: catch-up, approval needed, quiet/empty. Open it or screenshot it to check it before you finish. Don't run `wex +visual`: the terminal that opened you lists the pages.

Work alone in round 1: don't read the other helper's folder. Then stop and wait; round 2 is reading each other's work, and it'll be sent here.

Never run or approve `rm -rf`. If a deletion seems needed, leave the file and say so. Stay inside your own folder for writes.
When both files are done, finish with three lines: your boldest pick, your biggest worry, and the paths.
