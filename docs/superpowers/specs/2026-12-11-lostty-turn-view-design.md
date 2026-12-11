# Turn view: your request stays up, and the middle reads as plain steps

Status: proposed and built on `orca/turn-view`, 2026-12-11. Not installed.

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

**1. The pin**, above the terminal, under the card's header. Three rows,
always the same height while an agent is in the pane:

    the + button on the bottom bar misses clicks, fix it and try it on a copy of
    the app                                                                    ▾
    Build the app, to try the moved edge on a copy                            31s

- Rows one and two: your last real ask, in your words. When it fits one row,
  the second says what came since: `you said "yes" to: Install it now?`, or
  `+ also make it work when the card is small`.
- Row three, the live line: the step Claude is on and its time. After the
  turn: `Asks you: …`, `Replied · 6m ago`, `Replied. Still running: iPhone
  build`, `Stopped`, `Failed`.
- A click opens the rest over the terminal: the whole ask, what you added,
  what Claude ended with, and what still runs. It is the coming-back view.

**2. Notes and steps**, in the terminal (`mods/lostty-turn-view`):

    I used a name that doesn't exist there, so I'm fixing it.
      Edit OrcaBar.swift  +1 −1
      Build the app again, to check the name is right

- Claude's notes stay word for word, without the bullet. Only the answer has
  the bullet.
- Each step is one quiet line: Claude's own description, or the file's name.
  With no description, the command itself, marked `$`.
- A word only when something needs an eye: `running`, `started`, `failed`,
  `refused`, `stopped`. Never a tick, and never "done".
- A failure is red and shows the line that says why.
- `▎` and a word for what reaches past the code: `deletes`, `installs`,
  `pushes`, `publishes`, `your phone`, `opens a window`, `messages …`,
  `reads a key`, `spends money`.
- The turn closes with facts: `4m 32s, done 2:41 PM · OrcaBar.swift changed ·
  failed once: Build the app`.
- ctrl+o still shows every command, diff and output.

## Decisions

| Decision | Why | Ruled out |
|---|---|---|
| One line per step, kept | 27% of today's rows; 64% of turns fit one card | One line per stretch: 23%, and loses the names. Settling it all to one line when the turn ends: looks clean, but hides what was read and steered from, and needs a hook in the text stream, where a fault loses words from the saved conversation |
| The mod only draws rows | A fault costs one plain row | Holding Claude's text as it streams |
| No model writes anything | Claude's words are already there and free; an earlier AI summary confused its reader; one test summary claimed steps that hadn't run | Haiku or Sonnet summaries |
| Pin the last real ask | Half of turns start with "yes", a finished task or another agent | The latest message, whatever it is |
| The pin is Lostty's, not the terminal's | Survives scrolling, resets and very long turns; works for Codex and Gemini | A row drawn by the mod |
| Failures read from the output | Caught 41 of 45, one false alarm | Claude's error flag: 5 of 45 |
| Ask Claude for the reason | "the step, a comma, the reason": 9 of 9 in a small test, 0 of 9 before | Showing the last note as the reason: right 21 of 48 |

## How it works

    you press Return
      └─ UserPromptSubmit hook → `lostty +claude-state busy`
           ├─ appends your words to turn-view/asks/<pane>.jsonl (0600)
           └─ `busy` with `ask: true` → the app reads the file's tail
                 → TurnAsk: which message is the ask → PaneTurns → TurnPin
    Claude runs a tool
      ├─ PreToolUse hook → `tool` action (exists today) → live line
      └─ lostty-turn-view mod → one line in the terminal
    Claude stops
      └─ Stop hook → appends the end of its reply → "Asks you: …"

### Core

- `src/cli/claude/asks.zig`: one JSON line per message or reply:
  `{"at":…,"by":"you"|"agent","text":…}`. Claude's and Codex's `prompt`,
  Gemini's `lastUserInput`. Text past 8,000 characters is cut. The file keeps
  its last 40 lines once past 256 KB. Never written from a sandbox or a
  subagent.
- `TurnAsk.swift`: the rule, no model (below). `TurnMask.swift`: hides keys.
- `PaneTurns.swift`: each pane's ask, what came since, its live line.
- `TurnPin.swift`: the three rows and the opened view.
- `ExtensionSidebarLayout`: the pin above `content()`. The card grows for it
  as it does for task rows, so the terminal keeps its size.

### Which message is the ask

| The message | The pin |
|---|---|
| A task's notice, another agent's message | Stays |
| "yes", "go ahead", "continue, with recommend" | Stays; row two: yes to what |
| "B", "the second one", "done", "phone is connected" | Stays; row two: what you said |
| A question | Row two for this turn; the ask comes back |
| Sent mid-turn, or "yes, and…" | Stacks under the ask |
| Anything else with a request in it | Becomes the pin |
| Unsure | Stacks, so both show |

Right for 84% of 195 hand-labelled messages it had never seen. So a wrong
call must lose nothing: your newest words always show in one of the rows, and
the ask before is one click away. `/clear` empties it. Pictures and pastes
show as `[picture]`, `[pasted text]`.

Long asks (a third don't fit two rows): the opening, then the first sentence
with a request in it, joined by `…`. That showed the real ask for 83 to 86%;
the opening alone, 55 to 61%.

### Keys

Named key shapes, signed tokens, key files, passwords in links, "password is
…", and long random strings become `••••` in the pin. A key in a picture or an
odd-shaped one can't be caught. Commands aren't shown unless Claude gave no
description; those are masked too.

## Edge cases

| Case | What happens |
|---|---|
| Narrow card (50 columns) | Same three rows; lines wrap with a hanging indent |
| Parallel calls, helpers | A line each; helpers say `started`, since a row can't change after it scrolls |
| Background work after the turn | The live line says what still runs; the terminal never claims nothing does |
| Esc | `stopped`; Lostty already notices the missing working line |
| 200 steps | Nothing lost, same speed (measured) |
| ctrl+o, `--verbose`, `claude -p` | Claude Code's own drawing |
| Screen reader mode | The mod draws nothing; the pin reads out in full |
| Claude Code changes its mod API | Rows it can't draw fall back to Claude Code's own |
| Resumed conversation | Older rows may show plain; new turns are right |
| Restart to Update | The pin is rebuilt from the file |
| Codex, Gemini | The pin and live line. Their transcript can't be redrawn |
| Permission prompts, questions, plans, to-dos | Claude Code's own, untouched |

## Turning it off

The opened pin has one switch, "Show every command". It writes
`turn-view/off`, which the mod reads as each turn starts.

## What was measured, and what wasn't

Measured: rows saved (7,583 turns), the pin rule (195 unseen messages, one
labeller), the failure rule (113 unseen results), the mod in real Claude Code
2.1.345 with scripted turns. Not measured: whether the reason stays in
descriptions over a long session, how the folded middle feels after a week,
VoiceOver, and a resumed session in the owner's full setup.
