# cards-09-unfocused ready (round 1)

- Commit: 6c4d30715 (engine: Config.zig, renderer/generic.zig, renderer.zig, renderer/cursor.zig; wex config in
  LosttyWindowStyle.swift). macos/engine.sh (Debug) run, app built through the lock.
- Decision (owner, via coordinator): the unfocused cursor is drawn as the artifact's #8C8496 outline (index.html:141
  `.card:not(.focus) .cur{background:none;box-shadow:inset 0 0 0 1px #8C8496}`), wex style only; every other config
  draws exactly as before.

## What changed
- New engine option `cursor-color-unfocused` (?Color, default unset). In the renderer's cursor color, an unfocused
  terminal with it set uses it (`renderer.unfocusedCursorColor`); otherwise nothing changes (OSC 12, cursor-color,
  foreground, as before). Only the wex base config sets it.
- wex base config: `cursor-color-unfocused = #8C8496` and `adjust-cursor-thickness = 1` (the outline 2px at 2x = the
  artifact's 1 CSS px; at 1x it would be 2px). The thickness option is Ghostty's own, already drawn by the hollow sprite.
- Classic/Core: neither line is in their config, so their cursor is the same color and thickness as before.

## Test
- renderer/cursor.zig "unfocusedColor: only an unfocused terminal with it set": unset -> null (unchanged), focused ->
  null (unchanged), unfocused + set -> the grey. Passes (filter "unfocusedColor": 75 = 74 baseline + 1).

## Checked in the app (60% zoom, c3's unfocused cursor)
- Outline pixels read (139,132,149) = #8B8495 (the #8C8496 grey after scaling); before: the cursor color #E8E2EE
  (206,200,213). Outline visibly thicker (2px at 100%).
- Shot: SPEC/impl/shots/term/cards-09-unfocused-after.png (left: before, right: after, 4x).

## Not verified
- The focused (solid) cursor: the test window never becomes key; the test covers that focused ignores the option.
- Test window is behind the owner's app; temporary local draw-while-hidden line for shots, never committed.
