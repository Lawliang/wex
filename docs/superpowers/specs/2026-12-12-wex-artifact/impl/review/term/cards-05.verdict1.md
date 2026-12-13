PASS

Commit 4cb4bfe44 does exactly the decision: `font-thicken = true` in the wex (Mockup) base config, cell left at 8.0pt as the owner accepted.
- Scope: `mockupColors` is only loaded by `loadBaseConfig`, which returns early unless `isMockup`; Classic style and Core are untouched, and the user's config still loads after it.
- Strength left at Ghostty's max (255 default) is the right call for "as close as possible 1:1": the after shot (cards-05-after.png, bottom half) is visibly heavier and the lit-pixel ratio (1.57) matches artifact/app-before (1.58).
- Wrap columns unchanged is expected (cell width accepted by the owner).
