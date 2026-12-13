PASS

- `OrcaBarEdit.swift` (`809dbe2c0`) positions the pills panel `8 * zoom` below the card's bottom edge with height `67 * zoom` (`pillsHeight = 8 + 34 + 25`) and scales the world-sized `OrcaBarPills` (including its 8pt top padding) via `OrcaWorldScale(zoom: edit.zoom)`, giving a 16-world-pt gap matching `index.html:167, 552`.
- Verified in `r2-css-04-after.png` and `r2-gemini-10-after.png`: at 60% zoom, the pill size and gap below the card scale cleanly with the card.
