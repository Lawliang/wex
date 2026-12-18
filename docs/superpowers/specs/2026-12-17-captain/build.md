# Build the Captain, first version

The owner approved the mockup (`mockup/design.html`) and the 15 picks (`match/agreed.json`): "looks good, now lets have astra and gemini build it". Build it for real in this worktree (branch captain-terminal). Read AGENTS.md, `.wex/team/rules/*.md` (ui-controls.md above all) and the Orca README first.

## The design, kept as simple as possible
A Captain is a normal agent terminal with job "Captain" (`wex +job Captain`), like Monitor and Installer. Its card shows a chat panel in place of the shell; "Show terminal" shows the shell.

1. **Owner to Captain:** the chat's input types the message into the Captain's own agent, through `OrcaTypist` (the one way Wex types into an agent). If the agent is busy, the message waits and shows as waiting.
2. **Captain to owner:** the agent runs `wex +captain say < reply.json`. The app keeps it in the chat and draws it. A reply has: `id` (same id replaces the earlier one in place), up to 3 `lines`, `terminals` it names (drawn as tappable chips that pan to the card), folded `sources`, and at most one of: a `decision` (kind `approve` or `close`, rows with a terminal, a next step or a "remembers" line, ticked by default), a `promise` (the pinned "Watching" line), a `rule` (exact wording, for Review and save), a `receipt` (terminal, state).
3. **What he knows:** while a zone has a Captain, the app writes a plain digest of that zone's terminals to its data folder (name, job, state, why it waits and how long, its task line, helpers, branch, uncommitted count), at no model cost. `wex +captain zone` prints it. He also uses what exists: `wex +peers`, `wex +ticket list`, `wex +visual --list`, reading a screen.
4. **Telling a terminal:** `wex +captain tell "<terminal name>" < message` asks the app to type it into that terminal via OrcaTypist when it's free. The state (queued, delivered, started) updates the reply's receipt in place. Only a Captain's pane may call it, only for terminals in its own zone, and never for a helper tab.
5. **Closing:** the Captain can only propose. The owner ticks and taps Close selected; then the app itself rechecks each card (not working, no open question) and closes it, keeping folders. No command lets the agent close another terminal.
6. **Approvals:** tapping Approve selected types one line into the Captain's agent naming exactly what the owner allowed. Hard lines stay with whoever owns them (the Installer for installs and merges).
7. **Memory:** chat log and a short memory file per zone under `Application Support/Wex/editions/orca/captain/`. "Review and save" appends the rule to that zone's memory file. The chat survives a restart.
8. **Side menu:** one pinned Captain row at the top of its zone, compass mark, one quiet dot while a decision waits. Nothing ever takes focus or raises a window.
9. **His routine and voice:** `.wex/team/skills/wex-captain/SKILL.md`, which `wex +job Captain` points him at, as the Installer's does. It carries the 15 picks as rules (what he does alone, asks first, never; three short lines; outcome first; split a ramble into its asks; check the owner's latest instruction before acting; never block, park the step) and the reply JSON with examples.
10. One Captain per zone. "Captain" joins the job list in the new-card popup.

Waits for later: promises watched with no model call, the manager seat and ticket board merge, opening terminals, cross-zone, phone.

## Who builds what (no file is shared)
- **Astra:** `src/cli/editions/orca/captain.zig` (+ wiring in `src/cli/ghostty.zig`, `job.zig`), the skill file, and the Swift model: `macos/Sources/Editions/Orca/OrcaCaptain.swift` (reply and chat types, store, digest writer, tell queue and receipts, the close gate, reading the report from the pane as `LOSTTY_CARD` is read), with tests in `macos/Tests/Editions/Orca/` and Zig tests.
- **Gemini:** the views, in new files `macos/Sources/Editions/Orca/OrcaCaptainView.swift` and `OrcaCaptainPanel.swift` (the panel, hooked into `CardView.swift` the way `OrcaMonitorPanel.layOut` is), the side-menu row, and "Captain" in `NewWindowPrompt.jobs`. Match the mockup closely, in `WexTheme` colours. Every control follows ui-controls.md from its first version.
- **Turn 1, Astra alone:** write `OrcaCaptain.swift`'s public types and the model's method signatures (bodies may be stubs) plus `docs/superpowers/specs/2026-12-17-captain/contract.md`, one page: the reply JSON, the model's API, the files. Then keep going on your part. Gemini starts from that contract.
- Change Core files only where you must hook in, and keep those changes small. Add what the Captain adds to `macos/Sources/Editions/Orca/README.md` (Astra).

## Rules for this build
- Keep it simple: the smallest mechanism that does the job. No frameworks, no new dependencies.
- Astra may run `macos/engine.sh` and filtered Zig tests. **Neither of you builds the Mac app or runs its tests**: two builds in one worktree clash. The terminal that opened you builds and sends you the errors for your files.
- Don't commit, don't install, don't launch any app, don't touch other worktrees. Don't run anything that needs an approval prompt; say what you need instead.
- Never run or approve `rm -rf`. If a deletion seems needed, leave the file and say so.
- Comments only where the why isn't obvious. Don't touch upstream Ghostty code.
- When your part is written, end with: what's done, what's stubbed or untested, and what you need from the other.

## Change of plan: reuse the Wex View (read this first)
Another terminal already built a chat over an agent's terminal, now merged into this branch: `macos/Sources/Editions/Orca/OrcaAgentView.swift` (tests: `OrcaAgentViewTests`). `OrcaAgentTranscript.parse` turns Claude's conversation file into prompts, replies and one-line steps; `OrcaAgentFeed` follows it live, sends through OrcaTypist (holding a message while Claude works) and answers permission menus; `OrcaAgentConversation` is the SwiftUI chat with a Terminal button; `OrcaAgentViewPanel.layOut` puts it over the shell.

So don't build a second chat:
- A card whose job is Captain shows this view (a `job == "Captain"` check in `OrcaAgentViewPanel.layOut`, or switching it on for that card). Points 1 and 2 of the design change: the owner's messages and the Captain's words go through `OrcaAgentFeed`. His ordinary reply text is his reply; no command needed for it.
- `wex +captain say` shrinks to `wex +captain show < json`: only the structured part attached to his latest reply (a decision, a promise, a rule, a receipt, the terminals named, the sources), with an `id` to update in place.
- **Gemini:** give `OrcaAgentConversation` a Captain look (the mockup's header, compass, chips, folded sources, decision cards, promise line, suggestion chips) with the smallest changes to that file, plus new Captain-only views in your own files. Don't break the plain Wex View. The panel file may not be needed.
- **Astra:** the model no longer stores the chat text; it stores the structured parts keyed to replies, the digest, tell and receipts, the close gate, memory. Update contract.md to say so.
- That file belongs to the terminal "Installer queue: three sections, above the shell". Keep its API; if you must change it, write the change in contract.md under "Wex View changes" so it can be told.
