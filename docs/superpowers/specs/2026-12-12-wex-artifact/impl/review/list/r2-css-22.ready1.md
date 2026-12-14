# r2-css-22 ready (round 1)
- Commit: 0ae21ca40
- Decision: Match the artifact: 12 when empty.
- Change: New agent's top padding is 12 when the zone has no open tickets, 11 otherwise (WexZonePage.swift). With tickets, the ticket run's 1pt bottom padding + 11 = 12 already, matching CSS where the last .row's 1px margin-bottom and .newbtn's 12px margin-top collapse to 12. With none, the button now sits 12 under the Tickets heading (was 11).
- Artifact: .newbtn margin 12px 14px 0 (index.html:103); .row margin 1px 8px (:83).
- Not verified on screen: every fixture zone has tickets; checked in code; built.
