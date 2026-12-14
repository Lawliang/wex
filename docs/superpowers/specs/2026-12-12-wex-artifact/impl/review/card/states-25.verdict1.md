PASS

Commit `4d2fb8579` adds `.help(markName(stuck:))` on the 16×16 status mark in `PaneTaskRow` (gated to `LosttyWindowStyle.isMockup`), sharing the exact six strings with `accessibilityLabel` and `index.html:627-630`: `"Maybe stuck"`, `"Waiting"`, `"Working"`, `"Done"`, `"Failed"`, and `"Stopped"`. Inner `.help` overrides the row's tooltip over the mark's frame.
