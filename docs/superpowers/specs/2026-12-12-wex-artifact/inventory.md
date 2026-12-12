# wex artifact vs the app: inventory

Spec: `index.html` here (the "wex side menu" artifact, version 1797066711-5bf5).
App: the Orca edition (`edition/orca`) plus `orca/stacked-rows` and `orca/turn-view`, merged on `wex-artifact-port`.

Owner's rule: where both have a feature and the artifact changed it, the artifact wins.
A feature only the app has stays, restyled to fit. Nothing is removed for being absent from the artifact.

Kinds: **both** (artifact changed it: match), **artifact** (build it), **app** (keep, restyle).
Status: todo · doing · close · matches · stuck (needs the owner) · kept.

## Window and side menu

| # | Element (artifact) | Kind | App today | Status |
|---|---|---|---|---|
| S1 | Side menu left of the canvas, 270pt, pushes the canvas, resizable 200–440 by a grip, width remembered | artifact | none: the canvas was the whole window → foundation added the container (WexCanvasContent) | todo |
| S2 | ⌃⌘S and a title-bar toggle button hide/show the menu (width .2s); hidden: wex logo floats in the title bar chrome | artifact | none; ⌃⌘S unbound → foundation added | todo |
| S3 | wex logo: squircle tile + X + "wex"; a tap toggles the block WEX; choice remembered | artifact | none (only the axolotl) → foundation added WexLogoView | todo |
| S4 | "Search or ask" box (32pt, radius 8, border #2C2833 on #0C0B0E) | artifact | none | todo |
| S5 | Search panel: grows to 640pt, suggestions, terminal results, scope menu, "Ask … in all projects" answer | artifact | none | todo |
| S6 | Zone / Status segmented toggle | artifact | none | todo |
| S7 | Zone groups: fold chevron, color square, name, pills (waiting amber, working with smoke, total) | artifact | none (zone labels on the canvas show Orca rollups) | todo |
| S8 | Sub-zones nested inside their parent group, parent color, lighter square (45% mix with white) | artifact | model has sub-zones (CanvasZone.parent), no list | todo |
| S9 | "No zone" group for loose terminals | artifact | none | todo |
| S10 | Terminal rows: status mark (dot+gap+ring; asleep ring only; shell = prompt icon), name, waiting age, hairline between rows, hover/selected fills | artifact | card dots only (CanvasAttentionViews) | todo |
| S11 | Working rows: ASCII smoke behind the row in the zone's color | artifact | OrcaSmoke exists for card headers/stack rows | todo |
| S12 | Row click: select row, pan (0.45s glide) to center the card, keep zoom, flash the pane | artifact | none | todo |
| S13 | Zone header click pans to the zone; › opens the zone page | artifact | none | todo |
| S14 | Status mode: Waiting / Working / Idle / Asleep groups with counts, zone square on each row | artifact | none | todo |
| S15 | Zone page: back, name, branch, folder, brief, sub-zones, terminals, tickets, "New agent in …" | artifact | zone settings sheet, ticket board, AgentRecipe exist; no page | todo |
| S16 | ⌃⌘J jumps to the next waiting terminal, oldest first, round robin | artifact | Jump ⌃⌘J exists: permission → failed → oldest; zooms to 100% | todo |
| S17 | Minimap at the bottom (150pt): zones, cards colored by status, view box, focused card outline, zoom %; click/drag moves | artifact | none (only a zoom meter that shows while zooming) | todo |

## Canvas

| # | Element | Kind | App today | Status |
|---|---|---|---|---|
| C1 | Background #0C0B0E with a dot grid (24pt × zoom, #26222C dots ~1.2px) | both | #0E0B12, 18pt screen-space dots, white .07 | todo |
| C2 | Drag on empty canvas pans; wheel pans; ⌃/⌘-wheel and pinch zoom at the pointer, 15%–150% | both | drag = marquee; scroll pans; pinch and ⌘-scroll zoom; 25%–200% | todo |
| C3 | Programmatic pan glides .45s cubic-bezier(.25,.8,.3,1), zoom unchanged | both | 0.45s ease-out cubic, zoom may change | todo |
| C4 | Zone frames: 2pt solid border in zone color, radius 16, fill 6% color over bg; label above (15pt semibold, square) | both | radius 22, 1pt tint .5 border, fill .06, label pill inside + caption | todo |
| C5 | Sub-zone frames: 1pt border at 55%, 7% fill, radius 12, label "wex › Canvas" 14pt | artifact | domain: radius 16, label pill | todo |
| C6 | Tap on empty canvas clears the active card; a drag keeps it | both | click clears; drag also clears (marquee) | todo |
| C7 | Card sizes give the terminal room (agent cards taller) | both | new card 720×500 | todo |

## Cards

| # | Element | Kind | App today | Status |
|---|---|---|---|---|
| K1 | Card: bg terminal #121015, 1pt hairline border, radius 12, shadow 0 10 30 .45 | both | radius 12, edge #38333E, terminal #121212 | todo |
| K2 | Header 54pt on #17151B: agent icon, line 1 job · crown/helper badge · worktree; line 2 name; status chip (Waiting Nm / Asleep); fold button for helpers | both | Orca stack rows 46pt: logo, job · tier · name, title | todo |
| K3 | Header smoke (ASCII) when working, zone color, hidden below 45% zoom | both | smoke on racing rows | todo |
| K4 | Helper tabs inside the card (46pt rows, spark icon, job · helper badge · wt, name); click shows that helper | both | Thread Mode rows / Tab Mode tabs | todo |
| K5 | Pin: "Task:" + one-line summary, divider under it; tooltip "You asked: …" | both | TurnPin: newest request bold, no label | todo |
| K6 | Now line at the bottom of the terminal: divider above, mark + step (or "Asks you: …"/"Replied: …") + time | both | now line is the pin's 2nd row, at the top | todo |
| K7 | Fade at the top edge of the terminal under the pin (10pt) | both | none | todo |
| K8 | Background task rows above the bar (26pt, mark, kind icon, name, latest line, time; failed first; × dismiss) | both | PaneTaskRows 26pt (orca/stacked-rows) | todo |
| K9 | Task row click shows its output in the terminal's place, "‹ Terminal" header; Esc goes back | both | PaneTaskView, Esc back | todo |
| K10 | Bottom bar 46pt: Prompt (wand) left; usage ring + model menu right; edit mode | both | OrcaBottomBar 46pt | todo |
| K11 | No "Sharpened" row under the bar | both | SharpenLine shown above the task strip | todo |
| K12 | Active card: border white 80% + 1pt 24% outer ring, fades .22s | both | 3pt outer ring (OrcaKinLines), no fade | todo |
| K13 | Waiting question box (amber) / asleep "click to wake" pill | app | PaneSleep veil | todo |

## Only in the app (keep, restyle)

| # | App feature | Plan | Status |
|---|---|---|---|
| A1 | Title bar Jump button with count + ProjectPill | keep in the transparent title bar, right side | kept |
| A2 | Marquee selection by drag | moves to ⇧-drag (plain drag pans, as in the artifact) | todo |
| A3 | Zone label rollups (Orca counts) and folder/brief caption | keep, muted, after the name | todo |
| A4 | Kin lines between royal and helper cards | keep; only the focus ring changes | todo |
| A5 | Tab Mode for helpers | keep as an option | todo |
| A6 | Sharpened line | hidden in wex (artifact: off for now), code kept | todo |
| A7 | Dock (Settings, Usage) and + menu at the bottom | keep | kept |
| A8 | Zoom meter while zooming | keep (minimap shows % too) | kept |

## Team

| Builder | Worktree / branch | Slice |
|---|---|---|
| list | wex-list · wex/list | S6–S16 |
| top | wex-top · wex/top | S1–S5, S17 |
| canvas | wex-canvas · wex/canvas | C1–C7, A2, A3 |
| cards | wex-cards · wex/cards | K1–K4, K10, K12, K13, A4, A5, terminal colors |
| pin | wex-pin · wex/pin | K5–K9, K11, A6 |
