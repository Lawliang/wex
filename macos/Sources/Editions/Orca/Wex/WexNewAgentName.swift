#if os(macOS)
import Foundation

/// A new agent's name until it names itself, as wex numbers them: its
/// recipe lowercased and one more than the terminals already in its zone,
/// "worker 3" (the artifact's newAgent).
@MainActor
enum WexNewAgentName {
    private(set) static var byPane: [UUID: String] = [:]

    static func name(recipe: String, terminalsInZone: Int) -> String {
        "\(recipe.lowercased()) \(terminalsInZone + 1)"
    }

    /// The terminals the side menu lists in `zone` (nil: no zone): each
    /// card's own panes, without the helpers stacked on it.
    static func terminals(in zone: UUID?, of canvas: CanvasController) -> Int {
        canvas.cards.reduce(0) { count, card in
            guard let frame = canvas.model.card(card.id)?.frame, canvas.model.zone(for: frame) == zone else { return count }
            return count + WexSnapshot.mainPanes(of: card).count
        }
    }

    static func set(_ name: String, for pane: UUID) {
        byPane[pane] = name
    }

    /// Pane `pane`'s new-agent name while its agent hasn't named itself:
    /// no claim or recap yet, and its title isn't Claude's own (✳ or a
    /// spinner) with a topic other than Claude Code's default.
    static func shown(pane: UUID, title: String, claim: String?, recap: String?) -> String? {
        guard let name = byPane[pane], claim == nil, recap == nil else { return nil }
        guard CardController.titleIsClaude(title) else { return name }
        let topic = CardController.bareTopic(title: title, claim: nil)
        return topic.isEmpty || topic == "Claude Code" ? name : nil
    }
}
#endif
