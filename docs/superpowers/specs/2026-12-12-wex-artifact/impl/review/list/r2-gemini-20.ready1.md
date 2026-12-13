# r2-gemini-20 ready (round 1)
- Commit: 567a5ce5e
- Decision: Match the artifact: pass style: .circular everywhere.
- Change: every RoundedRectangle(cornerRadius:) in WexListRows (row fill, row and header keyboard rings, row smoke clip, zone square, header fill, › hover), WexTerminalList (Zone/Status box and segments), WexZonePage (brief box, back hover, New agent's dashed border, agent menu box and item hover) and WexToast (the toast, listed in this item; the file had no other uncommitted edits when committed) now passes style: .circular. Capsules in my files (pills, count pills, the waiting badge) pass style: .circular too, since CSS's border-radius on a short box is circular as well. The new WexKeyFocus ring already used .circular. WexSearch and WexMinimap already did.
- Artifact: CSS border-radius draws circular arcs.
- After: impl/shots/list/r2-gemini-20-after.png (zone list; at 6-9pt radii the change is a pixel or so at each corner).
