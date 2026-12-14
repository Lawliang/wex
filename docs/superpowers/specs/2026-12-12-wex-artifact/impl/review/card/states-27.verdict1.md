PASS

Commit `827b9aeb0` disables the task view fade in the Lostty/wex window style (`PaneTaskOverlay` uses `.transition(.identity)` and `ExtensionSidebarLayout` uses `.animation(nil, value: model.openTaskID)`), while keeping the 0.15 s ease-out fade in other styles. Verified no other `withAnimation` wraps `openTaskID` mutations. Matches `index.html:200, 650`.
