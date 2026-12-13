PASS

Commit `9d6631aa2` registers dynamic AppKit tooltip rects on `CardHeaderView` (`superview`) via `NSViewToolTipOwner` for the fold button and each helper row in Thread Mode—necessary because `OrcaStackRows` returns `nil` from `hitTest`. Tooltip strings match the decision and artifact (`index.html:445, 649`): `"Hide helpers"` (and `"Show helpers"` while folded, matching the existing accessibility label), `"Show this helper"`, and `"Back to the main terminal"`. Rects refresh on layout, frame/chevron preference changes, and hide/show.
