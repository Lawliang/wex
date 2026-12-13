# r2-edge-19 ready (round 1)
- Commit: 3b17b0bcc
- Decision: Match the artifact: not focusable.
- Change: WexZoneHeader's `.focusable()` is now `.focusable(zone != nil)`: a real zone's header still takes Tab, Enter and Space; 'No zone' doesn't, so its accent ring can't show. Its tooltip was already empty (`.help("")` for no zone). Its fold chevron stays a button, as the artifact's .fold is one for every group.
- Artifact: only a real zone's header gets press() (tabindex 0, Enter/Space) and a title (index.html:691-692).
- Not verified on screen: needs Tab presses into the copy (owner's Mac, no keystrokes). AX can't tell either: SwiftUI reports AXFocused as not settable on every header group, real zones included. Checked in code; built.
