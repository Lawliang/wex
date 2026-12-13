PASS

- `OrcaBarEdit.swift` (`c5cc6fa4a`) adds `.shadow(color: .black.opacity(0.45), radius: 10, y: 8)` (matching CSS `0 8px 20px rgba(0,0,0,.45)` at `index.html:175`) with symmetric `30pt` padding so the shadow is unclipped and the pill stays centered on the pointer.
- Applied to both `ghost.show` call sites (normal drag and red removing state).
