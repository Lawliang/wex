# Wex View · Claude
![820 pt · Claude in Wex View](images/wide.png)

## Start with the terminal
![Claude in Wex · Dec 15 capture before the Task rule](images/terminal.png)
Dec 18 · Live Claude pane excerpt, redrawn from its tmux colors. The control text follows the current mode. Keep Claude’s own shortcuts in Terminal.

<svg viewBox="0 0 640 120" xmlns="http://www.w3.org/2000/svg"><rect width="640" height="120" fill="#121212"/><g font-family="monospace" font-size="14"><text x="12" y="22" fill="#8C8496">(ctrl+o to expand)</text><path d="M12 38H628M12 78H628" stroke="#2C2833"/><text x="12" y="63" fill="#CFC8D6">❯</text><text x="12" y="102" fill="#FF6B80">⏵⏵ bypass permissions on</text></g></svg>

![Version 1 · the same test conversation](images/v1.png)

In the Dec 11–12 pin review the owner asked for the same face and divider as the terminal. Keep the eye on one left edge. Wex keeps the task still while Claude’s lines move. Only the prompt needs a box. The surrounding card owns its 1 pt #38333E edge, 12 pt corners, 26 pt background rows and configurable usage, model and Sharpen bar.

## The card
<svg viewBox="0 0 640 196" xmlns="http://www.w3.org/2000/svg"><g fill="#121212" stroke="#51495a"><rect x="1" y="1" width="638" height="194" rx="12"/><path d="M1 37H639M1 99H639"/><rect x="14" y="132" width="612" height="32" rx="7"/></g><g fill="#CFC8D6" font-family="monospace" font-size="14"><text x="18" y="24">Task: latest request</text><text x="535" y="24">Terminal</text><text x="18" y="72">↕ Scroll the turn history</text><text x="18" y="120">● Current step    12s</text><text x="551" y="120">Stop</text><text x="24" y="153">❯ Message Claude</text><text x="18" y="185">Model     Mode</text><text x="530" y="185">◯ Context</text></g></svg>

Use TurnPin’s terminal face (12.5 pt by default) on #121212. Claude orange #D97757 marks the prompt. Reply marks use #CFC8D6, steps #A59EAE and rules #38333E. Green #3DD68C means active or added, amber #E0A93B asks for care and red #F25C69 flags errors or removals. Pair each with words or signs.

## Read a turn
<svg viewBox="0 0 640 64" xmlns="http://www.w3.org/2000/svg"><text x="10" y="37" font-family="monospace" font-size="15" fill="#CFC8D6">❯ Request  →  ⏺ Read file  →  ⏺ Edit  →  ⎿ Diff  →  ⏺ Reply</text></svg>

Pin Wex’s saved short task or the request’s first line above a ─ rule. Hover for the masked request. Keep the full prompt in history. One line names each tool. Fold runs longer than two behind their count and last step. Open the counts on an edit to read changed lines. Code scrolls sideways and Copy takes the whole block. Terminal returns to Claude for raw output and ctrl+o. Wex view brings you back.

![Open edit](images/diff.png)
![Working · Stop interrupts Claude](images/working.png)

## When Claude waits
![Check the command and reason before choosing](images/permission.png)
![Choose a number or type in Terminal](images/question.png)

While work runs, show the current step and its clock when available. Hold one follow-up until Claude finishes. Edit puts it back in the prompt and Cancel drops it. A new card offers starter requests and the folder. When Claude quits, disable input and keep Terminal available.

Deny refuses the call. Allow once covers this call. Hover over Always allow for Claude’s exact scope. When menu rows are missing, use Terminal. A failed turn shows an error and Show output.

## Under 460 pt
![400 pt · combined model and mode menu](images/narrow.png)
![Deny and Allow once stay together](images/permission-narrow.png)

Use one menu, hide the context reading and keep Terminal as an icon. Give the quieter persistent permission its own row only when Claude offers it.

![400 pt · question](images/question-narrow.png)
![400 pt · open edit](images/diff-narrow.png)
![400 pt · Stop stays in reach](images/working-narrow.png)

## What feeds the view
<svg viewBox="0 0 640 142" xmlns="http://www.w3.org/2000/svg"><g fill="#CFC8D6" font-family="monospace" font-size="14"><text x="12" y="24">Conversation JSONL → requests, steps, edits and replies</text><text x="12" y="58">Screen             → mode, permissions and choices</text><text x="12" y="92">Hooks              → working, step time and waits</text><text x="12" y="126">Status line        → model and context ring</text></g></svg>

OrcaAgentFeed joins these by pane. The conversation file updates a message at a time. The context ring measures this session, separate from the outer bar’s plan limits. The test renders have no live status line, step clock or pending command. The sample conversation describes the old header. Its text is fixture data. Captain keeps its own presentation.
