PASS

- `OrcaBarEdit.swift` (`10baf017e`) maps every module in `OrcaBarPill.icon` to its own path (`model`, `wand`, `context` pie, `ram` stick, `usage`/`cpu` chip per `ART.usage=ART.cpu`) at `width: 1.25 * 20 / 16`, matching `index.html:477-482, 553`.
- Verified in `r2-gemini-10-after.png`: Usage, Context window, CPU, and RAM pills each draw the right icon with consistent stroke weight.
