PASS

`WexMenuModel` drops its separate `waitingSince` tracking dictionary and reads `CanvasAttention.shared.waitingSince(pane.id)` directly for waiting panes, matching `OrcaStack.waited(_:)` (`OrcaStack.swift:842-845`) in both clock source and minute rounding (`max(1, Int(now.timeIntervalSince(since) / 60))`, defaulting to `1` when nil).
