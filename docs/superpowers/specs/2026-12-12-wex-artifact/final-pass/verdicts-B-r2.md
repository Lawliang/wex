# Area B, round 2: verdicts

Held up: **0**. The reviewer confirmed every r1 fix (card heights exact, divider `#26222C`, header smoke, sub-zone label, "Edit index.html") and found nothing new.

| ID | Holds? (measured) | Kind | Fixed? |
|---|---|---|---|
| B-02 active ring | No. The artifact focuses a card on mousedown on it (`focused=c.id`) and clears it on a bare canvas click under 4px (`focused=null`); a side-menu row press only moves `sel`. The app does the same: `cardWillFocus`/`cardDidFocus` set `isFocusedCard`, `canvasClicked` clears it. Live: after pressing c1's side-menu row neither side rings c1 (c1 edge `#2C2833` = c2 edge). The artifact's c1 starts focused because its script says `focused='c1'`; my scratch home starts with no focused card. | test data | — |
