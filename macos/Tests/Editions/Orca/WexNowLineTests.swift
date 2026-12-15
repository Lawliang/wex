#if os(macOS)
import Testing
@testable import Lostty

struct WexNowLineTests {
    private func parts(_ mood: TurnNow.Mood, _ text: String) -> [String] {
        let (tag, rest) = WexNowLine.parts(TurnNow(mood: mood, text: text, since: nil))
        return [tag, rest]
    }

    @Test func theTagSaysTheStateAndTheWordsAfterItSayTheRest() {
        #expect(parts(.working, "Edit index.html") == ["Working", "Edit index.html"])
        #expect(parts(.waiting, "Asks you: Merge it?") == ["Asks", "Merge it?"])
        #expect(parts(.waiting, "Needs your OK: Run rm") == ["Needs OK", "Run rm"])
        #expect(parts(.waiting, "Needs your OK") == ["Needs OK", "Needs your OK"])
        #expect(parts(.done, "Replied: The minimap redraws") == ["Done", "The minimap redraws"])
        #expect(parts(.done, "Replied. Still running: tests") == ["Done", "Still running: tests"])
        #expect(parts(.done, "Turn ended") == ["Done", "Turn ended"])
        #expect(parts(.failed, "Stopped by an error") == ["Error", "Stopped by an error"])
    }
}
#endif
