# r2-css-10 round 1
- Commit: f98342cb6
- Decision: Match the artifact: pad the lines to 1.5 / 1.35.
- Change (WexSearch.swift): WexAskThinking's Text gets .padding(.vertical, halfLeading 2.125) + lineSpacing 4.25, so its line is 20.25pt (16 + 4.25), inside the existing 4+4. The 'Terminals' heading gets 1.85pt more (13 -> 14.85), put below the glyphs: Chrome draws them at the line's top, and the shots line up that way (with the 1.85 split evenly the heading sat 1pt below the artifact's).
- Artifact: .ans line-height 1.5, .think padding 4 0 (index.html:40,48); .ah2 11px 600, padding 8 14 4, inherits 1.35 (index.html:50, body font line 9). DOM: .think 28.25 tall, .ah2 26.85 tall.
- Before crops: none (behavior). Artifact refs I shot: SPEC/impl/shots/top/r2-css-10-artifact-thinking.png, SPEC/impl/shots/top/r2-css-10-artifact-terminals.png
- After: SPEC/impl/shots/top/r2-css-10-after-thinking.png, SPEC/impl/shots/top/r2-css-10-after-terminals.png (same regions, 2x; thinking shot via a WEX_ASK_FAKE run, no model call)
- Measured (2x px, from the dropdown's top border): thinking dropdown is 168 artifact / 169 app tall, text top 104 / 105. 'Terminals' glyph top 33px below the scope button in both.
- Left / not this item: the first result's name sits 1pt lower in the app than in the artifact (Terminals->name 55px app vs 53px artifact). The heading box is right (26.85); it's the result row's own 13pt text sitting 1pt lower inside its 30pt row than Chrome's. Before this change the short heading hid it (rows were ~1pt high then).
