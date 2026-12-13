# side-09 round 1
- Commit: ea2ef1fa2
- Decision: Move the toggle 6pt left to match the artifact's absolute x.
- Change: WexChrome.buttonX 90 -> 84 (WexCanvasContent.swift:229). The click area (WexChromeHost.hitTest) and the logo/plate x follow from it, so the hidden-menu logo also moves 6pt left (that's half of r2-gemini-11; its own commit does the rest).
- Artifact: .chrome padding-left 14, three .light 12px with gap 8 (ends x 66), gap 8 + .tbtn margin-left 10 -> button at x 84 (index.html:14,17,18).
- Before crops: /private/tmp/claude-501/s/928343410144/scratchpad/diff/side/side-09-artifact.png, /private/tmp/claude-501/s/928343410144/scratchpad/diff/side/side-09-app.png
- After: SPEC/impl/shots/top/side-09-after.png (same 300x80 px region, 2x). Icon's left ink edge: artifact x 181px, before 193px, after 181px.
- Not verified: the test copy started with the side menu hidden, so the after shot shows the plate and logo; the button x is the same either way. The traffic lights stay AppKit's (owner ruled only the toggle).
