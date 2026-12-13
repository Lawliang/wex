# side-10-top round 1 (the top lane's part of side-10; the list lane did rows, headers, chevrons, ›, back, New agent)
- Commit: 26708ea82
- Decision: Match: pointing hand on clickables, I-beam on the search box.
- Change: .backport.pointerStyle(.link) (the list lane's pattern; macOS 15+) on the logo (WexLogo.swift), the side menu toggle (WexCanvasContent.swift), and in the search panel (WexSearch.swift) the scope button, every suggestion/result/Ask row (WexAskRow), the scope menu's options and the source chips. The closed search box gets .horizontalText (the I-beam). The open field is an NSTextField, which shows the I-beam itself; ticket chips (.src.tk, cursor:default) stay the arrow.
- Artifact: .brand cursor:pointer (index.html:26), .tbtn (:18), .sbox cursor:text (:28), .scope (:35), .sug/.res (:36), .smenu button (:41), .src (:46; .src.tk default).
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/side/side-10-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/side/side-10-app.png
- NOT verified on screen: the pointer needs the real mouse over the copy, and the owner is using this Mac. Checked in code and that it builds.
