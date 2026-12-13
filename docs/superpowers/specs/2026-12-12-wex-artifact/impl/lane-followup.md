# Lane: followup

Four things the lanes found that are left, plus one cleanup. Same rules as every lane (README.md). Each is its own commit and review.

## fu-01: A card with a status line under its terminal hides the terminal's last rows
- Found by: fixture lane, r2-gemini-04 (see review/fixture/r2-gemini-04.*).
- App now: when a card shows a status/now line under its terminal (c3 in the test copy), the terminal's last ~3 rows sit under it, so c3's last lines and its prompt don't show.
- **Decision: fix it so the terminal ends above the status line and every row shows, as in the artifact.**

## fu-02: The side menu row stays lit after the card loses focus
- Found by: fixture lane, r2-gemini-06 (see review/fixture/r2-gemini-06.*).
- App now: a click on empty canvas unfocuses the card (its ring goes), but its side-menu row ('push fix' in the test) stays lit, also under the search panel.
- Artifact: clicking empty canvas clears focus and the lit row (index.html script: the empty-canvas click handler).
- **Decision: match the artifact: no focused card, no lit row.**

## fu-03: First launch with no saved view opens at 100%
- Found by: fixture lane, canvas-07.
- **Decision (owner): keep restoring the last view; a first launch with no saved view opens the way the artifact does (60%, framing the first zone).** The hook is CanvasController.placeIfNeeded().

## fu-04: Claude's own greys in real panes
- Found by: fixture lane, cards-04. Real Claude panes use the theme "custom:lostty", so Claude's prompt box, rules and greys don't use the wex purple-greys (cards-04 crops in the board).
- **Decision (owner): make the wex palette apply to Claude's own colors.** First find where "custom:lostty" comes from. If Lostty writes or ships that theme, give the Orca edition's wex style a theme in the wex palette (index.html CSS --term-fg, dim, rules #2C2833, pink #F27BC4) without changing Core's theme. If it lives only in the owner's own ~/.claude config, change nothing there: write the review request explaining what the owner would switch, and stop.

## fu-05: Cleanup after r2-js-12
- Found by: list lane. The comment at WexCanvasContent.swift:80 is out of date, and `pageRect` now holds the agent menu's frame. Rename and fix the comment. No behavior change.
