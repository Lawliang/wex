# Lane: fixture

Test data (the fixture and fake agents): make the test copy show the artifact's sample data.

Do the items in this order. Each is its own commit and its own review.

## states-05: Open task shows no output in the app
- Where: Task view and behavior › Card › task view › output
- Artifact: Three green lines 'Test Case … passed (0.31 s)' etc., 12px mono, 1.55 line height (index.html:611, 644, 203).
- App now: Body is empty: the shot's sample task has no output file to read (Features/Claude/PaneTaskStrip.swift:96-121 reads the task's real output).
- **Decision (owner): Give the test task real output and re-shoot**
- Test data, not UI: The test task had no output file; the app reads and shows a real task's output
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/states/states-05-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/states/states-05-app.png

## r2-css-01: c1 shows no helper rows and no fold button in the app shot
- Where: Styles › Card › c1 helper rows
- Artifact: Two Gemini helper rows under the header ('Research ⛑ wt-7-5 / Gemini 1: wex look in Lostty', 'Review ⛑ wt-7-8 / Gemini 4: fresh check of answer 1') and the round fold button (index.html:649, 445)
- App now: B-r2-a10-card-c1: header straight into 'Task:', no helper rows, no fold button; the shot's c1 has one pane (OrcaStack.swift:620-631 draws rows only for a stack)
- **Decision (owner): Re-shoot with c1 holding two helper panes**
- Test data, not UI: The test card had one pane; the app draws helper rows when a card has helpers
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-css/r2-css-01-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-css/r2-css-01-app.png

## r2-gemini-01: c7's shell shows a leaked setup command and a zsh error at the top, and the cursor drops to its own line
- Where: Second look › Card c7 › terminal (shots)
- Artifact: Starts at '~/website custom $ pnpm dev'; cursor inline after 'GET /custom 200 in 46ms' (index.html:428 TERM c7, :459 cur appended to last line)
- App now: First lines '❯ lear; cat /private/tmp/.../fake/c7.txt; cat' and 'zsh: command not found: lear'; cursor on a blank line under the output (B-r2-a10-card-c7.png)
- **Decision (owner): Fix the fixture and reshoot**
- Test data, not UI: The test setup's clear command lost a letter; not app UI
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-01-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-01-app.png

## r2-gemini-04: c3's right pane is an empty prompt instead of shell output
- Where: Second look › Card c3 › right split pane 'zsh · build' (shots)
- Artifact: 15+ lines: git log, 'git status -sb', 'macos/build.nu --help | head -6', ending '~/projectrepos/lostty/.claude/worktrees/wt-7 %' (index.html:397 CAPS.shell, 417)
- App now: One wrapped prompt '/private/tmp/.../finalB/run-1/home/projectrepos/lostty ❯' and empty space (B-r2-a10-card-c3.png)
- **Decision (owner): Feed the fixture the same output and reshoot**
- Test data, not UI: The test pane ran no commands, so it shows only a prompt
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-04-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-04-app.png

## cards-03: No amber question box on a waiting card
- Where: Cards › Card › terminal › waiting question
- Artifact: Amber box: 1px rgba(224,162,58,.45) border, radius 8, 5% amber fill, bold question, '❯ 1.' option in amber, 'Enter to select · Esc to cancel' (index.html:143-144, 461)
- App now: Whatever the agent draws: Claude's own question UI in its own colors; in the shots (fake agent) nothing at all, c2/c6 show only a cursor
- **Decision (owner): Draw wex's amber box (restyle via the turn-view mod)**
- Test data, not UI: The artifact's made-up terminal text; real Claude draws its own question box
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-03-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-03-app.png

## canvas-07: App opens at its saved view (default: the canvas middle at 100%); the artifact opens at 60% framing wex with 'side menu' focused
- Where: Canvas › Canvas › initial view
- Artifact: view={x:-80,y:-80,z:.6}, focused='c1' (index.html:271): wex zone's top-left 80pt in, cards small, minimap reads 60%, c1 ringed
- App now: Restores the last view, or CanvasModel.middle at zoom 1 (CanvasController.swift:200-209); the live app opened at 100% with no card ringed; the minimap reads 100%
- **Decision (owner): Keep restoring the last view (real use), first launch at 60%**
- Test data, not UI: Start position: the artifact starts at a fixed view, the app at your last one
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-07-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-07-app.png

## cards-04: Claude's prompt box, rules and greys are neutral grey, not wex's purple-greys
- Where: Cards › Card › terminal › Claude's colors
- Artifact: Prompt box rules #2C2833, '›' pink #F27BC4, dim text #8C8496, mode line '▸▸ bypass permissions on' in #F27BC4 flush left (index.html:137-142)
- App now: Live (app-now): rules #3A3A3A, '❯' #CEC8D5, step lines and '(shift+tab to cycle)' #AFAFAF, bypass #EF8DAE, mode line indented 2 cells, user-message band #1C1C1C. Claude sends truecolor, which skips the wex palette (LosttyWindowStyle.swift:85-114)
- **Decision (owner): Set Claude's theme to 'Dark mode (ANSI colors only)' so the wex palette applies**
- Test data, not UI: The artifact's made-up terminal text; real Claude draws its own prompt box and colors
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-04-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-04-app.png

## cards-12: No 'sample' tag after the title
- Where: Cards › Card › header title
- Artifact: Cards without a live capture show a pill 'sample' (9.5px, hairline border) after the name (index.html:181, 443)
- App now: Never shown
- **Decision (owner): Keep without: app cards are real**
- Test data, not UI: 'sample' marks the artifact's own made-up cards; real cards never need it
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-12-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-12-app.png

## cards-13: Task rows show no latest output and a subagent shows 'Explore' not its caption
- Where: Cards › Card › task rows
- Artifact: 'make lint  error: SideMenu.swift:41: line too long…', 'Find where zones load  Zones load in ZoneStore.load()…' (index.html:608-609, 633)
- App now: Shots: 'make lint' and 'Explore' with empty output. Code shows both (PaneTaskRows.swift:149-155); the fake fed no output or caption
- **Decision (owner): Keep: code matches**
- Owner's note: OWNER QUESTION: the shell shows background processes under the input, and Wex now has its own task rows. Can the agent's own task list be hidden so tasks show only in Wex's UI?
- Test data, not UI: The fake tasks sent no output; the app's rows show it when a task does
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-13-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-13-app.png

## cards-15: c5's rows are in a different order with different times and names
- Where: Cards › Card › task rows › c5
- Artifact: swift test 1:37, Find every caller ✓ 0:38, Review team · 3 agents 5:02, Watch the phone log 25:02, Check CI in 12m
- App now: Check CI in 9m, Watch the phone log 0:55, Review team 0:55, swift test 0:55; no done row; names shorter
- **Decision (owner): Keep: same ordering rule**
- Test data, not UI: Same sort rule; the fake tasks started in another order with other names
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-15-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-15-app.png

## cards-17: Bar shows 'No agent', dim Prompt, empty ring in the shots
- Where: Cards › Card › bottom bar
- Artifact: Model name (Opus 5.5 / Sonnet 5.5 / Gemini 4 Neon (Medium)) at #A39BA9, lit Prompt, ring arcs filled (index.html:487-503)
- App now: 'No agent' at 55% opacity, Prompt dimmed, ring tracks only; live app-now shows 'Opus 5.5' and a filled ring
- **Decision (owner): Keep: live shows the real bar**
- Test data, not UI: Fake agents, so the bar has no model to show; real agents show 'Opus 5.5'
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-17-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-17-app.png

## cards-18: Gemini card shows Claude's spark and a Claude-style terminal
- Where: Cards › Card › c3 header and bar
- Artifact: Blue Gemini spark (20px), Gemini CLI capture, bar 'Gemini 4 Neon (Medium)' with blue spark (index.html:432, 248)
- App now: Orange Claude spark, '* Mustering…' line, 'No agent'; WexAgentIcon does draw the blue spark for .agy (WexCardParts.swift:28-29)
- **Decision (owner): Keep: code has the Gemini spark**
- Test data, not UI: The Gemini card was faked with a Claude pane; the app draws Gemini's blue spark
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-18-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-18-app.png

## cards-19: c4 is not asleep: no 'Asleep' chip, no dim, no 'Asleep · click to wake' pill
- Where: Cards › Card › c4 asleep state
- Artifact: Header chip 'Asleep' (#8C8496 on 7% white), pane text at .35, pill at 50%/42% (index.html:146, 444, 464)
- App now: Shot shows 'Waiting 1m' and full-strength text. Code has the chip and WexWakePill with the same values (WexCardParts.swift:130, SleepVeil.swift:28-48), unseen in any shot
- **Decision (owner): Keep: re-shoot a real sleeping pane to confirm**
- Test data, not UI: The fake c4 never went to sleep; the app has the same Asleep chip and pill
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-19-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-19-app.png

## cards-21: Shots show no prompt box or 'bypass permissions' line under the output
- Where: Cards › Card › terminal › prompt box and mode line
- Artifact: '›' prompt between two #2C2833 rules, then '▸▸ bypass permissions on (shift+tab to cycle)' (index.html:139, 462-463)
- App now: Shots (fake agent): only a cursor. Live real Claude draws both (colors in cards-04)
- **Decision (owner): Keep: Claude draws them**
- Test data, not UI: Fake agents draw nothing; real Claude draws its prompt box
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-21-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-21-app.png

## cards-23: Live card has no job label: the line starts with the crown
- Where: Cards › Card › header line 1 (live)
- Artifact: Always 'Feature ♛ wt-7' (job first) (index.html:440-443)
- App now: '♛ wt-7 LT-41': job comes from `lostty +job`, unset here (OrcaStack.swift:780-782); helpers likewise show only the cap and wt-7-2
- **Decision (owner): Keep: blank until the agent names a job**
- Test data, not UI: This terminal never set a job; the label shows once it does
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-23-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-23-app.png

## cards-24: Live waiting card shows no 'Task:' line and no now line
- Where: Cards › Card › Task: line and now line (live)
- Artifact: Every agent card has 'Task: …' at the top and 'Asks you: …' / step at the bottom (index.html:582-599)
- App now: Both appear only once the app has captured the request (ExtensionSidebarModel.swift:184-186, hasAsk); the live card's wasn't
- **Decision (owner): Keep: show only with a known request**
- Test data, not UI: The app had not yet seen this terminal's request; the line shows once it has
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-24-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-24-app.png

## side-05: Pill counts differ: Berry '1 1 2' vs '2'; wex '1 2 5' vs '2 2 5'; Canvas '1 3' vs '1 1 3'
- Where: Side menu › Side menu › zone header pills
- Artifact: Waiting / working / total from sample statuses (index.html:687-689)
- App now: Same rule (WexListRows.swift:438-464) on live or fixture data: Berry's two are plain shells (idle) in app-now; 'canvas pan perf' is waiting, not asleep, in r2
- **Decision (owner): Keep (same rule, different data)**
- Test data, not UI: Same counting rule; the test terminals have other statuses
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/side/side-05-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/side/side-05-app.png

## side-07: Ticket prefix 'WE' vs 'LT'
- Where: Side menu › Zone page › Tickets header
- Artifact: 'LT · 3 open' from the zone's own prefix field (index.html:711-712)
- App now: 'WE · 3 open': prefix derived from the zone (CanvasModel.ticketPrefix, WexMenuModel.swift:150), fixture zone named 'wex'
- **Decision (recommended, owner accepted): Keep (data)**
- Test data, not UI: The prefix comes from the zone's name; the test zone is named 'wex'
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/side/side-07-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/side/side-07-app.png

## side-08: No 'manager' pill on the first terminal
- Where: Side menu › Zone page › Terminals
- Artifact: 'side menu' row ends with a 'manager' pill (index.html:708)
- App now: Pill shows only when the zone has a manager pane (WexZonePage.swift:18,61); fixture has none
- **Decision (recommended, owner accepted): Keep (data)**
- Test data, not UI: The test zone has no manager terminal
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/side/side-08-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/side/side-08-app.png

## r2-css-02: c2 has no stuck task row ('swift build -c release · quiet 6m')
- Where: Styles › Card › c2 task strip
- Artifact: Row above the bar: amber '!', '>_', 'swift build -c release', '[412/980] Compiling LosttyKit PaneSharpens.swift', 'quiet 6m · 12:42' in #E6C784 on a 7% amber band (index.html:610, 189-198)
- App now: B-r2-a10-card-c2: no strip at all; the bar sits right under the now line. The maybe-stuck look (PaneTaskRows.swift:100-115, 159-180) never appears in any shot
- **Decision (owner): Re-shoot with a quiet task in c2**
- Test data, not UI: The fake c2 had no long-running task; the app's maybe-stuck row exists
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-css/r2-css-02-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-css/r2-css-02-app.png

## r2-gemini-05: 'canvas pan perf' reads as waiting in the Zone list, and the zone page puts an amber '1' badge on Canvas
- Where: Second look › Side menu › Zone list row 'canvas pan perf'; Zone page › Sub-zones › Canvas
- Artifact: Asleep: hollow #5A5360 ring, dim #A39CAA name, no age; Canvas sub-zone row has no badge (index.html:76, 322, 666, 671)
- App now: Amber ring+dot, bright name, amber '1m'; amber '1' badge on the Canvas row (A-r2-a02, A-r2-a04, A-r2-a08, A-r2-a09)
- **Decision (recommended, owner accepted): Make c4 asleep in the fixture and reshoot**
- Test data, not UI: Same as c4: the fake terminal waits instead of sleeping
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-05-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-05-app.png

## r2-gemini-06: The lit row is wrong: 'zsh ~' at launch, 'contacts sync' after the empty-canvas tap, 'push fix' peeking under the search panel
- Where: Second look › Side menu › lit row
- Artifact: a01: 'side menu' lit (#35303D). a05: no row lit after the tap (index.html:665 .on needs focused; :746 tap clears focused). a08: no lit row under the panel
- App now: a01: 'zsh ~' lit. a05: 'contacts sync' lit while c5's edge is the plain #2C2833. a08: a 10px #35303D band of 'push fix' shows under the dropdown. Code matches the artifact (WexListRows.swift:7-12 needs focusedCard)
- **Decision (recommended, owner accepted): Reshoot with a real click and check**
- Test data, not UI: Which row is lit follows the test's focus at the moment of the shot
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-06-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-06-app.png

## r2-gemini-09: Fixture times differ: every wait reads '1m', c1's task times read '0:00' and '0:11'
- Where: Second look › Side menu rows, card chips, c1 task rows (shots)
- Artifact: sharpen '12m' / 'Waiting 12m', push fix '4m' / 'Waiting 4m'; make lint '0:07', Find where zones load '0:44' (index.html:247, 251, 608-609)
- App now: All waits '1m' / 'Waiting 1m'; make lint '0:00', Explore '0:11' (or '0:08' in a01)
- **Decision (recommended, owner accepted): Backdate the fixture's waits and tasks and reshoot**
- Test data, not UI: The fake terminals all started a minute before the shot
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-09-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-09-app.png

## canvas-16: Minimap: focus outline on 'zsh ~' instead of 'side menu', and 'canvas pan perf' amber instead of dark (asleep)
- Where: Canvas › Side menu › minimap (canvas map)
- Artifact: c1 outlined rgba(232,226,238,.75) 1.5; c4 asleep #3A3540 at .5 (index.html:285-292)
- App now: Same drawing (WexMinimap.swift:103-131); in the shots 'zsh ~' is outlined and c4 is waiting (amber), from the test home's state
- **Decision (recommended, owner accepted): Nothing to change (test data)**
- Test data, not UI: Same minimap drawing; the test focus and statuses differ
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-16-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/canvas/canvas-16-app.png

## cards-20: Artifact draws a pink spinning ring where Claude's 'Mustering…' line goes
- Where: Cards › Card › terminal › working line
- Artifact: A 12px pink ring: the working line's .spin class also picks up the search spinner's CSS (index.html:51 and 138), so its text is clipped away
- App now: Claude's own line '✻ Mustering… (41s · esc to interrupt)'
- **Decision (recommended, owner accepted): Keep the app's (the artifact's ring is a CSS clash)**
- Test data, not UI: A bug in the artifact's made-up terminal line
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-20-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-20-app.png

## cards-28: c1 starts ringed in the artifact; no card is ringed in the app
- Where: Cards › Card › focus ring at start
- Artifact: focused='c1' on load: edge rgba(240,236,244,.8) + 1px .24 ring (index.html:205, 271)
- App now: Restores the saved focus; none in the shots, none on the live window (edge #2B2832)
- **Decision (recommended, owner accepted): Keep: restore saved focus**
- Test data, not UI: The artifact hard-codes c1 as focused; the app restores your last focus
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-28-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-28-app.png

## cards-30: Fixture text colors differ from wex's palette
- Where: Cards › Card › terminal › text colors in the shots
- Artifact: Note text #CFC8D6, dim #8C8496, green #5FCB8A, blue #6FA8FF (index.html:137, 187)
- App now: Shots: note #D8D6DD, dim #908A97, green #7FD39B, blue #7DB4FF (the fake's own escape codes)
- **Decision (recommended, owner accepted): Keep: fixture only**
- Test data, not UI: Colors of the fake terminal text, not the app's
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-30-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/cards/cards-30-app.png

## states-38: Artifact's sample statuses change by themselves
- Where: Task view and behavior › Sample life
- Artifact: 'sharpen' flips waiting↔working every 7 s; working terminals replay lines every 1.3 s (index.html:655-661, 759-760).
- App now: Statuses and output come from real sessions only.
- **Decision (recommended, owner accepted): Keep the app's (real data)**
- Test data, not UI: The artifact fakes status changes on a timer; the app shows real ones
- Before crops: none (behavior)
