# Turn view: your request stays up, and the middle reads as plain steps

Status: built on `orca/turn-view`, 2026-12-11. Not installed, not pushed.

## The problem

Between a request and its answer, a card fills with commands, diffs and
output. In 7,583 measured turns that was about 70% of the rows; what Claude
said on the way was 3%, the answer 10%. A median turn took 68 rows, and only
28% of turns fit one card. The request scrolls away first. A failed build
piped into `tail` gets a green dot: of 45 real failures in a blind test,
Claude's own error flag marked 5.

## What you see

Two parts. Anything that can still change lives in Lostty's own rows; a row
in the terminal is fixed once it scrolls off.

**1. The pin**, above the terminal, under the card's header: 66 points, always
the same height while an agent was asked something in the pane.

    the + button on the bottom bar misses clicks, fix it and try it on a copy ▾
    you said “yes” to: Install it now?
    ● Build the app, to try the moved edge on a copy                        31s

| Row | Shows |
|---|---|
| 1 | Your last real ask, in your words |
| 2 | Your newest words, when they came after the ask. Else the rest of a long ask: `… ` and the first sentence with a request in it |
| 3, the live line | The step Claude is on and its time, `Thinking` between steps. After the turn: `Asks you: …`, `Needs your OK: …`, `Replied: <first sentence>`, `Replied. Still running: iPhone build`, `Turn ended`, `Stopped by an error` |

- The newest words always win row two, so a wrong guess about which message is
  the ask never hides what you just said.
- The live line is the boldest row: a glance at a card you remember reads that
  alone. A time past five minutes on one step turns amber.
- A click opens the rest over the top of the terminal (340 points, then it
  scrolls): the whole ask, what you said since and to what, the last six lines
  of the reply, what still runs, the ask before, and the one switch.

The scripted turn the tests use takes 57 rows without it and 27 with it.

**2. Notes and steps**, in the terminal (`mods/lostty-turn-view`):

      I used a name that doesn't exist there, so I'm fixing it.
        Edit OrcaBar.swift
        Build the app again

- Claude's notes stay word for word, without the bullet. Only the answer has it.
- Each step is one quiet line: Claude's description without its reason (the
  live line shows that while it runs), or the file's name. With no
  description, the command, marked `$`, without the folder it opens with.
- Plain reads in a row share a line: `Read a.ts, b.ts, c.ts, d.ts and 2 more`.
- A word only when needed: `running`, `started`, `failed`, `refused`,
  `stopped`. Never a tick, and never "done".
- A first failure is just the word. A second in a row, or one on something that
  left the Mac, is red with the line that says why.
- `▎` and amber words for what reaches past the code (below).
- The turn ends on the answer. Under it, only `4m 32s, replied 2:41 PM`.
- ctrl+o still shows every command, diff and output.

## Decisions

| Decision | Why | Ruled out |
|---|---|---|
| One line per step, kept | 27% of today's rows; 64% of turns fit one card. Claude Code keeps only about the last 200–250 rows alive: with steps fully hidden, 5 turns of 40 steps kept 2 of 5 requests; with a line each, all 5 | One line per stretch: 23%, loses the names. Settling it all to one line at the end: needs a hook in the text stream, where a fault loses words from the saved conversation |
| The mod only draws rows | A fault costs one plain row | Holding Claude's text as it streams |
| No model writes anything | Claude's words are there and free; one test summary claimed steps that hadn't run | Haiku or Sonnet summaries |
| Pin the last real ask, by rule | Half of turns start with "yes", a finished task or another agent | The latest message. A simple "long messages are asks" rule: right for 126 of 195, against 164 |
| The pin is Lostty's | Survives scrolling, resets and long turns; works for Codex and Gemini | A row drawn by the mod |
| Failures read from the output | 41 of 45 caught, one false alarm | Claude's error flag: 5 of 45 |
| Red on the second failure | 60% of first failures passed on the next try | Red on each: 15% of turns |
| No summary of changes or failures at the end | Your eye should land on the question. Naming failures left open was right 7 times in 20 | `Bar.swift changed · failed once: …` |
| The reason only in the live line | It's a plan written before the step, goes stale, and wraps the row | The reason on every row |

## How it works

    you press Return
      └─ UserPromptSubmit hook → `lostty +claude-state busy`
           ├─ appends your words to turn-view/asks/<pane>.jsonl (0600)
           └─ message {"v":1,"state":"busy","ask":true}
                 → PaneTurns reads the file off the main thread
                 → TurnAsk.replay(lines) → TurnPin
    Claude runs a tool
      ├─ PreToolUse  → {"state":"tool","action":"Build the app, to …"} → live line
      ├─ PostToolUse → {"state":"done","action":"Build the app, to …"} → the step still going, else Thinking
      ├─ PostToolBatch → {"state":"done"}: every step sent at once is over, failed ones too
      └─ lostty-turn-view mod → one line in the terminal
    Claude stops
      └─ Stop hook → appends the end of its reply → `idle` with `ask` → "Asks you: …"

### The asks file

`~/Library/Application Support/Lostty/turn-view/asks/<PANE-UUID>.jsonl`, one
line each, 0600:

    {"at":1796994504262,"by":"you","session":"<id>","text":"…"}
    {"at":1796994504670,"by":"agent","session":"<id>","text":"…"}

| Agent | Your words | Its reply | Session |
|---|---|---|---|
| Claude | `UserPromptSubmit.prompt` | `Stop.last_assistant_message` | `session_id` |
| Codex | `UserPromptSubmit.prompt` | `Stop.last_assistant_message` | `session_id` |
| Gemini | `PreInvocation.lastUserInput`, the turn's first only | not given | `conversationId` |

A turn that ends with no words to keep writes its line with an empty `text`:
Gemini's `Stop`, Claude's `StopFailure`, Codex's `Interrupt`. Esc in Claude
fires no hook, so the app writes that line when the working line leaves the
screen. The next message then reads as a new turn, not as words sent
mid-turn. An empty line never replaces a reply.

- Not kept: a subagent's, a sandboxed run's, and messages that open with a task
  notice or another session's mark. Nor anything from a Claude that a command
  of the pane's Claude started (`claude -p`): the Claude that ran the hook has
  no terminal of its own then, and its hooks say nothing at all.
- A prompt the sharpener rewrote is kept as you typed it: `+sharpen-log` leaves
  both versions beside the file just before the prompt's own hook.
- Text past 8,000 bytes keeps its start and end. Past 256 KB the file is cut to
  half: its last 10 lines whole, and before them your messages with only the
  last 400 bytes of each reply, the oldest going first. Writers hold its lock,
  and the app waits for it to read.
- The agent leaves → the file becomes `.gone`. The same session opened again,
  or Ctrl-Z and `fg`, brings it back; any other start deletes it. The pane
  closes → both go.
- It is plain text, as Claude's own transcript of the same words is: keys are
  hidden when shown, not in the file. Only your account can read it.

### Code

| File | Does |
|---|---|
| `src/cli/claude/asks.zig` | The file |
| `src/cli/claude_state.zig` | Calls it on a prompt, a stop, a start and an exit; says when a step is over |
| `TurnRule.swift` | Which message is the ask; the question a reply ends on; the sentence a long ask hangs on |
| `TurnMask.swift`, `mask.ts` | Hide keys, in the pin and in the terminal rows |
| `PaneTurns.swift` | `TurnLine`, `TurnAsk`, `TurnNow`; `PanePin` is one pane's, so a step anywhere redraws only its own pin |
| `TurnPin.swift` | The three rows and the opened view |
| `ClaudeRuntime.steps` | What each agent does now and since when: the newest of the steps going at once. A helper's steps don't count. A restart hands it on |
| `ExtensionSidebarModel` | Grows the card by the pin's height, as for task rows, so the terminal keeps its size. Saved sizes, and a new card beside it, leave the growth out |
| `Sharpener.modPaths` | Both mods, copied out of the app once per launch and named in `CLAUDE_CODE_PLUGIN_DIRS` |
| `mods/lostty-turn-view/hooks` | `register.ts` draws, `steps.ts` words a step, `verdict.ts` judges it |

### Which message is the ask

| The message | The pin |
|---|---|
| A task's notice, another agent's message | Stays |
| "yes", "go ahead", "continue, with recommend" | Stays; row two: yes to what |
| "B", "the second one", "phone is connected", a command | Stays; row two: what you said |
| A question | Stays; row two: the question |
| Sent mid-turn, or "yes, and…" | Stays; row two: `+ …` |
| Stopped, edited and sent again within five minutes | Takes its place |
| Anything else with a request in it | Becomes the pin |
| Unsure | Stays; row two: `+ …` |

Right for 162 to 164 of 195 messages (83–84%), labelled by one reader. The
Swift port gives the same answer as the tested script on 13,506 of 13,506
messages. `/clear` empties the pin. If the sharpener rewrote the message, the
pin shows your own words.

### What gets a mark

| Mark | When |
|---|---|
| `deletes <path>` | `rm`, `trash`, `find -delete`, resets and the like, outside scratch folders, with `cd` and variables followed |
| `pushes`, `force-pushes` | To main, or a bare push. A branch push is named in grey |
| `publishes`, `your phone`, `installs`, `another computer` | Deploys, releases; installs and launches on the phone; global installs; ssh |
| `stops <app>`, `stops a terminal`, `opens a window` | A named app, a Lostty terminal, a window on your screen |
| `reads a key`, `spends money`, `sends a message` | Key files and logins; Stripe writes; mail and Slack |

The list is partial and says so: it reads the command, not what a script does.

### Keys

Named key shapes, signed tokens, key files, passwords in links, "password is
…", `DB_PASSWORD=…` and long random strings become `••••`, in the pin, the
live line, every step's words and error lines. A key in a picture or an odd-shaped one can't be caught.

## Edge cases

| Case | What happens |
|---|---|
| Narrow card (50 columns) | Same rows; step lines wrap under themselves, the state word last |
| A note longer than the screen, sent before its step | It can keep its bullet: its first rows have scrolled off and can't change |
| A single failure Claude stops on | The row says `failed` and not why; its reply, and ctrl+o, say why |
| Parallel calls, helpers | A line each; the live line shows the newest still going, with its own time; helpers say `started`, since a row can't change after it scrolls |
| Background work after the turn | The live line names it; the terminal never claims nothing runs |
| Scrolled back to an earlier turn | The pin still shows the newest ask: it says what the agent works on, not what you look at |
| Esc, an API error | `stopped`; the live line says `Turn ended` or `Stopped by an error` |
| 200 steps with a note each | All kept; 10.5 s against 9.4 s without |
| Five turns of 40 steps | 5 of 5 requests and answers kept, also after a resize |
| ctrl+o, `--verbose` | Claude Code's own drawing |
| `claude -p` | Output identical, byte for byte |
| Resumed conversation | A short one opens folded. In a long one, rows Claude Code prints before mods load stay plain |
| Switch flipped mid-conversation | Old rows keep their look; new turns change. Changing a scrolled row makes Claude Code print everything again |
| Restart to Update | The pin is rebuilt from the file |
| Small card | The opened pin scrolls within it; its switch stays in reach |
| Split card, or a tab with no agent | The pin is the focused pane's. On one with no request the card gives the pin's height back |
| Codex, Gemini | The pin and live line. Their transcript can't be redrawn. Gemini's reply isn't given, so after its turn the line says `Turn ended` |
| Permission prompts, questions, plans, to-dos | Claude Code's own, untouched |
| Screen reader mode | The mod draws nothing; the pin reads out in full |
| Claude Code changes its mod API | Rows it can't draw fall back to its own |

## Turning it off

The opened pin has one switch, "Show every command". It writes
`turn-view/off`, which the mod reads as each turn starts.

## Measured, and not

Measured: rows saved (7,583 turns); the pin rule (195 messages, one labeller);
the failure rule (113 unseen results); the step lines over 117,238 real steps
(no crash, slowest whole turn 182 ms; amber on 3.7% of steps and in 20% of
turns, red in 2.6%); the mod in real Claude Code 2.1.345 with scripted turns, beside the
sharpener; the hook command with each agent's own input, in a throwaway home.

Not measured: clicks on the pin in the real app; a day of real work; whether
the reason stays in descriptions over a long session; VoiceOver; Codex and
Gemini live; the owner's other plugins together; a plain
window (not a card) that macOS itself brings back after a reboot, whose saved
height still includes the pin.
