# cards-05-rows ready (round 1)

- Commit: 1eb470943 (LosttyWindowStyle.swift, Ghostty.Config.swift, SkinsRuntime.swift; no engine change). App built through
  the lock.
- Decision (owner, via coordinator): in wex windows rows are the artifact's height (17%, a 20pt line), even though the
  owner's ~/.config/lostty/config sets adjust-cell-height = 30% and loads after the wex base. Classic and Core keep the
  user's setting. Don't edit the owner's config. Artifact: index.html:7 `--term-cell:20px`.

## What changed
- `LosttyWindowStyle.loadOverrideConfig`: loads a one-line file (`adjust-cell-height = 17%`, in the caches folder
  next to mockup.ghostty) AFTER the user's config and its includes, only when the window style is wex (Mockup) and the
  edition isn't Core. Called at both config load sites: Ghostty.Config.loadConfig (the app's config) and
  GhosttySkinApplier.apply (per-pane reloads), before any skin overlay.
- The shared file writing moved into one `load(_:named:into:)` helper; mockup.ghostty's text is unchanged.

## Checked on my test copy, scratch home config `adjust-cell-height = 30%` (mirrors the owner's)
| state | c3 grid | wt-9 grid | home grid |
|---|---|---|---|
| wex + user 30% | 108x24 | 56x18 | 66x15 |
| Classic + user 30% | 109x21 | 56x17 | 66x13 |
| wex, back again | 108x24 | 56x18 | 66x15 |
| wex, no user config (17% only) | 108x24 | 56x18 | 66x15 |
So wex rows are the same with or without the user's 30% (20pt), and Classic takes the 30% (fewer, taller rows).
Shot: SPEC/impl/shots/term/cards-05-rows-after.png (left: wex with the user's 30%, right: Classic with it).

## Not verified
- A Core-edition build (the guard is `!LosttyEdition.current.isCore`); my test copy is Orca.
- Test window is behind the owner's app; temporary local draw-while-hidden line for shots, never committed.
