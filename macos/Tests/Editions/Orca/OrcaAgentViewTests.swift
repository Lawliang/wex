#if os(macOS)
import Foundation
import Testing
@testable import Lostty

struct OrcaAgentViewTests {
    private func line(_ object: [String: Any]) -> String {
        ((try? JSONSerialization.data(withJSONObject: object)).flatMap { String(bytes: $0, encoding: .utf8) } ?? "") + "\n"
    }

    private func you(_ text: Any, meta: Bool = false) -> String {
        line(["type": "user", "isMeta": meta, "message": ["role": "user", "content": text]])
    }

    private func claude(_ content: [[String: Any]], sidechain: Bool = false) -> String {
        line(["type": "assistant", "isSidechain": sidechain, "message": ["role": "assistant", "content": content]])
    }

    @Test func aConversationReadsAsPromptsRepliesAndSteps() {
        let text = you("Fix the bar<system-reminder>notes</system-reminder>")
            + claude([["type": "thinking", "thinking": "hmm"], ["type": "text", "text": "Looking."]])
            + claude([["type": "tool_use", "name": "Edit", "input": ["file_path": "/a/Bar.swift"]]])
            + you([["type": "tool_result", "content": "ok"]])
            + claude([["type": "tool_use", "name": "Bash", "input": ["command": "swift test\nmore", "description": "Run the tests"]]])
            + claude([["type": "text", "text": "Done."]], sidechain: true)
            + claude([["type": "text", "text": "Done."]])
            + claude([["type": "text", "text": "It's fixed."]])
            + you("<command-name>/clear</command-name>") + you("hidden", meta: true)
            + "{\"type\":\"user\",\"message\":{\"content\":\"half wri"
        let parsed = OrcaAgentTranscript.parse(Data(text.utf8))
        #expect(parsed.items.map(\.kind) == [
            .you("Fix the bar"), .reply("Looking."), .step("Edit Bar.swift"), .step("Run the tests"), .reply("Done.\n\nIt's fixed."),
        ])
        #expect(parsed.items.map(\.id) == [0, 1, 2, 3, 4])
        #expect(parsed.consumed == text.utf8.count - "{\"type\":\"user\",\"message\":{\"content\":\"half wri".utf8.count)
    }

    @Test func aStepIsAFewPlainWords() {
        #expect(OrcaAgentTranscript.step("Bash", ["command": "git status\n--short"]) == "Run git status")
        #expect(OrcaAgentTranscript.step("Read", ["file_path": "/x/y/README.md"]) == "Read README.md")
        #expect(OrcaAgentTranscript.step("Grep", ["pattern": "TODO"]) == "Search for TODO")
        #expect(OrcaAgentTranscript.step("WebFetch", ["url": "https://example.com/a"]) == "Read example.com")
        #expect(OrcaAgentTranscript.step("mcp__easel__chart", [:]) == "chart")
        #expect(OrcaAgentTranscript.step("Unknown", [:]) == "Unknown")
    }

    @Test func aLongFileIsReadFromNearItsEndAtAWholeLine() throws {
        let path = FileManager.default.temporaryDirectory.appendingPathComponent("agent-\(UUID().uuidString).jsonl").path
        var text = ""
        while text.utf8.count < Int(OrcaAgentFeed.firstRead) + 50_000 { text += you("filler " + String(repeating: "x", count: 500)) }
        text += you("the last prompt")
        try text.write(toFile: path, atomically: true, encoding: .utf8)
        let read = try #require(OrcaAgentFeed.read(path, from: 0, first: 0))
        #expect(read.items.last?.kind == .you("the last prompt"))
        #expect(read.offset == UInt64(text.utf8.count))
        #expect(read.items.count < 4_300)
        let again = try #require(OrcaAgentFeed.read(path, from: read.offset, first: 0))
        #expect(again.items.isEmpty)
        let restarted = try #require(OrcaAgentFeed.read(path, from: read.offset + 10, first: 0))
        #expect(restarted.restarted)
        try FileManager.default.removeItem(atPath: path)
    }

    @Test @MainActor func aSwitchIsKeptForEachCard() {
        let views = OrcaAgentViews()
        let card = UUID()
        let before = UserDefaults.standard.stringArray(forKey: OrcaAgentViews.key)
        defer { UserDefaults.standard.set(before, forKey: OrcaAgentViews.key) }
        views.toggle(card)
        #expect(views.shows(card))
        views.showTerminal(card, true)
        #expect(!views.shows(card))
        #expect(OrcaAgentViews().on.contains(card))
        views.toggle(card)
        #expect(!views.on.contains(card) && !views.terminal.contains(card))
    }
}
#endif
