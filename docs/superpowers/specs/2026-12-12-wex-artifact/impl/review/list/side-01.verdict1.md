PASS

`WexSnapshot.mainPanes(of:)` filters out stacked helpers using the same same-card spawn-parent test as `OrcaStack.rows(of:)`, while preserving all owner-made split panes (verified in `side-01-after.png`: `c3` still lists both `Gemini 3: self-check` and `zsh · build`, and `wex` totals 5). `WexListModel.followCanvas()` and `jump()` also handle the hidden helpers cleanly by selecting the card's main pane and restricting `⌃⌘J` to listed panes.
