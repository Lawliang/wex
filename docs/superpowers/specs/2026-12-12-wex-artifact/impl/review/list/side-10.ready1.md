# side-10 ready (round 1), list and zone-page part
- Commit: fba51f4ad
- Decision: Match: pointing hand on clickables, I-beam on the search box. (Search box, logo and toggle are the top lane's.)
- Change: `.backport.pointerStyle(.link)` (SwiftUI pointerStyle, macOS 15+, the app's existing Backport helper) on: rows (WexRowChrome: terminal, sub-zone and ticket rows), zone headers (every .zgh, No zone included, as the CSS has it), fold chevrons, ›, the Zone/Status buttons, ‹ back, New agent, and the agent menu's items.
- Artifact: cursor:pointer on .zgh (index.html:61), .fold (:64), .grpby button (:79), .row (:83), .more (:89), .back (:98), .newbtn (:103), .menu button (:106).
- Before crops: scratchpad/diff/side/side-10-artifact.png, side-10-app.png
- Not verified on screen: checking the cursor needs the pointer moved over the copy, and the owner is using this Mac. Checked in code; built.
