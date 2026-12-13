PASS

- `OrcaBottomBar.swift` (`782678622`) matches all three tooltip strings in `index.html:501-502` verbatim:
  - non-Claude: `"Sharpens prompts in a Claude terminal."`
  - on: `"Sharpening this terminal's prompts. Click to send them as typed."`
  - off: `"Sharpen this terminal's prompts: a sloppy one is rewritten before Claude reads it."`
- Returns `""` while `edit.editing`, matching `barEdit ? '' : tip`.
