PASS
Commit 98883b819 drops the .frame(width: 14) around the result row's WexAskMark, which is itself a 13x13 frame, so the name starts 13 + 9 (HStack spacing 9, .res gap 9, index.html:41) after the row padding: the artifact's bare 13pt icon() svg (index.html:339, 806).
Suggestions and the Ask row keep the 14pt slot, correct: the artifact wraps those in .ic (width 14).
r2-css-21-after.png vs r2-css-21-artifact.png: names start at the same x (~95px in both crops).
