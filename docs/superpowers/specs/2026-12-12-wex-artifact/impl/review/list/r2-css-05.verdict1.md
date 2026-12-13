PASS

`d9ba4cefe` replaces `.frame(width: rect.width)` with `.frame(minWidth: min(190, rect.width), maxWidth: rect.width, alignment: .leading).fixedSize(horizontal: true, vertical: false)`, matching `.menu`'s shrink-to-fit sizing (`min-width: min(190px, calc(100% - 28px))`, `max-width: calc(100% - 28px)`, `index.html:105`). Measured widths (283pt at 412pt button, 242pt at 242pt, 180pt at 180pt) confirm it sizes to the longest line, floored at `min(190, button)` and capped at the button width.
