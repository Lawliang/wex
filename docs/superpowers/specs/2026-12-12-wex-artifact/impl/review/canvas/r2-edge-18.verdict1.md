PASS

300434fe8 adds `CanvasZone.shownName` (`name.isEmpty ? "Untitled" : name`). That is the side menu's rule word for word (WexMenuModel.swift:148). The top-level label and both halves of a sub-zone label use it (`parent.map(\.shownName)`, then "\(parent) › \(zone.shownName)"). The label only draws text and has no inline editor, so "Untitled" can't leak into a rename field. The card header is left alone, which is correct: the decision names the canvas label only.
