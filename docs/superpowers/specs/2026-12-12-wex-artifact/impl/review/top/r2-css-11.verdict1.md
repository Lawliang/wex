PASS
Commit 7ba0b74b9 matches the artifact's .toast geometry and wrapping (index.html:208):
- 12.5pt text with 1.875pt lineSpacing and 1.875pt bottom leading gives a 16.875pt line (1.35×), plus 8pt vertical / 15pt horizontal padding (7/14 inner + 1pt strokeBorder) = 32.875pt (~33pt) tall.
- lineLimit(1) is removed, fixedSize(horizontal: false, vertical: true) + frame(maxWidth: geo.size.width / 2) allows wrapping at half the canvas width.
- r2-css-11-after.png matches r2-css-11-artifact.png in height, width, and glyph placement.
