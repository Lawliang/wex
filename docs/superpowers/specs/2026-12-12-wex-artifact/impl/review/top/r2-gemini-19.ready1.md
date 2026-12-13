# r2-gemini-19 round 1
- Commit: e75df4705
- Decision: Match the artifact: add the accent ring.
- Change (WexLogo.swift): WexLogoView's button gets the list lane's WexKeyFocus(radius: 0) (WexListRows.swift, committed in b2e5afda4): focusable, Return/Space switch the logo, and while the keyboard put focus there a 2pt accent (#E5199C) ring just outside its box, square (the logo's .brand box has no radius, as with the fold chevron). Both logos (side menu top, hidden-menu plate) use WexLogoView.
- Artifact: the logo is role=button with tabIndex 0 (index.html:835), so Tab stops there and shows a focus ring (the browser's default; the owner ruled the accent one).
- Before crops: none (behavior).
- Checked: in the test copy, AX focus lands on the logo (focused element: AXButton wex), so it's focusable now; a click/AX focus shows no ring (keyboard only, as :focus-visible).
- NOT verified on screen: the ring itself. It shows only for focus moved by a key, and Tab posted to the inactive test copy doesn't move SwiftUI focus; I didn't bring the copy to the front (the owner is using this Mac). Same limit the list lane noted for its rings.
