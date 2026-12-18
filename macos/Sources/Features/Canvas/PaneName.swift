#if os(macOS)
import Foundation
import LosttyRemote

/// The one name a terminal shows: in its card's header, the side menu,
/// Rename and the arrows at the canvas's edge. It holds still: your rename
/// (or the title you set on the terminal itself),
/// else the title its opener gave it, else the first topic it named (what
/// its agent said it works on, its recap, or Claude's own title), kept from
/// then on. Until it has one: its agent's name, or its folder's.
@MainActor
enum PaneName {
    /// Claude's own topic when each pane's conversation ended: until Claude
    /// titles the new one, its title still says the old work.
    private static var endedTopics: [UUID: String] = [:]

    static func conversationEnded(_ pane: UUID, title: String) {
        endedTopics[pane] = firstTopic(title: title, claim: nil, recap: nil)
        OrcaRowTitles.shared.conversationEnded(pane)
    }

    static func of(_ pane: Ghostty.SurfaceView, canvas: CanvasController?,
                   rows: [String: OrcaRowTitles.Row]? = nil) -> String {
        if let label = SessionSync.shared.labels[pane.id], !label.isEmpty { return label }
        if pane.hasUserSetTitle, !pane.title.isEmpty { return pane.title }
        if let title = (rows ?? OrcaRowTitles.shared.rows)[pane.id.uuidString]?.title, !title.isEmpty { return title }
        let title = canvas?.title(of: pane) ?? pane.title
        if let topic = firstTopic(title: title, claim: canvas?.featureClaims[pane.id]?.first,
                                  recap: RecapTitles.shared.titles[pane.id], ended: endedTopics[pane.id]) {
            let id = pane.id
            // Not while a view is drawing: the rows publish.
            DispatchQueue.main.async { OrcaRowTitles.shared.settle(topic, for: id) }
            return topic
        }
        if let name = WexNewAgentName.byPane[pane.id] { return name }
        if let agent = OrcaStack.agent(in: pane) { return agent.name }
        return pane.pwd.map { URL(fileURLWithPath: $0).lastPathComponent }.flatMap { $0.isEmpty || $0 == "/" ? nil : $0 } ?? "zsh"
    }

    /// A topic worth keeping as the name: what the agent said it works on,
    /// its recap's, or Claude's own title once it says more than Claude
    /// Code's default. A shell's title, a command line, is none.
    static func firstTopic(title: String, claim: String?, recap: String?, ended: String? = nil) -> String? {
        for topic in [claim, recap] {
            if let topic = topic?.trimmingCharacters(in: .whitespacesAndNewlines), !topic.isEmpty { return topic }
        }
        guard CardController.titleIsClaude(title) else { return nil }
        let topic = CardController.bareTopic(title: title, claim: nil).trimmingCharacters(in: .whitespacesAndNewlines)
        return topic.isEmpty || topic == "Claude Code" || topic == ended ? nil : topic
    }
}
#endif
