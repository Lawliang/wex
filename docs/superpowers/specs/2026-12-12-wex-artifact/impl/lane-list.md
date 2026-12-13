# Lane: list

Side menu list, rows, menu model, zone page.

Do the items in this order. Each is its own commit and its own review.

## side-01: App lists a card's helper tabs as their own rows and counts them
- Where: Side menu › Side menu › zone group › terminal rows
- Artifact: One row per pane only; helper tabs (c1's 'Gemini 1', 'Gemini 4') never appear in the list, and wex totals 5 (index.html:311 allPanes = cards.flatMap(c.panes); :686 counts)
- App now: Each stacked helper is a row ('Gemini 1', 'Gemini 2' under 'side menu'), and the wex total pill reads 7 (WexMenuModel.swift:165-166 uses OrcaStack.rows; app-now.png)
- **Decision (owner): Match the artifact: list only each card's main pane(s), not helpers**
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/side/side-01-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/side/side-01-app.png

## side-02: Row's waiting age runs on its own clock, so it disagrees with the card ('2m' vs 'Waiting 3m')
- Where: Side menu › Side menu › waiting row age
- Artifact: Row '12m' and card chip 'Waiting 12m' read the same p.since (index.html:666 and card chip)
- App now: Row counts from when the side menu first saw the wait (resets on relaunch, floor 1m): WexMenuModel.swift:171-175; the card chip uses CanvasAttention.waitingSince (OrcaStack.swift:812-815). app-now: row '2m', card 'Waiting 3m'
- **Decision (owner): Use the card's clock (CanvasAttention.waitingSince) for the row**
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/side/side-02-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/side/side-02-app.png

## side-10: No hand or text cursor: arrow everywhere
- Where: Side menu › Side menu › every clickable element
- Artifact: cursor:pointer on logo, toggle, rows, zone headers, chevrons, ›, back, scope, suggestions, New agent; cursor:text on the search box (index.html:18,26,28,41,61,64,83,89,98,103)
- App now: Default arrow (no NSCursor in WexSideMenu/List/Search; only the grip sets resizeLeftRight, WexCanvasContent.swift:194)
- **Decision (recommended, owner accepted): Match: pointing hand on clickables, I-beam on the search box**
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/side/side-10-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/side/side-10-app.png

## side-11: No focus look on search box, Zone/Status, chevrons, ›, back, toggle, New agent
- Where: Side menu › Side menu › keyboard focus
- Artifact: 2px accent outline on .sbox, .grpby button, .fold, rows/headers; toggle and New agent light on :focus-visible (index.html:19,29,63-64,79,104)
- App now: Accent ring only on rows and zone headers (WexListRows.swift:65-69,367-371); 'No zone' header is focusable but does nothing (artifact: not focusable)
- **Decision (recommended, owner accepted): Match: add the accent ring to each**
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/side/side-11-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/side/side-11-app.png

## side-13: Menu is 4pt taller and lists your own recipes too
- Where: Side menu › Zone page › agent menu
- Artifact: Exactly Coordinator, Worker, Verifier (index.html:265); top border at y 594 (2x)
- App now: AgentRecipe.all(): built-ins plus user recipes (no blurb for those) (WexZonePage.swift:278-290); top border at y 586, each item ~1.5-2pt taller (shots/list-menu.png)
- **Decision (recommended, owner accepted): Match the item heights; keep user recipes**
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/side/side-13-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/side/side-13-app.png

## r2-css-05: At a wide side menu the agent menu stretches to the button's width
- Where: Styles › Zone page › agent menu
- Artifact: .menu is shrink-to-fit: min(190, 100%-28) to 100%-28; its widest line ('Plans, hands out tickets, takes the manager seat', 11px) makes it ~268pt; at 270pt menu width it clamps to 242 (index.html:105, 716)
- App now: WexRecipeMenu.frame(width: rect.width): always the button's width, 412pt at the 440pt menu (WexZonePage.swift:86-92)
- **Decision (owner): Match the artifact: size to the longest line, capped at the button**
- Before crops: none (behavior)

## r2-css-19: The list ends 16pt under the last group; the artifact leaves 22pt
- Where: Styles › Side menu › zone list end
- Artifact: Last .zg's margin-bottom 6 + .list padding-bottom 16 (index.html:60, 81)
- App now: padding(.bottom, 16) only (WexTerminalList.swift:207, 273)
- **Decision (recommended, owner accepted): Match the artifact: 22pt**
- Before crops: none (behavior)

## r2-css-20: The hairline under a keyboard-focused row stays
- Where: Styles › Side menu › rows › keyboard focus
- Artifact: .row:focus-visible+.row::before hides the next row's hairline too (index.html:87)
- App now: ruled() hides it for hover and lit rows only; focus hides just the row's own (WexListRows.swift:16-18, 71)
- **Decision (recommended, owner accepted): Match the artifact**
- Before crops: none (behavior)

## r2-css-22: With no tickets, the button sits 1pt higher
- Where: Styles › Zone page › New agent button
- Artifact: .newbtn margin-top 12 after the Tickets heading (index.html:103)
- App now: padding top 11, relying on the rows' 1pt that isn't there when the list is empty (WexZonePage.swift:71-74)
- **Decision (recommended, owner accepted): Match the artifact: 12 when empty**
- Before crops: none (behavior)

## r2-edge-02: A terminal with no title yet is 'agent' in the side menu but 'Claude' on its card
- Where: Text and edge cases › Side menu › terminal row vs card header › name
- Artifact: A terminal has one name, p.name, used by its row, its card header, search and the map alike (index.html:442, 664).
- App now: Side menu, search and the Ask prompt fall back to 'agent' (shell: 'zsh') when a pane has no title or topic (WexMenuModel.swift:183). The card header falls back to the agent's own name: 'Claude', 'Codex', 'Gemini' (OrcaStack.swift:819-822). So a fresh Claude card reads 'Claude' on the canvas and 'agent' in the list.
- **Decision (owner): Use the agent's name ('Claude') in both**
- Before crops: none (behavior)

## r2-edge-05: Long names wrap on the artifact's zone page; the app keeps each on one line with '…'
- Where: Text and edge cases › Zone page › title, back button, New agent button
- Artifact: The h2 (flex:1), the '‹ parent' back button and '＋ New agent in <zone>' (both flex boxes with no nowrap) all wrap onto a second line (index.html:98, 100, 103, 700-716).
- App now: Title: lineLimit(1) at 17pt bold (WexZonePage.swift:23-27); back: a 17.55pt-high frame, so one line cut with '…' (137-141); New agent: lineLimit(1) in a fixed 21pt row (252-259).
- **Decision (recommended, owner accepted): Wrap the title only**
- Before crops: none (behavior)

## r2-edge-15: The branch line pops in after the page opens, and a zone without a folder shows neither line
- Where: Text and edge cases › Zone page › branch and folder lines
- Artifact: Both lines always show, at once: '⎇ <branch>' then the folder (index.html:703).
- App now: The branch comes from a git call started when the page opens, so the page first draws without it and everything below moves down a line when it arrives (WexTerminalList.swift:110-116, 160-171). A zone with no start folder gets no branch and no folder line; an empty brief hides the brief box (WexZonePage.swift:30-45).
- **Decision (recommended, owner accepted): Reserve the branch line's room while it loads**
- Before crops: none (behavior)

## r2-edge-19: Tab stops on the 'No zone' header in the app; the artifact skips it
- Where: Text and edge cases › Side menu › No zone header › keyboard
- Artifact: Only a real zone's header gets press() (tabindex 0, Enter/Space); 'No zone' is not focusable and has no tooltip (index.html:691-692).
- App now: Every header is .focusable(), 'No zone' included; Enter or Space on it does nothing, and its accent ring shows (WexListRows.swift:367-386).
- **Decision (recommended, owner accepted): Match the artifact: not focusable**
- Before crops: none (behavior)

## r2-js-08: Opening a zone page or going back keeps the list's scroll; the artifact starts at the top
- Where: Behavior › Side menu › opening a zone page and going back
- Artifact: openZone and ‹ Back redraw without keepScroll, so the list is at the top each time (index.html:676, 701, 738-741)
- App now: Page and home swap inside the same ScrollView with no reset, so a scrolled-down list opens the page scrolled down too, and back returns to wherever it was (WexTerminalList.swift:198-214)
- **Decision (recommended, owner accepted): Match the artifact: scroll to the top on open and back**
- Before crops: none (behavior)

## r2-js-09: ⌃⌘J and a search result scroll the list to the row; the first jump starts after the focused pane
- Where: Behavior › Side menu › ⌃⌘J and search results
- Artifact: jump() and jumpTo() select the row but don't scroll the list; the first ⌃⌘J goes to the oldest wait (index.html:736-737, 801)
- App now: Both set `reveal`, scrolling the row into view over .2s; the first jump starts after the focused pane (WexTerminalList.swift:121-132; WexCanvasContent.swift:52-55)
- **Decision (recommended, owner accepted): Keep the scroll, start from the oldest**
- Before crops: none (behavior)

## r2-js-12: With the agent menu open, a click on a row only closes the menu
- Where: Behavior › Side menu › zone page › agent menu open
- Artifact: Mousedown outside closes the menu and the click still lands: a row pans, a ticket opens, Back goes back; rows keep their hover (index.html:719)
- App now: A see-through catcher covers the page: the first click only closes the menu, and rows under it show no hover (WexZonePage.swift:78-87)
- **Decision (recommended, owner accepted): Match the artifact: let the click through**
- Before crops: none (behavior)

## r2-gemini-15: Status rows' marks and ages sit 1pt lower than their names
- Where: Second look › Side menu › Status tab rows
- Artifact: sharpen: mark y 321-344, name 323-345, age 324-339 (2x px)
- App now: mark 323-346, age 326-341, zone square 1px lower; Zone-mode rows line up (A-r2-a03-side-status.png)
- **Decision (recommended, owner accepted): Match the artifact: drop the extra nudge in Status rows**
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-15-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/r2-gemini/r2-gemini-15-app.png

## r2-gemini-17: Long branch or folder paths cut in the middle, and an empty brief hides its box
- Where: Second look › Zone page › branch and folder lines; brief box
- Artifact: .meta ellipsis at the end; the brief box always shows (index.html:101-102, 704)
- App now: .truncationMode(.middle) (WexZonePage.swift:108); brief box only when non-empty (:32)
- **Decision (recommended, owner accepted): Match the artifact: cut at the end, always show the box**
- Before crops: none (behavior)

## r2-gemini-20: Rows, zone headers, switch and zone-page boxes use squircle corners
- Where: Second look › Side menu › rounded shapes
- Artifact: CSS border-radius: circular arcs (6-9px)
- App now: RoundedRectangle(cornerRadius:) defaults to .continuous in WexListRows.swift:63,175,221,366, WexTerminalList.swift:243-258, WexZonePage.swift:42-43,263,296,326, WexToast.swift:32; WexSearch and WexMinimap pass .circular
- **Decision (recommended, owner accepted): Match the artifact: pass style: .circular everywhere**
- Before crops: none (behavior)
