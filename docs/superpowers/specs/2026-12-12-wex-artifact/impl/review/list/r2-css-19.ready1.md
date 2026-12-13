# r2-css-19 ready (round 1)
- Commit: 88886a437
- Decision: Match the artifact: 22pt.
- Change: WexZoneList (zone mode) gets .padding(.bottom, 6), the last .zg's margin-bottom, on top of the list's 16. Status mode and the zone page are unchanged: in the artifact their last element is a .row (margin-bottom 1, which the app's row runs already pad) or the New agent button (margin-bottom 0).
- Artifact: .zg{margin:4px 8px 6px} (index.html:60), .list padding-bottom 16 (:81). Groups are blocks, so margins between them collapse to 6 (the app's spacing 6) and the first group's 4 sits under the list's 4 padding (the app's top 4 + 4).
- Not verified on screen: the fixture's list is shorter than the menu, so the end of the scroll area isn't visible; checked in code.
