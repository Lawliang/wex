PASS
WexChrome.buttonX changed from 90 to 84 in commit ea2ef1fa2, matching the artifact's exact x (padding-left 14 + three 12px lights + three 8px gaps + 10px margin-left = 84px, index.html:14,17,18). WexChromeHost.hitTest derives its button rect from WexChrome.buttonX, and side-09-after.png visually aligns the toggle icon horizontally with side-09-artifact.png.
