FAIL

The `WexKeyFocus` modifier and its use on Zone/Status, fold chevrons, › (including revealing › via `moreFocused`), ‹ back, and New agent (lighting border + text on keyboard focus) are solid. However, `side-11` is assigned only to the `list` lane (it is not in `lane-top.md` or any other lane; per `README.md`, make the smallest needed change in the other lane's files and note it in the ready file).

Still missing from `side-11`:
- Search box (`.sbox:focus-visible{outline:2px solid var(--a)}`, `index.html:29`) in `WexSearch.swift`: 2pt accent ring outside the 8pt-radius search box (`WexKeyFocus(radius: 8)`).
- Side menu toggle (`.tbtn:focus-visible{background:var(--r);color:var(--t);outline:none}`, `index.html:19`) in `WexCanvasContent.swift`: keyboard-focusable and lights with `surfaceRaised` (`#211E26`) background and `textPrimary` (`#F4F1F6`) foreground on keyboard focus.
- Minor detail: in `WexKeyFocus`, `radius: 0` (`.fold`) currently draws `cornerRadius: 2` (`radius + 2`); CSS `outline` on `border-radius: 0` has square corners (`radius > 0 ? radius + 2 : 0`).
