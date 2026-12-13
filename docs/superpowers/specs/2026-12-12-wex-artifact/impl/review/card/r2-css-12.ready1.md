# r2-css-12 ready (round 1)

- Commit: 41602ceac
- Decision: Match the artifact: drop the spacer's 6 and its gap.
- Change (OrcaStack.swift, head()): `Spacer(minLength: 6)` is gone; the words' VStack takes
  `.frame(maxWidth: .infinity, alignment: .leading)` (wex's `.mt{flex:1}`), so the title truncates 10pt (the HStack's
  spacing) before the diff chip / Checking… / status chip / fold button, or at the 10pt trailing padding when there is
  none (conditional chips that draw nothing take no gap). Before: 10 + 6 + 10 = 26pt before a chip, 16pt of dead room
  with none. The frame comes after `.orcaSmokeText()`, so the smoke still keeps clear of the words' own width only.
- Artifact: `.ch{gap:10px;padding:0 10px 0 14px}` (index.html:121), `.mt{flex:1;min-width:0}` (index.html:124).
- Before crops: none (behavior).
- Not verified on screen: the test canvas has no title long enough to truncate, and renaming a card needs the test copy
  in front (Change Tab Title's field), which would take focus from the owner. Built; the header looks unchanged for
  the fixture's short titles.
