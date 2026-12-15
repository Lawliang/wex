#if os(macOS)
import Foundation
import LosttyRemote
import Testing
@testable import Lostty

@MainActor
struct PaneQueueTests {
    private let card = """
    ● Queue

      TASK                  FROM              STATE
      Queue button          you               ▸ now
      1 Newest page first   you, via artifact  ◦ next
      Now row redesign      you               ! pick A, B or C?
      Sleeping cover        you               ✓ installed

      Next: the button, then newest page first.
    """

    @Test func theButtonAsksEachAgentInItsOwnWay() {
        #expect(PaneQueue.prompt(for: .claude) == "/wex-queue panel")
        #expect(PaneQueue.prompt(for: .codex) == "Use the wex-queue skill, for the Queue panel.")
    }

    @Test func aCardsRowsSplitAsTheTurnViewSplitsThem() {
        let rows = PaneQueue.rows(card)
        #expect(rows.map(\.first) == ["Queue button", "1 Newest page first", "Now row redesign", "Sleeping cover"])
        #expect(rows.map(\.mark) == ["▸", "◦", "!", "✓"])
        #expect(rows[2].note == " pick A, B or C?")
    }

    @Test func theCardThatComesBackIsKeptAndTheAskingEnds() {
        let queue = PaneQueue()
        let pane = UUID()
        queue.received(card, from: pane, at: Date(timeIntervalSince1970: 100))
        #expect(queue.cards[pane]?.text == card)
        #expect(!queue.asking.contains(pane))
        #expect(queue.needsYou(pane))
        queue.received("● Queue\n\n  TASK  FROM  STATE\n  A  you  ▸ now", from: pane)
        #expect(!queue.needsYou(pane))
    }

    @Test func theAgeReadsInMinutesThenHours() {
        let at = Date(timeIntervalSince1970: 0)
        #expect(PaneQueue.age(at, now: at.addingTimeInterval(20)) == "just now")
        #expect(PaneQueue.age(at, now: at.addingTimeInterval(12 * 60)) == "12m ago")
        #expect(PaneQueue.age(at, now: at.addingTimeInterval(130 * 60)) == "2h ago")
    }

    @Test func theColoredCardKeepsEveryCharacter() {
        #expect(String(QueueCardText.colored(card).characters) == card)
    }
}
#endif
