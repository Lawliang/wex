PASS

`c05972eb0` changes `WexMenuModel`'s empty-topic fallback from `agent == nil ? "zsh" : "agent"` to `agent?.name ?? "zsh"`, matching `OrcaStack.title(of:royal:agent:)` (`OrcaStack.swift:851`) so untitled agent panes use the agent's name (`Claude`, `Codex`, `Gemini`) consistently across the card header, side menu, search, and Ask prompt.
