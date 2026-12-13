# r2-gemini-17 ready (round 1)
- Commit: 702460f31
- Decision: Match the artifact: cut at the end, always show the box.
- Change: meta lines (branch, folder, "No terminals here yet.") use .truncationMode(.tail) (was .middle). The brief box always draws; with no brief it holds nothing, so it's its padding and border only: 9 + 9 = 18pt tall, as an empty .brief div (8px padding top and bottom + 1px borders = 18px; the app's paddings include the border). With a brief, unchanged.
- Artifact: .meta text-overflow:ellipsis, .brief always appended (index.html:101-102, 704).
- Verified: built; in the copy, the wex page's title, branch, folder, brief and headings sit on the same 2x pixel rows as before (a non-empty brief didn't move). Not verified on screen: an empty brief (every fixture zone has one) and a path long enough to cut.
