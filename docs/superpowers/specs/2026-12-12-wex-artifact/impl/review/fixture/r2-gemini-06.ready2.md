# r2-gemini-06 ready (round 2): the click lands; the lit row staying is an app bug (list lane)

- Commit: none new for this item.
- Checked: the empty-canvas click reaches the canvas. SPEC/impl/shots/fixture/r2-gemini-06-a04-vs-a05.png (from
  fx/shoot3, half size): left a04 after the 'push fix' row press, c6 has its green focus edge; right a05 after the
  click posted to the pid at an empty canvas point, c6's focus edge is gone (plain edge), yet the 'push fix' row
  stays lit (#35303D), and in a08 its band still shows under the search panel.
- So the card focus clears on a canvas tap but the side menu keeps the row lit: against WexListRows.swift:7-12
  (lit needs focusedCard) as the reviewer read it. App bug for the list lane, not test data.
- a01 is right ('side menu' lit). The ready1 claim "a05: no row lit" was wrong; corrected here.
