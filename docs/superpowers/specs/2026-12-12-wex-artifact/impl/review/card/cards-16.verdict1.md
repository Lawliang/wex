PASS

Commit `0aa06eac2` raises both the `Task:` text (`TurnPinRows`) and the margin rule (`TurnPinMarginRule`) by `mockupRaise = 1.5` pt in the Lostty/wex window style while leaving other styles untouched. In `cards-16-after.png`, the text and rule align directly with the artifact (text row 22, rule row 50 under the header hairline at 60%/2x, vs 24/52 before), justifying 1.5 pt over 2 pt (which overshot by 1 px).
