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
| S1 | Side menu left of the canvas, 270pt, pushes the canvas, resizable 200–440 by a grip, width remembered | artifact | (filled below) | todo |
| S2 | ⌃⌘S and a title-bar toggle button hide/show the menu (width .2s); hidden: wex logo floats in the title bar chrome | artifact | | todo |
| S3 | wex logo: squircle tile + X + "wex"; a tap toggles the block WEX; choice remembered | artifact | | todo |
| S4 | "Search or ask" box (32pt, radius 8, border #2C2833 on #0C0B0E) | artifact | | todo |
| S5 | Search panel: grows to 640pt, suggestions, terminal results, scope menu, "Ask … in all projects" answer | artifact | | todo |
| S6 | Zone / Status segmented toggle | artifact | | todo |
| S7 | Zone groups: fold chevron, color square, name, pills (waiting amber, working with smoke, total) | artifact | | todo |
| S8 | Sub-zones nested inside their parent group, parent color, lighter square (45% mix with white) | artifact | | todo |
| S9 | "No zone" group for loose terminals | artifact | | todo |
| S10 | Terminal rows: status mark (dot+gap+ring; asleep ring only; shell = prompt icon), name, waiting age, hairline between rows, hover/selected fills | artifact | | todo |
| S11 | Working rows: ASCII smoke behind the row in the zone's color | artifact | | todo |
| S12 | Row click: select row, pan (0.45s glide) to center the card, keep zoom, flash the pane | artifact | | todo |
| S13 | Zone header click pans to the zone; › opens the zone page | artifact | | todo |
| S14 | Status mode: Waiting / Working / Idle / Asleep groups with counts, zone square on each row | artifact | | todo |
| S15 | Zone page: back, name, branch, folder, brief, sub-zones, terminals, tickets, "New agent in …" | artifact | | todo |
| S16 | ⌃⌘J jumps to the next waiting terminal, oldest first, round robin | artifact | | todo |
| S17 | Minimap at the bottom (150pt): zones, cards colored by status, view box, focused card outline, zoom %; click/drag moves | artifact | | todo |

## Canvas

| # | Element | Kind | App today | Status |
|---|---|---|---|---|
| C1 | Background #0C0B0E with a dot grid (24pt × zoom, #26222C dots ~1.2px) | both | | todo |
| C2 | Drag on empty canvas pans; wheel pans; ⌃/⌘-wheel and pinch zoom at the pointer, 15%–150% | both | | todo |
| C3 | Programmatic pan glides .45s cubic-bezier(.25,.8,.3,1), zoom unchanged | both | | todo |
| C4 | Zone frames: 2pt solid border in zone color, radius 16, fill 6% color over bg; label above (15pt semibold, square) | both | | todo |
| C5 | Sub-zone frames: 1pt border at 55%, 7% fill, radius 12, label "wex › Canvas" 14pt | artifact | | todo |
| C6 | Tap on empty canvas clears the active card; a drag keeps it | both | | todo |
| C7 | Card sizes give the terminal room (agent cards taller) | both | | todo |

## Cards

| # | Element | Kind | App today | Status |
|---|---|---|---|---|
| K1 | Card: bg terminal #121015, 1pt hairline border, radius 12, shadow 0 10 30 .45 | both | | todo |
| K2 | Header 54pt on #17151B: agent icon, line 1 job · crown/helper badge · worktree; line 2 name; status chip (Waiting Nm / Asleep); fold button for helpers | both | | todo |
| K3 | Header smoke (ASCII) when working, zone color, hidden below 45% zoom | both | | todo |
| K4 | Helper tabs inside the card (46pt rows, spark icon, job · helper badge · wt, name); click shows that helper | both | | todo |
| K5 | Pin: "Task:" + one-line summary, divider under it; tooltip "You asked: …" | both | | todo |
| K6 | Now line at the bottom of the terminal: divider above, mark + step (or "Asks you: …"/"Replied: …") + time | both | | todo |
| K7 | Fade at the top edge of the terminal under the pin (10pt) | both | | todo |
| K8 | Background task rows above the bar (26pt, mark, kind icon, name, latest line, time; failed first; × dismiss) | both | | todo |
| K9 | Task row click shows its output in the terminal's place, "‹ Terminal" header; Esc goes back | both | | todo |
| K10 | Bottom bar 46pt: Prompt (wand) left; usage ring + model menu right; edit mode | both | | todo |
| K11 | No "Sharpened" row under the bar | both | | todo |
| K12 | Active card: border white 80% + 1pt 24% outer ring, fades .22s | both | | todo |
| K13 | Waiting question box (amber) / asleep "click to wake" pill | app | | todo |

## Only in the app (keep, restyle)

(filled as found)
