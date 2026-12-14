# Multi-Agent Delegation in Lostty: Subagents vs. Helper Tabs × Claude vs. Gemini

*Design study for a planning "thinking layer" run by a Claude Code lead agent inside Lostty.*

> **Epistemic note:** Claims grounded in the problem context are stated directly. Operational assumptions that haven't been verified in this repo/setup (e.g., `agy` unattended behavior, Gemini's long-horizon coding fidelity against `AGENTS.md`, exact quota ratios) are explicitly tagged **[Guess]** or called out in [Open Questions & Uncertainty](#open-questions--uncertainty). *(Codex is available via `lostty +open-terminal --agent codex`, but is intentionally out of scope for this 2×2 study.)*

---

## 1. Capability Matrix: Combinations & Mixed Teams

### Quick Comparison

| Combination | Available? | Primary Strength | Quota Bucket | Owner Visibility | Default Return Channel |
|---|---|---|---|---|---|
| **Background Subagent × Claude** | Yes | Fast, quiet codebase research & narrow isolated tasks | Lead's Claude quota | Hidden (none) | Automatic structured return message |
| **Background Subagent × Gemini** | **No** (native) | N/A — structurally unsupported by Claude Code's `Agent` tool | N/A | N/A | N/A (see gap analysis below) |
| **Helper Tab × Claude** | Yes | Long/risky repo coding, visible progress, worktree lanes, sub-delegation | Lead's Claude quota | Visible & steerable | `SendMessage` + git branch / agreed file |
| **Helper Tab × Gemini (4 Neon)** | Yes | UI/UX review, design systems, mockups, logos, spacing, unanchored critique | Separate Gemini quota | Visible & steerable | Agreed output file (+ `.done` marker) / owner relay |
| **Mixed Teams** | Yes | Combining repo rigor (Claude) with visual/design taste & second opinions (Gemini) | Split across both | Selective (tabs only where earned) | Hybrid: subagent auto-return + file contracts + `SendMessage` |

---

### 1.1 Background Subagent × Claude

Runs hidden inside the lead's Claude Code session via the `Agent` tool, using Opus, Sonnet, or Haiku.

- **Best at**
  - Parallel read-only codebase exploration (tracing call paths, auditing 10+ files, searching git history, summarizing logs).
  - Isolating noisy context (long test outputs, grep dumps, large file reads) so the lead's context window stays clean.
  - Short, mechanical, self-contained edits or verification checks where the owner gains nothing from watching.
  - Tiered cost/speed work: **Haiku** for fast discovery/triage, **Sonnet** for focused code analysis or narrow edits, **Opus** for dense isolated reasoning.
- **Costs**
  - *Tokens:* Draws from the lead's Claude usage limit. Pays cold-start overhead (re-reading files because it sees only the lead's brief, not conversation history), though this is usually cheaper than carrying raw search output in the lead's context for 20+ turns.
  - *Owner's attention:* Near zero while running (no canvas/tab clutter). Attention cost spikes only if it silently misunderstands the brief and wastes wall time.
  - *Wall time:* Lowest startup latency (no terminal or TUI boot). High throughput for read-only fan-out (3–5 concurrent subagents); wall time equals the slowest sibling.
  - *Merge effort:* Zero for read-only research. Medium-to-high for writes: concurrent subagents writing to the same working tree will clobber each other unless explicitly serialized or isolated in separate worktrees (**[Guess]**: assuming the lead has to manage worktree creation manually rather than getting automatic per-subagent isolation).
- **Failure modes**
  - *Brief starvation:* Because the subagent sees only the written brief, omitting a file path, invariant, or goal causes silent drift with no way for the owner to notice or steer mid-flight.
  - *Lossy compression:* The subagent finds a critical edge case but drops it when summarizing its final report.
  - *Black-box stall:* Loops, bad searches, or slow tool calls burn tokens invisibly.
  - *Shared blind spots:* Same model family briefed by the lead's framing tends to echo the lead's assumptions rather than challenge them.
  - *No UI surface:* Cannot open visible terminals or show interactive previews to the owner.
- **How output reaches the lead**
  - Automatic final report delivered directly back into the lead's conversation upon completion. Zero polling or file plumbing required. Any workspace edits persist directly on disk.

---

### 1.2 Background Subagent × Gemini (Unavailable Natively)

- **Status:** Structurally unavailable. Claude Code's `Agent` tool only spawns Claude sessions.
- **Why workarounds rarely beat a Helper Tab:** In theory, the lead (or a Claude subagent) could shell out to `agy` non-interactively via Bash (**[Guess]**: assuming `agy` supports a clean headless/one-shot mode). In practice, this is usually strictly worse than a Helper Tab × Gemini:
  - It strips away visibility and steerability for the exact tasks (visual/UI/design) where the owner most benefits from seeing and guiding output.
  - If `agy` blocks on an interactive confirmation, auth prompt, or TUI input, a hidden subprocess hangs silently (**[Guess]**).
  - Wrapping it inside a Claude subagent pays double overhead (Claude context waiting on Gemini).
- **Only plausible niche for a headless workaround [Guess]:** High-volume, strictly unattended batch checks (e.g., running an automated visual-lint prompt over 15 screenshots overnight) *if and only if* `agy` has a tested non-interactive flag with file output and timeouts. Otherwise, treat this cell as **N/A → route to Helper Tab × Gemini**.

---

### 1.3 Helper Tab × Claude

A visible Claude Code terminal opened as a tab inside the lead's card (`lostty +open-terminal --agent claude`).

- **Best at**
  - Long-running, multi-file engineering workstreams (10+ minutes, feature branches, overnight implementation lanes) that must strictly follow `AGENTS.md`, build/test loops, and repo idioms.
  - Risky or exploratory coding where the owner wants to watch live progress, inspect test output, or type in mid-flight corrections.
  - Large delegated workstreams that benefit from Claude's full harness — notably, a Claude helper tab can spawn its own internal background subagents (even though it can't open further Lostty tabs) and send cross-session messages back to the lead.
- **Costs**
  - *Tokens:* Draws from the same Claude rate-limit pool as the lead. Full session boot cost (system prompt, `AGENTS.md`, SessionStart hooks, repo exploration). Running several Opus tabs simultaneously exhausts Claude limits quickly.
  - *Owner's attention:* Moderate. Adds a tab to the lead's card; creates visual presence (good when wanted, cognitive noise when multiplied across many cards). May require interactive approvals if not pre-authorized.
  - *Wall time:* Higher startup latency than a background subagent (spawning terminal + CLI boot), negligible on tasks >5 minutes. Good parallel speedup on disjoint worktrees.
  - *Merge effort:* Low if assigned a dedicated git worktree/branch and clean module boundary; high if sharing a working directory with the lead or sibling tabs. Requires explicit diff review and merge by the lead/owner.
- **Failure modes**
  - *Forgotten return contract:* Because nothing returns automatically, forgetting to instruct the tab how to report back leaves finished work sitting idle in a tab.
  - *Owner–lead split brain:* The owner types directly into the helper tab to change direction, and the lead continues operating on the old plan unless the helper relays the update.
  - *Quota cannibalization:* Lead + 3 Claude helper tabs hit rate limits concurrently.
  - *Branch/state drift:* Long-running tab edits files that the lead concurrently refactored.
  - *Brittle screen-scraping:* Falling back to `tmux capture-pane` truncates long output and mixes TUI chrome with signal.
- **How output reaches the lead**
  - **Primary (recommended):** Durable artifact (commits on a named git branch/worktree, or a markdown/JSON file at an agreed path) **plus** a Claude cross-session `SendMessage` notifying the lead that work is complete (or blocked) with a concise summary.
  - **Fallback:** Agreed output file checked on a timer, with `tmux capture-pane` reserved only for liveness/stuck checks.

---

### 1.4 Helper Tab × Gemini (Antigravity CLI / Gemini 4 Neon)

A visible Antigravity CLI session opened as a tab inside the lead's card (`lostty +open-terminal --agent agy`).

- **Best at**
  - **Visual and UI craft:** Reviewing prototypes for layout/UX/visual bugs, fixing spacing/alignment/hierarchy, refining logos/SVGs, generating multiple distinct mockup directions, and reasoning through design systems (all proven wins in this workspace).
  - **Unanchored second opinions:** Auditing a design, spec, or prototype without sharing Claude's reasoning biases or sunk-cost framing.
  - **Interactive aesthetic iteration:** The owner can directly converse with Gemini in its tab to steer taste ("less dense," "try a warmer neutral," "merge option A's header with option B's sidebar").
  - **Quota offloading:** Runs against Gemini's usage limits, preserving Claude quota for heavy coding.
- **Costs**
  - *Tokens:* Zero direct Claude quota for Gemini's reasoning/work (only minimal Claude tokens for the lead to write the brief and ingest the output). Consumes Gemini/Antigravity quota instead.
  - *Owner's attention:* Medium to high — often deliberately so, since visual/design decisions frequently require owner taste. Can become a liability if unattended and Gemini pauses waiting for clarification.
  - *Wall time:* CLI startup latency plus collection latency: because Gemini lacks `SendMessage`, the lead has no push callback and must detect completion via file sentinel, timer, or owner cue.
  - *Merge effort:*
    - *Design artifacts / critiques / mockups / SVGs:* Low mechanical conflict, but incurs a **translation cost** — Claude must turn Gemini's spec/mockup/feedback into repo-compliant production code.
    - *Direct repo code edits:* **Higher review/merge risk [Guess].** While Gemini succeeded on a focused UI spacing fix here, its fidelity on large multi-file refactors obeying strict `AGENTS.md` conventions and local build/test idioms is unproven; Claude should review diffs carefully before merging.
- **Failure modes**
  - *Silent completion:* Without `SendMessage`, Gemini finishes and waits at its prompt while the lead doesn't realize it's done (unless a file-sentinel contract or polling timer is set).
  - *Visual blindness:* Asking Gemini to review UI purely from source code when screenshots, rendered HTML, or live builds aren't provided wastes its primary comparative advantage.
  - *Convention drift [Guess]:* When asked to edit repo code directly across many files, Gemini may not automatically honor every `AGENTS.md` rule, hook, or local architectural pattern.
  - *Scope creep / over-redesign [Guess]:* A design-strong model asked to critique a small element may propose sweeping visual overhauls unless explicitly constrained to the blast radius.
  - *Unattended prompt stall [Guess]:* In an overnight run, if `agy` prompts for tool/file approval or asks a clarifying question, the tab sits blocked until morning.
- **How output reaches the lead**
  - **Primary (recommended):** **File-based handoff contract.** The lead specifies an exact scratch/output path (e.g., `scratch/ui-review.md`, `scratch/mockup-1.html`, `scratch/logo.svg`) and asks Gemini to write its final deliverable there (ideally writing to `.tmp` and renaming, or writing a `.done` marker file as its final action). Lead reads the file cleanly without scraping terminal chrome.
  - **Human-in-the-loop relay:** For subjective mockups/logos, the owner inspects Gemini's tab (or rendered HTML/visuals) directly and tells the lead which option to implement. Often faster and higher fidelity than automated ingestion.
  - **Liveness only:** `tmux capture-pane` to check whether Gemini is still working, idle, or blocked on a prompt.

---

### 1.5 Mixed Teams (Cross-Provider & Cross-Kind Topologies)

The highest-leverage workflows combine Claude's repo/harness rigor with Gemini's visual/design judgment and separate quota pool.

#### Pattern A: Claude Builds → Gemini Reviews *(Visual & Prototype QA)*
- **Flow:** Claude lead (or Claude helper tab) builds the feature/UI → captures concrete artifacts (screenshots, built preview, HTML dump, and relevant view code) → opens a Gemini helper tab with a **neutral brief** (goal + artifacts, *without* Claude's justifications) → Gemini writes prioritized findings to a file → Claude lead triages and applies fixes.
- **Best at:** UI features, interactive prototypes, spacing/polish passes, catching edge cases Claude rationalized away while writing the code.
- **Costs:** Extra sequential wall-time stage; small lead triage cost; **zero extra Claude quota** for the review. Low merge effort because Gemini outputs findings, not competing code edits.
- **Failure modes:**
  - *Confirmation-bias poisoning:* Lead primes Gemini with "confirm my layout is good" instead of asking "what's broken, misaligned, or confusing?"
  - *Defensive triage:* Lead dismisses valid Gemini feedback without inspecting it.
  - *Infinite polish loops:* No cap on review rounds (fix: cap at 1–2 passes).
- **Output path:** Structured markdown file (`severity`, `location`, `problem`, `concrete fix`) written by Gemini → read by lead.

#### Pattern B: Gemini Designs → Claude Implements *(Design-First Pipeline)*
- **Flow:** Gemini helper tab explores 2–3 visual directions, layout specs, spacing tokens, or SVGs → owner (or lead, if unattended) selects a direction → Claude lead (or Claude subagents/helper tab) implements it in production code obeying `AGENTS.md` and tests. *(Optional closing step: quick Gemini screenshot check of the built result.)*
- **Best at:** New UI surfaces, design-system refactors, icons/logos, anything where visual exploration up front prevents expensive code rewrites.
- **Costs:** Upfront design wall time + an owner decision checkpoint (when interactive). Huge savings in downstream code churn and Claude tokens.
- **Failure modes:**
  - *Lost in translation:* Claude roughly paraphrases Gemini's spacing/proportions instead of copying exact token values and geometry.
  - *Unbuildable designs:* Gemini proposes visual effects awkward in the target toolkit (e.g., AppKit/SwiftUI/Metal constraints) because the brief omitted technical limits.
- **Output path:** Concrete design artifacts on disk (HTML/CSS mockups, exact measurements/token tables, SVG files) → selected by owner → consumed directly by Claude.

#### Pattern C: Parallel Unanchored Second Opinion *(Claude + Gemini Simultaneously)*
- **Flow:** Lead dispatches the same problem simultaneously to a **Claude background subagent** (grounded in repo architecture/constraints) and a **Gemini helper tab** (grounded in UX/design-system/fresh perspective). Lead synthesizes both reports.
- **Best at:** High-stakes architectural/UI trade-offs, diagnosing stubborn UX bugs, validating a plan before committing hours of coding.
- **Costs:** Wall time = `max(Claude, Gemini)` instead of sum; moderate lead synthesis effort when the two disagree.
- **Failure modes:** Same-model bias — the Claude lead unconsciously favors the Claude subagent's prose over Gemini's unless prompted to evaluate disagreements by concrete evidence.
- **Output path:** Claude subagent auto-returns; Gemini writes to agreed review file.

#### Pattern D: Split-Quota Parallel Lanes *(Claude Plumbing + Gemini UI/Design)*
- **Flow:** Work is decomposed at a crisp interface boundary. Claude helper tabs/subagents build state, persistence, and tests in one worktree; Gemini helper tab simultaneously produces visual specs, mockups, or self-contained UI review/assets.
- **Best at:** Large features under tight wall-time or Claude rate-limit pressure.
- **Costs:** Upfront interface-contract design; merge/integration effort if the interface changes mid-flight.
- **Failure modes:** Interface drift between lanes; Gemini finishing early and sitting idle (or blocking on a question) while Claude is still deep in plumbing.
- **Output path:** Claude tab merges via branch + `SendMessage`; Gemini delivers assets/specs to agreed directory.

#### Pattern E: Research Fan-Out → Watched Build → Visual Audit *(Full-Lifecycle Pipeline)*
- **Flow:** 2–4 Claude Haiku/Sonnet background subagents map the codebase → lead synthesizes plan → Claude helper tab implements on a worktree → Gemini helper tab inspects rendered screenshots/UI → Claude applies final fixes.
- **Best at:** Big, cross-cutting UI features (e.g., overnight UI port or major canvas feature) that span discovery, heavy coding, and visual polish.
- **Costs:** Highest orchestration complexity; must be justified by task size (>1 hour of work).

---

## 2. Factors a Planner Should Weigh

When deciding how to delegate a piece of work, weigh these 11 factors:

| # | Factor | Core Question | Pushes Toward… |
|---|---|---|---|
| **1** | **Owner visibility & steerability** | Does the owner need to watch progress, judge aesthetics live, or intervene mid-flight? | **Yes → Helper tab.** **No → Background subagent** (if Claude-fit) or quiet file-contract tab. |
| **2** | **Visual / design-system nature** | Does success depend on visual hierarchy, spacing, layout taste, mockups, logos, or UX critique? | **Yes → Gemini 4 Neon** (helper tab). **No (pure logic/systems) → Claude.** |
| **3** | **Need for an unanchored second opinion** | Is there high risk of confirmation bias, sunk-cost blindness, or same-model blind spots? | **Yes → Gemini helper tab** with a *neutral* artifact-only brief (strip lead's rationalizations). |
| **4** | **Repo-rule strictness (`AGENTS.md`)** | Must output directly merge into production code obeying repo conventions, build tools, and tests? | **Yes → Claude** (lead, subagent, or tab). **Advisory/design artifacts → Gemini** (lead translates). |
| **5** | **Handoff & return-channel shape** | Is the output a short structured text answer, or a large file/branch/visual artifact? Does it need frequent back-and-forth? | **Short text, auto-return → Background subagent.** **Branch/files/visuals → Helper tab** (file contract + `SendMessage` if Claude). **Tight multi-turn loop → Lead does it directly.** |
| **6** | **Independence & write conflicts** | Are reads/writes disjoint, or do tasks touch overlapping files? | **Disjoint reads → Parallel subagents.** **Disjoint writes → Worktree-isolated helper tabs.** **Overlapping writes → Serialize or single owner.** |
| **7** | **Duration & blast radius** | Is it <3 min and cheap to retry, or >10 min with high drift risk? | **Short/cheap → Background subagent** (or lead directly). **Long/risky → Helper tab** (observable, interruptible). |
| **8** | **Owner presence (awake vs. overnight)** | Is the owner at the keyboard to pick mockups or answer prompts? | **Awake → Interactive Gemini/Claude tabs shine.** **Unattended/overnight → Avoid mid-pipeline human gates; require strict file/branch contracts and capped loops.** |
| **9** | **Provider usage limits & model tiering** | Is Claude quota tight? Can cheap models handle discovery? | **Tight Claude quota → Offload design/review to Gemini; drop research to Haiku/Sonnet.** Reserve Opus for ambiguous architecture & hard bugs. |
| **10** | **Canvas & attention budget** | How many tabs/cards are already vying for the owner's eyes on Lostty's canvas? | **High canvas load → Absorb ephemeral tasks into background subagents**; only open a helper tab when it earns screen real estate (Gemini access, long lane, or owner wants to watch). |
| **11** | **Need for sub-delegation / rich harness** | Is the delegated work big enough to need its own subagents or push notifications? | **Yes → Claude helper tab** (can run internal subagents & `SendMessage`; neither subagents nor Gemini tabs can). |

---

## 3. The Thinking Layer: A Short Planning Decision Procedure

A lightweight procedure the Claude Code lead runs during planning, right after breaking a goal into concrete work units.

### Step 0: Delegation Gate (Avoid Unnecessary Overhead)
For each work unit, ask: **Is this <2–3 minutes, single-file/localized, or tightly coupled to the lead's live context?**
- **Yes** → **Lead does it directly.** Skip delegation. (Only exception: if it's a visual/design judgment call where the owner specifically wants Gemini's eye.)
- **No** → Proceed to Step 1.

### Step 1: Split Mixed Units at the Design/Code Seam
Does a work unit require **both** (a) visual/design judgment or unanchored critique **and** (b) production repo coding obeying `AGENTS.md`?
- **Yes** → Split into two explicit units:
  - *Design-first* (greenfield UI / unclear look): **Unit A (Gemini designs)** → **Unit B (Claude implements)**.
  - *Build-then-review* (port / clear spec / existing prototype): **Unit A (Claude implements + captures visuals)** → **Unit B (Gemini reviews)** → **Unit C (Claude applies fixes)**.
- **No** → Keep as one unit.

### Step 2: Classify Kind, Provider, and Model
Run each unit through this routing tree in order:

```text
1. Visual / UI polish / design system / mockups / unanchored critique?
   ├─ YES → Helper Tab × Gemini (Gemini 4 Neon)
   │        (Ensure visual inputs: screenshots, HTML, or exact layout specs.)
   └─ NO  → Claude. Pick kind:

2. Needs owner visibility/steering, OR >5–10 min, OR separate git worktree,
   OR needs internal sub-delegation?
   ├─ YES → Helper Tab × Claude
   │        ├─ Well-specified coding / port / tests      → Sonnet
   │        └─ Ambiguous architecture / subtle state bug → Opus
   └─ NO  → Background Subagent × Claude
            ├─ File mapping / grep / log triage          → Haiku
            ├─ Focused analysis / narrow edit / verify   → Sonnet
            └─ Deep isolated reasoning / tricky audit    → Opus
```

### Step 3: Pick Concurrency ("How Many?")
- **Background subagents (Claude):**
  - Read-only research/audits: **2–5 in parallel**, split cleanly by subsystem/question.
  - File-editing subagents: **1 per shared directory** (never parallel writers without worktree isolation).
- **Helper tabs (Claude):** **1–2 per lead card** (hard cap ~3) to keep merge complexity, Claude quota, and canvas clutter under control. Every concurrent coding tab gets its own git worktree/branch.
- **Helper tabs (Gemini):** Usually **1**. Use **2** only when deliberately soliciting divergent creative directions in parallel while the owner is awake to compare them.

### Step 4: Bind the Return Contract & Guardrails
Never spawn a helper without explicitly setting its return mechanism and stop rule:

| Helper | Mandatory Return Contract | Guardrails |
|---|---|---|
| **Claude background subagent** | Automatic return message; specify exact output schema (e.g., bullet list of file:line + 1-paragraph synthesis, max 400 words). | Include exact file paths & constraints in brief; forbid edits if read-only. |
| **Claude helper tab** | Named git branch/worktree (for code) or file path (for reports) **+** `SendMessage` to lead on completion or blocker. | State `AGENTS.md` / test gate ("run tests before messaging done"); clarify whether owner might steer. |
| **Gemini helper tab** | Exact output file path in scratch dir (e.g., `scratch/<unit>.md` or `.html`/`.svg`) + completion marker (`scratch/<unit>.done` written last). Use `tmux capture-pane` *only* for liveness/stall checks. | For reviews: **neutral brief** (goals + screenshots/code, zero lead rationalizations). Cap review loops at **1–2 rounds**. Specify blast radius so it doesn't redesign out-of-scope components. |

---

## 4. Worked Examples

### Example 1: Overnight UI Port
*Scenario:* Port a complex multi-panel UI view (e.g., an existing terminal/inspector surface) to a new layout/framework overnight while the owner sleeps. Must follow `AGENTS.md`, pass tests, and look visually right by morning.

- **Thinking Layer Walkthrough**
  - *Step 0:* Too large for lead alone; spans discovery, multi-file coding, and visual verification.
  - *Step 1:* Split at seams: (1) codebase mapping → (2) implementation → (3) visual/UI audit → (4) polish fixes. Because the owner is asleep, **no interactive human-approval gates** mid-run; cap the audit-fix loop at 1 round (max 2) and leave a clean morning summary.
  - *Step 2–4:*

| Stage | Work Unit | Kind & Provider | Model | Count | Return Channel & Contract |
|---|---|---|---|---|---|
| **1. Map** | Inventory existing view files, state bindings, shortcuts, and design tokens | Background subagent × Claude | Haiku (or Sonnet) | 2–3 parallel (by subsystem) | Automatic return: structured inventory of files, symbols, and invariants. |
| **2. Port** | Implement ported views + unit/build verification on a dedicated worktree | Helper tab × Claude | Sonnet (or Opus if state/architecture is tricky) | 1 (or 2 *only* if split cleanly across disjoint subviews + separate worktrees) | Dedicated git branch `port/<name>` + tests green + `SendMessage` to lead with summary & build status. |
| **3. Capture** | Build app and capture screenshots / rendered states of ported views | Lead (or Stage 2 tab) | — | — | Saved PNGs to `scratch/port-shots/` *(**[Guess]**: assumes a scriptable screenshot/preview harness exists; if not, Stage 4 degrades to code-only UI review and loses half its value)*. |
| **4. Visual QA** | Audit spacing, alignment, visual hierarchy, edge states, and regressions against reference screenshots | Helper tab × Gemini | Gemini 4 Neon | 1 | Neutral brief (reference vs. new screenshots + view files; no justifications). Writes prioritized findings to `scratch/port-ui-review.md`, then writes `scratch/port-ui-review.done`. |
| **5. Polish** | Apply high/medium visual fixes from Gemini's report, re-run tests, prepare morning brief | Lead (Claude) or Stage 2 Claude tab | Sonnet / Opus | 1 | Commits on `port/<name>` + morning summary noting what was fixed and any subjective items deferred to owner. |

- **Key risk to guard against [Guess]:** If `agy` stalls on an interactive permission prompt while the owner is asleep, Stage 4 will time out. Set a hard timeout (e.g., 15–20 min via timer + `tmux capture-pane` check); if Gemini is stuck/unresponsive, log the stall in the morning summary rather than blocking the whole overnight branch.

---

### Example 2: One-File Bug Fix
*Scenario:* A single-file logic bug (e.g., an off-by-one scroll clamping error or broken keyboard shortcut handler in one file with a clear repro).

- **Thinking Layer Walkthrough**
  - *Step 0 (Delegation Gate):* Small, localized, <5 minutes, tightly coupled to reproducing and testing immediately.
  - **Decision:** **Lead (Claude) does it directly.** Zero subagents, zero helper tabs, zero Gemini.
- **Why not delegate?**
  - A background subagent pays cold-start re-read tokens and brief-writing overhead for work the lead can finish faster directly.
  - A helper tab adds canvas clutter and return-channel plumbing for no visibility benefit.
  - Gemini adds no advantage on a localized logic bug and introduces `AGENTS.md`/translation friction.
- **Nuance / Branching Case:** What if the "one-file bug" is actually a **subtle visual/layout bug** (e.g., "the tab bar padding feels slightly cramped and misaligned against the card border, and two prior Claude tweaks didn't quite nail it")?
  - Then Step 2 triggers Q1 (Visual/spacing) → open **1 Helper Tab × Gemini (Gemini 4 Neon)** with a screenshot + that single file, constrained strictly to spacing/alignment tweaks, writing either a tiny patch or exact spacing recommendations to `scratch/spacing-fix.md` for the lead to apply and test.

---

### Example 3: Design Review
*Scenario:* The owner (or lead) built a working prototype of a new Lostty feature (e.g., a new turn-view UI or side menu) and wants a thorough design review before investing in production hardening. Owner is awake and at the canvas.

- **Thinking Layer Walkthrough**
  - *Step 0:* Needs genuine external critique, visual judgment, and architectural sanity-checking — should not be done solely by the lead that built it (high confirmation-bias risk).
  - *Step 1:* Split into two complementary, unanchored perspectives run in parallel.
  - *Step 2–4:*

| Work Unit | Kind & Provider | Model | Count | Return Channel & Contract |
|---|---|---|---|---|
| **Visual, UX & Design-System Critique** (hierarchy, spacing, states, edge cases, alternative layout ideas) | Helper tab × Gemini | Gemini 4 Neon | 1 | Neutral brief: goal, target user workflow, screenshots/HTML prototype, and view code (no defense of current choices). Writes structured report (`Bugs`, `Visual/Spacing`, `UX Friction`, `1–2 Better Alternatives`) to `scratch/design-review-gemini.md` + `.done` marker. Owner can also glance/converse directly in tab. |
| **Technical & Repo-Fit Audit** (state lifecycle, accessibility, performance, consistency with existing Lostty primitives & `AGENTS.md`) | Background subagent × Claude | Opus (or Sonnet) | 1 | Automatic return message with concrete `file:line` technical risks and integration gaps. |
| **Synthesis & Decision** | Lead (Claude) | — | — | Merges both reports, explicitly flags where Claude and Gemini disagree (without auto-siding with Claude), and presents crisp options to the owner. |

- **Why this works:** Gemini isn't anchored on the lead's implementation narrative and brings proven strength in UI/prototype bug-finding; the Claude subagent silently covers deep repo-fit questions without adding a second tab; the owner sees only the one tab worth watching (Gemini's).

---

### Example 4: Broad Code Research
*Scenario:* Before planning a major refactor, the lead needs to understand how four subsystems interact across the repo (e.g., card layout, tmux session lifecycle, keyboard focus routing, and IPC CLI commands).

- **Thinking Layer Walkthrough**
  - *Step 0:* Too broad for the lead's main context — reading 40+ files directly would pollute context and serialize work.
  - *Step 1:* Pure read-only codebase discovery; no visual/design taste required; owner does not need to watch grep/file reads.
  - *Step 2–4:*

| Work Unit | Kind & Provider | Model | Count | Return Channel & Contract |
|---|---|---|---|---|
| **4 Subsystem Deep-Dives** (1 per subsystem: card layout, tmux lifecycle, focus routing, CLI IPC) | Background subagent × Claude | **Haiku** for pure file/symbol mapping; **Sonnet** for tracing cross-file state/control flow (mix as needed) | 4 in parallel | Automatic return per subagent. Strict brief schema: `Key files (path:lines)`, `Data flow / invariants`, `Coupling points to other subsystems`, `Surprises / tech debt` (max ~500 words each). Read-only. |
| **Architecture Synthesis** | Lead (Claude) | — | — | Synthesizes all 4 reports into one architecture map; optionally spawns 1 targeted Sonnet/Opus follow-up subagent only for unresolved contradictions. |

- **Why no helper tabs and no Gemini?**
  - Opening 4 helper tabs would flood the lead's card with noisy read-only terminals and require manual collection.
  - Gemini has no comparative advantage on pure repo code-archaeology here, lacks auto-return, and would add file-collection latency for zero quality gain.
  - Using Haiku/Sonnet subagents keeps Claude quota burn low while finishing in ~1/4 the wall time with a spotless lead context window.

---

## Open Questions & Uncertainty

To turn this thinking layer from a heuristic into a rock-solid workflow, the following unknowns (marked **[Guess]** above) are worth testing empirically:

1. **Unattended `agy` reliability:** Does Antigravity CLI (`agy`) run cleanly to completion without stalling on interactive permission/confirmation prompts during overnight runs? Can it be invoked with explicit auto-approval or a non-interactive flag when appropriate?
2. **Gemini 4 Neon on repo-scale coding:** Its wins so far are design/UI/review/mockups/logo/targeted spacing. We don't yet know how well it adheres to `AGENTS.md` and local build/test conventions on a 5–10 file refactor — testing it on one medium, well-tested UI component implementation would calibrate whether "Gemini edits directly" should stay rare or expand.
3. **Completion detection for Gemini tabs:** Without `SendMessage`, a `.done` sentinel file (atomic write + rename) is far cleaner than `tmux capture-pane` scraping. Worth standardizing a tiny convention (e.g., `scratch/<job>.out` + `scratch/<job>.done`) across prompts — or checking whether Lostty could eventually emit a tab-idle/completion hook.
4. **Automated visual capture for overnight runs:** Gemini's biggest edge is visual review, which depends on *having visuals*. If the lead cannot programmatically capture screenshots/previews of Lostty UI while the owner sleeps, overnight Gemini stages will be limited to code-level UI review until a screenshot harness exists.
5. **Quota & latency calibration:** Real rate-limit ceilings on the owner's Claude vs. Gemini accounts should tune Step 3's concurrency defaults (e.g., whether 2 Claude Sonnet tabs + lead comfortably fit under burst limits, or whether heavy sessions should more aggressively route non-critical reviews to Gemini).
6. **Where Codex fits:** Since `lostty +open-terminal --agent codex` already exists, a follow-up test could determine whether Codex adds a third distinct niche (e.g., a second quota bucket for *pure coding* / unanchored code-review alongside Claude, analogous to Gemini's role for UI/design).
