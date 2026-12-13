PASS

Resolved by commit `0aa06eac2` (`cards-16`), which raised the pin's rule 1.5 pt while keeping `TurnPin.overlap` unchanged. Verified visually in `states-37-after.png`: both artifact and app now sit at rule y=50 and task-view top y=60 under the header hairline (10 px gap at 60%/2x, matching `.pin` padding-bottom 4px in `index.html:184`).
