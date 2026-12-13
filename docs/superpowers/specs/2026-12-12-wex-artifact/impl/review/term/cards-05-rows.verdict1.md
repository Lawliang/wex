PASS

1eb470943 makes wex rows the artifact's 20pt line (index.html:7 `--term-cell:20px`) over the user's own adjust-cell-height. Classic and Core keep the user's value, and the owner's config file isn't touched.
- `loadOverrideConfig` loads `adjust-cell-height = 17%` after `ghostty_config_load_recursive_files`, so it beats both the user's config and its includes. It runs only when `isMockup` and the edition isn't Core.
- It's wired into both places that load the config: `Ghostty.Config.loadConfig` (with or without a path) and `GhosttySkinApplier.apply`. A skin overlay still loads after it, and skins are paused anyway.
- Moving the file writing into `load(_:named:into:)` keeps mockup.ghostty's text and path the same.
- The grid table shows it: wex has the same rows with or without the user's 30% (c3 108×24), and Classic takes the 30% (109×21: fewer, taller rows). The two halves of the shot are at different zooms, so I judged the row count, not the pixel pitch.
- Expected side effect, which is the decision: the Settings row-height control (TerminalFont, `adjust-cell-height`) no longer changes wex windows.
- Not verified by me: a Core-edition build. The guard `LosttyEdition.current.isCore` (name == "core") is plain enough to trust.
