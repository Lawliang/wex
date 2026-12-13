# r2-css-16 ready (round 1)

- Commit: c5cc6fa4a
- Decision: Match the artifact: add the shadow.
- Changed (OrcaBarEdit): the held pill is `OrcaBarEdit.held`: the pill with `.shadow(color: .black.opacity(0.45),
  radius: 10, y: 8)` (CSS blur 20 ≈ SwiftUI radius 10) and 30pt of room on every side so the panel doesn't clip
  the shadow; the panel still centers on the pointer, so the pill stays centered on it. Both ghost.show calls
  (start and the red "removing" swap) use it.
- Artifact: index.html:175 `.bghost .pl{box-shadow:0 8px 20px rgba(0,0,0,.45)}`.
- Not verified live: needs a real drag; read in code.
