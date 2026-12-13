PASS

6c4d30715 draws an unfocused wex cursor as the artifact's #8C8496 1px outline (index.html:141), and every other config is unchanged.
- `cursor-color-unfocused` defaults to unset. `unfocusedColor` returns null when the terminal is focused or the option is unset, so the old order (OSC 12, cursor-color, foreground) runs untouched. Only the wex base config sets it. tmux's scroll-hide trick still works: `hidden_cursor_color` is caught in `cursor.style()` (cursor.zig:81) before any color is chosen.
- `adjust-cursor-thickness = 1` is an absolute +1 on the default 1px, so the outline is 2px at 2x = 1pt, the artifact's 1 CSS px. Measured outline is #8B8495, before #E8E2EE. The shot shows the dimmer, slightly thicker hollow box.
- Minor, wex only, not blocking: that thickness also widens a bar or underline cursor if a program asks for one (DECSCUSR), from 1px to 2px. That's harmless, since the artifact only has the block.
