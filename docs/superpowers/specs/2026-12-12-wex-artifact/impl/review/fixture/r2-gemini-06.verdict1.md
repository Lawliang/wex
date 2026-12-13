FAIL
a01 is right: 'side menu' is lit (#35303D) after the AX focus.
a05 is wrong. The ready file says 'a05-nofocus.png: no row lit', but fx/shoot3/a05-nofocus.png has 'push fix' lit: the row's fill samples (52,48,60) ≈ #35303D at x=300,y=410-437 (2x). The artifact has NO lit row after the empty-canvas tap (index.html:746, the tap clears focused; :665, .on needs focused).
a08 is wrong in the same way: in fx/shoot3/a08-search.png the rounded bottom of the lit 'push fix' row still shows as a band under the search panel, just above 'Website'. That is the band the item reported.
Should be: after the empty-canvas tap, no side-menu row is lit in a05 or a08. First check whether the posted click reached the canvas as an empty-canvas click: does c6 lose its focus edge? If it didn't land, fix the click. If it landed and the row stays lit, the app doesn't clear the lit row on a canvas tap, against WexListRows.swift:7-12 as read. That is a real app bug: report it to the list lane in ready2.
