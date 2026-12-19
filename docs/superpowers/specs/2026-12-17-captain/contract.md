# Captain • Wex View contract

Claude’s ordinary words and owner messages stay in OrcaAgentFeed. No second chat log. After a short spoken reply, run `wex +captain show < reply.json` for its optional attachment. Same id updates the original attachment in place. Use one id per purpose.

```json
{"id":"cleanup","terminals":["Scroll review"],"sources":["Review finished"],"decision":{"kind":"close","rows":[{"terminal":"Scroll review","detail":"Remembers the trackpad gestures"}]}}
```

Only id is required as a key. Include content. Terminals and sources are optional string arrays. At most one of decision (approve or close, zero-based rows selected by default), promise (string), rule (exact string), receipt (array of {"terminal":"Settings","state":"queued"}). Use "ready":true with a completed promise. Result is app-owned. Keep each signed message within 1476 JSON bytes. `wex +captain tell "Settings" < message` updates the newest matching receipt or adds one. `wex +captain zone` reads the local digest and saved rules.

## Wex View changes

Gemini owns OrcaAgentView.swift integration. Keep existing feed and panel APIs. Enable the panel for the Captain's main pane, respecting the terminal toggle. Observe `@ObservedObject var captain = OrcaCaptain.shared`. Pass the **pane UUID**, not card ID. Use `isCaptain(_ pane: UUID) -> Bool` for the panel and pinned row, `needsYou(_ pane: UUID) -> Bool` for its dot. In the reply group, after the text, iterate `captain.attachments(for: item.id, items: model.items, pane: pane)` with ForEach. Each CaptainAttachment is Identifiable, Equatable with the optional fields above. Use `part.terminals ?? []` etc. Call `captain.visit(name, from: pane)` on a chip. Show only the decision or rule whose id equals `captain.pending(pane)`. For a button call `captain.resolve(part, selected: indices, accept: true, from: pane)` with Set<Int> of checked rows, empty for a rule. Decline with accept false. Display result instead of controls when non-nil. Published revision invalidates views. No view polling needed.

## Files

Astra owns OrcaCaptain.swift, the user-var and job hooks, CLI, tests, README and skill. Under Orca’s captain/ folder, each zone has attachments.json and memory.md. Per-pane digest files let the CLI find the right zone. The model handles approvals and delivery through OrcaTypist. Only owner UI actions can close a terminal.
