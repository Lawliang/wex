# Wex skills

Skills that let Claude Code and Codex work with Wex. Wex installs them with its agent hooks
(Claude Integration…) into `~/.claude/skills/` and `~/.codex/skills/`, and updates or removes them with the hooks.
It only touches folders named `wex-*`, and retires the `lostty-*` ones it installed before the rename.

| Skill | What it does |
| --- | --- |
| [wex-close-check](wex-close-check/SKILL.md) | Wex asks it when you close terminals from the canvas, or you ask a terminal whether its work is done: the agent checks for unfinished work and answers `wex +close-check done`, so Wex closes the terminal, or replies with what's left. |
| [wex-open-terminal](wex-open-terminal/SKILL.md) | Opens a visible Wex terminal in a folder (`wex +open-terminal`) and starts Claude or Codex there with a directive, instead of a hidden subagent. |

Each skill is a folder named `wex-<name>` with a `SKILL.md` and any scripts it runs.
