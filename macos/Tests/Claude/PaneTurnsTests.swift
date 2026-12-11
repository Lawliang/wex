#if os(macOS)
import AppKit
import Testing
@testable import Lostty

struct TurnRuleTests {
    private let offer = "The build works.\n\nInstall it now?"

    @Test func aRealAskTakesThePinAndAYesDoesNot() {
        let reads = { TurnRule.reads($0, after: self.offer, isUnfinished: false) }
        #expect(reads("the + button on the bottom bar misses clicks, fix it") == .ask)
        #expect(reads("can you make the card taller when it has tasks") == .ask)
        #expect(reads("yes") == .goAhead)
        #expect(reads("ok go ahead") == .goAhead)
        #expect(reads("install it") == .goAhead)
        #expect(reads("B") == .news)
        #expect(reads("the second one") == .news)
        #expect(reads("my phone is connected") == .news)
        #expect(reads("why did the build fail?") == .question)
        #expect(reads("yes, and also make it work when the card is small") == .more)
        #expect(reads("/compact") == .news)
        #expect(reads("<command-message>ship</command-message><command-name>/ship</command-name><command-args>fix the bottom bar first</command-args>") == .ask)
    }

    @Test func wordsSentWhileItWorksStackUnderTheAsk() {
        #expect(TurnRule.reads("make it blue instead of red", after: "", isUnfinished: true) == .more)
        #expect(TurnRule.reads("make it blue instead of red", after: "", isUnfinished: false) == .ask)
    }

    @Test func findsTheQuestionAReplyEndsOn() {
        #expect(TurnRule.question(endingIn: offer) == "Install it now?")
        #expect(TurnRule.question(endingIn: "It works. - **Keep both?**") == "Keep both?")
        #expect(TurnRule.question(endingIn: "```\nwhat?\n```\nDone.") == nil)
        // One long line with no question: it once took seconds.
        #expect(TurnRule.question(endingIn: String(repeating: "word ", count: 4000)) == nil)
    }

    @Test func anEditedMessageSentAgainIsTheSameAsk() {
        #expect(TurnRule.isSameAsk("fix the bottom bar on the", "fix the bottom bar on the canvas cards", seconds: 20))
        #expect(!TurnRule.isSameAsk("fix the bottom bar on the", "fix the bottom bar on the canvas cards", seconds: 900))
        #expect(!TurnRule.isSameAsk("fix the bottom bar please", "draw the new logo for the phone", seconds: 20))
    }

    @Test func aLongAskSaysWhatItWants() {
        let long = "I was looking at the canvas this morning. The cards felt cramped. Can you give each one more room? Thanks."
        #expect(TurnRule.request(in: long) == "Can you give each one more room? Thanks.")
        #expect(TurnRule.request(in: "Fix the bar. It misses clicks.") == nil)
    }

    @Test func pastesAndCommandsReadAsYouTypedThem() {
        #expect(TurnRule.shown("look at [Image #1]\nand   this <pasted_content id=\"a\">x\ny</pasted_content id=\"a\">") == "look at [picture] and this [pasted text]")
        #expect(TurnRule.shown("<command-message>ship</command-message><command-name>/ship</command-name><command-args>now</command-args>") == "/ship now")
        #expect(TurnRule.opening(of: "\n**It's fixed.** The bar takes clicks.") == "It's fixed.")
    }
}

struct TurnMaskTests {
    // Put together here, so no file holds anything shaped like a key.
    private let key = "sk-" + "ant-" + String(repeating: "aB3", count: 10)

    @Test func hidesKeysOnceAndOnlyThem() {
        #expect(TurnMask.masked("use \(key) for it") == "use •••• for it")
        #expect(TurnMask.masked("the password is hunter2-9x, then go") == "the password is ••••, then go")
        #expect(TurnMask.masked("postgres://me:s3cretpw@host/db") == "postgres://me:••••@host/db")
        #expect(TurnMask.masked("token=\(key)") == "token=••••")
        for plain in ["the token is missing", "commit 3c5c2095c1b2a3948576a1b2c3d4e5f60718293a", "macos/Sources/Features/Claude/PaneTurns.swift"] {
            #expect(TurnMask.masked(plain) == plain)
        }
    }
}

struct TurnAskTests {
    private func turn(_ said: (TurnLine.By, String)...) -> TurnAsk? {
        TurnAsk.replay(said.enumerated().map { TurnLine(at: Double($0) * 400_000, by: $1.0, session: "s", text: $1.1) })
    }

    @Test func aYesKeepsTheAskAndSaysWhatItWasTo() {
        let turn = turn((.you, "the + button misses clicks, fix it"), (.agent, "Fixed.\n\nInstall it now?"), (.you, "yes"))
        #expect(turn?.ask.text == "the + button misses clicks, fix it")
        #expect(turn?.note == "you said “yes” to: Install it now?")
        #expect(turn?.reply == nil)
    }

    @Test func aNewAskTakesThePinAndKeepsTheOldOneAtHand() {
        let turn = turn((.you, "the + button misses clicks, fix it"), (.agent, "Fixed."), (.you, "now make the cards wider please"), (.agent, "Done."))
        #expect(turn?.ask.text == "now make the cards wider please")
        #expect(turn?.before?.text == "the + button misses clicks, fix it")
        #expect(turn?.note == nil && turn?.reply?.text == "Done.")
    }

    @Test func newerWordsAreAlwaysTheNote() {
        let turn = turn((.you, "fix the + button on the bar"), (.you, "also make it work on small cards"), (.agent, "Ok."), (.you, "why was it broken?"))
        #expect(turn?.since.count == 2)
        #expect(turn?.note == "then: why was it broken?")
    }

    @Test func onlyTheNewestConversationCounts() {
        let lines = [TurnLine(at: 1, by: .you, session: "old", text: "fix the old thing now"), TurnLine(at: 2, by: .you, session: "new", text: "yes")]
        #expect(TurnAsk.replay(lines)?.ask.text == "yes")
        #expect(TurnAsk.replay([]) == nil)
    }

    @Test func readsTheLinesTheHookWrites() {
        // Exact JSON asks.zig encodes.
        let data = Data("{\"at\":1700,\"by\":\"you\",\"session\":\"s1\",\"text\":\"line one\\nline \\\"two\\\"\"}\nhalf a li".utf8)
        #expect(PaneTurns.lines(data) == [TurnLine(at: 1700, by: .you, session: "s1", text: "line one\nline \"two\"")])
    }
}

struct TurnNowTests {
    private let start = Date(timeIntervalSince1970: 1000)

    private func now(
        _ phase: TracePhase, step: String? = nil, wait: PaneWait? = nil, asking: String? = nil, reply: String? = nil, running: [String] = []
    ) -> TurnNow {
        TurnNow.of(
            phase: phase, step: PaneStep(words: step, since: start), wait: wait, asking: asking,
            reply: reply.map { .init(text: $0, date: start) }, running: running)
    }

    @Test func saysTheStepThenThatItThinks() {
        #expect(now(.racing(since: start), step: "Build the app").text == "Build the app")
        #expect(now(.racing(since: start)).text == "Thinking")
        #expect(now(.racing(since: start, subagents: true), running: ["Explore"]).text == "Waiting for Explore")
    }

    @Test func saysHowTheTurnEnded() {
        #expect(now(.off, wait: .finished, reply: "It's fixed. The bar takes clicks.") == TurnNow(mood: .done, text: "Replied: It's fixed.", since: start))
        #expect(now(.off, wait: .finished, reply: "Built. Install it now?").text == "Asks you: Install it now?")
        #expect(now(.off, wait: .finished, reply: "Started it.", running: ["iPhone build"]).text == "Replied. Still running: iPhone build")
        #expect(now(.off, wait: .finished).text == "Turn ended")
        #expect(now(.off, wait: .failed) == TurnNow(mood: .failed, text: "Stopped by an error", since: start))
        #expect(now(.off, wait: .permission, asking: "Remove the folder").text == "Needs your OK: Remove the folder")
        #expect(now(.off, wait: .question, asking: "Asking: Red or blue?").text == "Asks you: Red or blue?")
    }

    @Test func countsSecondsOnlyWhileItWorks() {
        let working = now(.racing(since: start), step: "Build"), ended = now(.off, wait: .finished, reply: "Done.")
        #expect(working.time(now: start + 31) == "31s" && working.time(now: start + 245) == "4m 05s")
        #expect(ended.time(now: start + 31) == "just now" && ended.time(now: start + 400) == "6m ago")
        #expect(!working.isLong(now: start + 200) && working.isLong(now: start + 301))
    }
}

@MainActor
struct PaneTurnsTests {
    private let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)

    @Test func theSwitchIsTheFileTheModLooksFor() {
        let turns = PaneTurns(folder: folder), off = folder.appendingPathComponent("off").path
        #expect(!turns.showsEveryCommand)
        turns.setShowsEveryCommand(true)
        #expect(FileManager.default.fileExists(atPath: off) && PaneTurns(folder: folder).showsEveryCommand)
        turns.setShowsEveryCommand(false)
        #expect(!FileManager.default.fileExists(atPath: off) && !turns.showsEveryCommand)
    }

    @Test func wordsWaitWhenTheAgentLeavesAndGoWithThePane() throws {
        let turns = PaneTurns(folder: folder), pane = UUID()
        let file = folder.appendingPathComponent("asks/\(pane.uuidString).jsonl")
        try FileManager.default.createDirectory(at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
        try Data().write(to: file)
        turns.show(TurnAsk(ask: .init(text: "fix it", date: Date())), on: pane)
        turns.agentGone(pane)
        #expect(turns.turns[pane] == nil && FileManager.default.fileExists(atPath: file.path + ".gone"))
        turns.closed(pane)
        #expect(!FileManager.default.fileExists(atPath: file.path + ".gone"))
    }

    @Test func yourNewestWordsAlwaysGetTheSecondRow() {
        let short = "fix the bar"
        #expect(TurnPinRows.rows(ask: short, note: nil, width: 600) == .whole(short))
        #expect(TurnPinRows.rows(ask: short, note: "+ and the rows", width: 600) == .two(short, "+ and the rows", isNote: true))
        let long = String(repeating: "I was looking at the canvas and the cards felt cramped to me. ", count: 4) + "Can you give each one more room?"
        #expect(TurnPinRows.rows(ask: long, note: nil, width: 400) == .two(long, "… Can you give each one more room?", isNote: false))
        #expect(TurnPinRows.rows(ask: long, note: "then: yes", width: 400) == .two("Can you give each one more room?", "then: yes", isNote: true))
    }
}
#endif
