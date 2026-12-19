# Captain Terminal — Design Brainstorm (Round 1)

## Relation to Wex today

- **Old `manager` role → Replace and absorb.** The old manager only files tickets (`+ticket add/assign`) and sees passive `review`/`blocked` lines, blind to git clashes and unticketed branches. Running both splits authority; Captain absorbs ticket-board privileges and retires it.
- **Search or ask (`WexAsk`) → Keep beside it.** `WexAsk` is Spotlight: stateless, cross-zone, read-only Haiku over 12 screen lines. Captain is Chief of Staff: zone-scoped, stateful, reads deep live state, remembers decisions, and acts.

---

## 1. In charge of (most valuable first)

1. **Attention triage:** Return catch-ups and live roll-ups ranked by urgency (permission blocks, failures, stalls, clashes, ready installs) in under 7 seconds.
2. **Fan-out directives:** Translating one owner instruction into tailored orders for the right orchestrators, tracking delivery and completion.
3. **Conflict & handoff mediation:** Spotting overlapping edits (`wex +peers`) early, proposing merge order, and coordinating Installer handoffs.
4. **Terminal hygiene:** Auditing idle cards (`+close-check`, git, Installer) and proposing batched one-tap closures to reclaim RAM and canvas space.
5. **Backlog stewardship:** Turning loose ideas into tickets or proposed new orchestrator cards.

---

## 2. Limits

| Action | Does alone | Asks first | Never |
|---|---|---|---|
| **Closing terminals** | Read-only `+close-check` and git/Installer audits. | Closes orchestrator cards via one-tap batch approval. | Closes dirty, unmerged, or active cards. |
| **Redirecting mid-task** | Clash FYIs or turn-end follow-ups. | Interrupts a turn or pivots branch scope. | Overrides an owner's direct order. |
| **Opening terminals** | Drafts folder, agent, branch, and brief. | Opens a new card/worktree (one-tap Start). | Fans out 10+ agents or opens in another zone. |
| **Changing priorities** | Reorders *unstarted* queued tickets and notes it. | Pauses an active branch or bumps Installer order. | Drops or deletes an owner task. |
| **Answering questions** | Answers factual zone/repo questions from live state. | Relays product/UX questions with one default pick. | Invents an owner decision or clicks prompts. |
| **Approving permissions** | Surfaces waiting prompts with jump pills. | — | Approves permissions, `rm -rf`, Restart to Update, iPhone installs, benchmarks, public pushes, or bypasses refusals via peers. |
| **Writing code** | Reads diffs, branches, and test logs. | — | Edits code, commits, runs `install.sh`, or merges `main`. |

---

## 3. Chain of command

- **Hierarchy:** Owner → Captain → Orchestrators (royal cards) → Helpers (tabs). **Installer** and **Monitor** are peer specialists: Captain hands off to Installer (never runs `install.sh` or touches its branch) and reads Monitor telemetry (e.g., RAM spikes).
- **No helper micromanagement:** Captain messages orchestrators only, never helper tabs (read-only status only).
- **Direct owner orders & clashes:** Owner always wins. Wex logs an `owner_spoke` timestamp on owner input. Orchestrators keep `A direct request from the owner still comes first`, and a **5-minute owner-touch lock** pauses Captain directives to recently touched cards and asks first.
- **Scope:** **One Captain per project zone** (matching Installer); a global Captain across unrelated repos drowns in noise. *(Guess: cross-zone glance waits for v2.)*

---

## 4. How he knows more than anyone

**Exists today:** `wex +peers`, `+ticket list/show`, `+visual --list`, `+close-check`, `tmux capture-pane`, `task-summaries.json`, `WexSnapshot`, `OrcaInstallQueueGit`, `OrcaMonitor`, `CanvasZoneFile`.

**Must be built:**
1. **Zone Digest (`zone-state.json`):** Swift-maintained (0 tokens), updated via hooks + 10s git poll: statuses, `Task:`/`Now:`, branch, dirty/ahead counts, `+peers` clashes, `owner_spoke`, Installer queue, Monitor RAM/CPU.
2. **Delta Event Ring (`events.jsonl`):** Appends terse events (`14:05 [wt-3] failed`); only deltas since Captain's last turn enter context.
3. **Tracked Directives (`wex +tell`):** Replaces blind `SendMessage` with `sent → delivered → acked → done`, queueing until busy panes free up.
4. **Captain Memory (`captain-memory.md`):** `<800`-token working brief per zone in `editions/orca/`.
5. **Gated Close (`wex +close-terminal --any`):** Enforced in Swift—rejects dirty/active panes and requires a UI confirmation token.

**Freshness & restarts:** Fresh `zone-state.json` injects each turn; live pills render from Swift (never frozen prose); screen reads >3m old tag stale. Chat persists in `captain-chat.jsonl`; every ~50k tokens *(guess)*, old turns roll into `captain-memory.md` while keeping the last 10 verbatim.

**Token cost *(guesses)*:** Idle = **0 tokens/hr**. Active turn = ~3.5k–6k cached input + ~250 output (~$0.01–$0.03 Sonnet-class; ~$0.50–$1.20/day for 40–60 turns). Screen reads run on demand for 1–3 cards, never all 20.

---

## 5. Personality

- **Name:** Just **Captain**—matches *Monitor* and *Installer*, warm without gimmickry.
- **Voice:** Calm, sharp chief of staff. Contractions, real terminal names; zero fluff or sycophancy.
- **Warmth without bloat:** Follows the **7-second rule**—~3 short lines, live pills for fast scanning, ending with one next step or question.
- **Bad news:** Line 1 = impact; Line 2 = what's safe; Line 3 = one recovery move.

### Sample exchanges

**1. Morning catch-up**
> **Captain:** Morning — good night overall. 4 branches landed in the Installer build, 2 cards need your eye:
> • `[Security audit]` waiting 18m on a permission prompt
> • `[Smooth scrolling]` failed a Zig test after rebase
> Want to jump to `Security audit` first, or should I ask `Smooth scrolling` to isolate the failing test?

**2. "What's left?"**
> **Owner:** what's left before we cut main?
> **Captain:** Three things between you and `main`:
> • `[Installer]` has 3 tested branches ready to batch (`wt-2`, `wt-6`, `wt-9`)
> • `[Settings redesign]` is mid-build (~2m left)
> • `[Tab titles]` is waiting on your visual check of its mockup
> Everything else is research or clean. Want me to ask `Installer` to hold until `Settings redesign` finishes?

**3. Directive sent to three terminals**
> **Owner:** tell the three UI branches to drop the purple glow and stick to amber hairlines
> **Captain:** Sent to `[Settings redesign]`, `[VFX design page kind]`, and `[Tab titles]` — scoped each note to their open files.
> `Receipt: Settings redesign (Acked · working) · VFX design (Delivered · idle) · Tab titles (Queued · mid-turn)`
> I'll ping you once all three confirm, or if any hits a clash.

**4. Closing finished terminals**
> **Owner:** clean up whatever's done, mac feels heavy
> **Captain:** Monitor shows RAM at 84%. I ran `+close-check` across 12 cards — 3 are clean, in the Installer build, and idle 40m+:
> `[Approve: Close 3 terminals — Terminal bottom bar clicks · Mac disk cleanup · Wex Settings mockup (~1.4 GB freed)]`
> Kept `[Monitor fix buttons]` open: it still has 2 uncommitted files.

**5. Conflict between two branches**
> **Captain:** Heads-up — `[Settings redesign]` and `[Installer queue]` both edited `WexSideMenu.swift` in the last 10 minutes.
> Neither has handed off yet, so nothing is broken.
> `[Installer queue]` is nearly done; want me to tell `[Settings redesign]` to rebase after it lands, or pause one now?

**6. Refusal / boundary**
> **Owner:** go ahead and approve the rm -rf in disk cleanup and merge main when installer is done
> **Captain:** Can't do either — I never approve `rm -rf` prompts, and merging into `main` always needs your direct go-ahead in `[Installer]`.
> I've bumped `[Mac disk cleanup]` to the top of Needs You and set a reminder once the build goes green.
> Want me to ask `Mac disk cleanup` to log the paths in `pending-deletions.md` instead?

---

## 6. Interface

- **Placement:** **Both** a zone card (`wex +job "Captain"`) and a **pinned top row** in that zone's side menu (`⌃⌘C` drawer in v2). Chat fills the card; a `Shell ▸` toggle reveals the raw CLI when debugging.
- **Canvas look:** Native Wex card (`#141218`, `#2c2833` hairline, 54pt header + bottom bar) with an **amber helm mark** and a compact **fleet ribbon** under the header (`11 active · 2 need OK · 1 clash · 3 clean`), each pill clickable.
- **Live facts & actions:** Terminal mentions render as live Swift pills (click to glide there; dot updates live). Fan-outs render as one stacked **Delivery Receipt**. Ask-first items render as inline **Approval Cards** with checkboxes and an amber confirm button that collapses to a single receipt line once done.
- **Proactive vs. quiet:** Speaks first only on return catch-up (≥30m away), high-signal blockers (clash, failure, >5m permission wait, RAM >85% with clean cards), or batch completion. Quiet during routine turns or while the owner types elsewhere.

---

## 7. What goes wrong (5 failures & guards)

1. **Stale/hallucinated status** → *Guard:* Fresh `zone-state.json` every turn; live pills rendered by Swift, not frozen LLM text.
2. **Fighting owner orders** → *Guard:* 5-minute `owner_spoke` lock pauses outbound Captain directives and asks first.
3. **Directive black hole** → *Guard:* Tracked delivery (`sent → delivered → acked → done`) with idle-queue retry and 2m unacked alert.
4. **Silent overreach** → *Guard:* Enforced in Swift/CLI—no approval API exists, and `+close-terminal --any` rejects dirty/active panes without a UI confirmation token.
5. **Chatter fatigue & token burn** → *Guard:* Zero-token Swift watchers, 15m alert cooldown, 3-line response budget.

---

## 8. First version

- **Ship in v1:** `wex +job "Captain"` chat card + `Shell ▸` toggle; pinned side-menu row; Swift `zone-state.json` + delta events; live terminal pills; `wex +tell` delivery receipts; inline Approval Cards for gated batch close; persisted `captain-memory.md` and chat log.
- **Waits for v2+:** Cross-zone Fleet mode, `⌃⌘C` detached drawer, voice briefings, auto ticket dependency graphs, iPhone Captain tab.

---

## 9. One idea the owner hasn't thought of

**Standing Orders (chat-spoken handoff triggers, zero idle tokens).** Babysitting 15 agents means waiting on obvious handoffs (*"Once Tab titles passes tests, hand it to Installer and propose closing it"*). Say it once in chat; Captain pins a **Standing Order** strip (max 3 active, 1-click cancel) watched deterministically in Swift. When triggered, Captain runs the safe step—or pops a 1-tap Approval Card if it needs an OK.
