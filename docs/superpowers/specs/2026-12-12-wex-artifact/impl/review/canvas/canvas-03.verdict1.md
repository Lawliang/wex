PASS

Commit `2960149a8` replaces Liquid Glass / `.regularMaterial` in `NotificationStackView.swift` and `TerminalNoticeCard.swift` with a flat `LosttyTheme.surfaceRaised` (`#211E26`) fill and 1pt `LosttyTheme.hairline` (`#2C2833`) border, and moves the title (`#F4F1F6`), body/time (`#A39CAA`), primary button (`#E5199C`), secondary button (`#F4F1F6` @ 7%), and icon tiles (`--warn`, `--ok`, `--bad`, `--a`) onto the wex palette (`index.html:7-8, 208`). The after screenshot (`canvas-03-after.png`) confirms the glass bleed is gone and the bubble reads as a crisp flat wex panel.
