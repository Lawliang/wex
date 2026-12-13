# r2-css-21 round 1
- Commit: 98883b819
- Decision: Match the artifact: 13pt slot.
- Change (WexSearch.swift): the result row's WexAskMark loses its .frame(width: 14); WexAskMark is already a 13x13 frame, so the name now starts 13 + 9 after the row's padding. Suggestions and the Ask row keep their 14pt slot (the artifact wraps those in .ic, width 14).
- Artifact: results use icon(x.p) bare (index.html:806): <svg width="13" height="13"> (index.html:339); .res gap 9 (index.html:36). Suggestions use .ic width 14 (index.html:37).
- Before crops: none (behavior). Artifact ref I shot: SPEC/impl/shots/top/r2-css-21-artifact.png
- After: SPEC/impl/shots/top/r2-css-21-after.png
- Measured (2x px, first ink of the name from the dropdown's left border): artifact 75 ('side menu'), before 77 ('side menu'), after 76 ('zsh ~': the fixture changed under me, so the first glyph is a z, whose side bearing differs from s by about half a px).
