#if os(macOS)
import Foundation
import Testing
@testable import Lostty

struct VoiceWatchTests {
    @Test func noNewWordsCountsDownThenSends() {
        let start = Date()
        var watch = VoiceWatch()
        #expect(watch.update(VoiceFrame(words: ""), now: start) == .wait)
        #expect(watch.update(VoiceFrame(words: "Just"), now: start + 1) == .wait)
        #expect(watch.update(VoiceFrame(words: "Just testing"), now: start + 1.5) == .wait)
        #expect(watch.update(VoiceFrame(words: "Just testing"), now: start + 2) == .wait)
        #expect(watch.sendsAt == nil)
        #expect(watch.update(VoiceFrame(words: "Just testing"), now: start + 2.5) == .wait)
        #expect(watch.sendsAt == start + 5.5)
        #expect(watch.update(VoiceFrame(words: "Just testing"), now: start + 4) == .wait)
        #expect(watch.update(VoiceFrame(words: "Just testing"), now: start + 5) == .wait)
        #expect(watch.update(VoiceFrame(words: "Just testing"), now: start + 5.5) == .send)
    }

    @Test func newWordsCallTheCountdownOff() {
        let start = Date()
        var watch = VoiceWatch()
        _ = watch.update(VoiceFrame(words: "fix it"), now: start)
        _ = watch.update(VoiceFrame(words: "fix it"), now: start + 1)
        #expect(watch.sendsAt != nil)
        _ = watch.update(VoiceFrame(words: "fix it and also"), now: start + 2)
        #expect(watch.sendsAt == nil)
    }

    @Test func maybeSpeechNearTheEndPutsTheSendOff() {
        let start = Date()
        var watch = VoiceWatch()
        _ = watch.update(VoiceFrame(words: "fix it", level: 2), now: start)
        _ = watch.update(VoiceFrame(words: "fix it", level: 2), now: start + 1)
        #expect(watch.sendsAt == start + 4)
        // You start again just before it sends: the bar empties before any word lands.
        #expect(watch.update(VoiceFrame(words: "fix it", level: 5), now: start + 3.9) == .wait)
        #expect(watch.sendsAt == nil)
        #expect(watch.progress(now: start + 3.9) == 0)
        #expect(watch.update(VoiceFrame(words: "fix it", level: 2), now: start + 4.5) == .wait)
        // Its words arrive in time, and nothing sends.
        _ = watch.update(VoiceFrame(words: "fix it and also", level: 3), now: start + 5)
        #expect(watch.sendsAt == nil)
    }

    @Test func roomNoiseDoesntPutTheSendOff() {
        let start = Date()
        var watch = VoiceWatch()
        _ = watch.update(VoiceFrame(words: "fix it", level: 3), now: start)
        _ = watch.update(VoiceFrame(words: "fix it", level: 2), now: start + 1)
        #expect(watch.update(VoiceFrame(words: "fix it", level: 3), now: start + 3) == .wait)
        #expect(watch.update(VoiceFrame(words: "fix it", level: 2), now: start + 4) == .send)
    }

    @Test func aNoiseWithNoWordsStillSendsAfterListening() {
        let start = Date()
        var watch = VoiceWatch()
        _ = watch.update(VoiceFrame(words: "fix it", level: 1), now: start)
        _ = watch.update(VoiceFrame(words: "fix it", level: 1), now: start + 1)
        _ = watch.update(VoiceFrame(words: "fix it", level: 6), now: start + 3.5)
        // The pause starts over: a second of quiet, then the countdown.
        #expect(watch.update(VoiceFrame(words: "fix it", level: 1), now: start + 4.5) == .wait)
        #expect(watch.sendsAt == start + 7.5)
        #expect(watch.update(VoiceFrame(words: "fix it", level: 1), now: start + 7) == .wait)
        #expect(watch.update(VoiceFrame(words: "fix it", level: 1), now: start + 7.5) == .send)
    }

    @Test func silenceFromTheStartNeverSends() {
        let start = Date()
        var watch = VoiceWatch()
        for second in 0..<20 {
            #expect(watch.update(VoiceFrame(words: ""), now: start + Double(second)) == .wait)
        }
        #expect(watch.sendsAt == nil)
    }

    @Test func typingHoldsTheSend() {
        let start = Date()
        var watch = VoiceWatch()
        _ = watch.update(VoiceFrame(words: "fix it"), now: start)
        _ = watch.update(VoiceFrame(words: "fix it"), now: start + 1)
        #expect(watch.sendsAt != nil)
        watch.typed(now: start + 2)
        #expect(watch.sendsAt == nil)
        #expect(watch.update(VoiceFrame(words: "fix it"), now: start + 2.5) == .wait)
    }

    /// `passes` heard one after another, half a second apart.
    private func words(after passes: [String], from start: Date = Date()) -> VoiceWords {
        var words = VoiceWords()
        for (index, pass) in passes.enumerated() { words.heard(pass, now: start + Double(index) * 0.5) }
        return words
    }

    @Test func wordsShowOneByOneOnceTwoPassesAgree() {
        let start = Date()
        #expect(words(after: ["fix the header"]).text == "")
        let shown = words(after: ["fix the header", "fix the header so"], from: start)
        #expect(shown.text == "fix the header")
        let gaps = shown.words.map { $0.shows.timeIntervalSince(start) }
        #expect(zip(gaps, [0.5, 0.57, 0.64]).allSatisfy { abs($0 - $1) < 0.001 })
    }

    @Test func aGuessTheNextPassTakesBackNeverShows() {
        #expect(words(after: ["open the", "open the canvas is", "open the can"]).text == "open the")
        #expect(words(after: ["open the", "open the canvas is", "open the can", "open the can please"]).text == "open the can")
    }

    @Test func whatOnePassHeardIsAGuessUntilTheNextAgrees() {
        let start = Date()
        func guesses(_ passes: [String]) -> [String] { words(after: passes, from: start).guesses.map(\.text) }
        #expect(guesses(["open the can"]) == ["open", "the", "can"])
        #expect(guesses(["open the can", "open the canvas is"]) == ["canvas", "is"])
        #expect(guesses(["open the can", "open the canvas is", "open the canvas is"]).isEmpty)
        // A word that's set and one pass hears otherwise stays, and isn't guessed beside itself.
        #expect(guesses(["run swift test", "run swift test", "run swift tests now"]) == ["now"])
    }

    @Test func aGuessThatChangesSwapsInPlace() {
        let start = Date()
        let shown = words(after: ["open the can", "open the canvas is"], from: start)
        #expect(abs(shown.guesses[0].shows.timeIntervalSince(start) - 0.14) < 0.001)
        #expect(shown.guesses[1].shows == start + 0.5)
    }

    @Test func theFinalPassLeavesNoGuesses() {
        var shown = words(after: ["fix the header"])
        shown.heard("Fix the header, please.", now: Date() + 1, final: true)
        #expect(shown.guesses.isEmpty)
    }

    @Test func aWordThatFlipsForOnePassStaysPut() {
        let shown = words(after: ["run swift test now", "run swift test now", "run swiftly test now", "run swift test now"])
        #expect(shown.text == "run swift test now")
        #expect(shown.words.allSatisfy { $0.fixed == nil })
    }

    @Test func aWordPutInDoesntTouchTheOnesAfterIt() {
        let shown = words(after: ["run test now", "run test now", "run the test now", "run the test now"])
        #expect(shown.text == "run the test now")
        #expect(shown.words.allSatisfy { $0.fixed == nil })
    }

    @Test func aWordTwoPassesChangeIsFixedInPlace() {
        let start = Date()
        let shown = words(after: ["tell codec to go", "tell codec to go", "tell codex to go", "tell codex to go"], from: start)
        #expect(shown.text == "tell codex to go")
        #expect(shown.words.map(\.id) == [0, 1, 2, 3])
        #expect(shown.words.map(\.fixed) == [nil, start + 1.5, nil, nil])
    }

    @Test func capitalsAndCommasChangeWithoutAFade() {
        let shown = words(after: ["okay so", "okay so", "Okay, so", "Okay, so"])
        #expect(shown.text == "Okay, so")
        #expect(shown.words.allSatisfy { $0.fixed == nil })
    }

    @Test func wordsTwoPassesDropGo() {
        #expect(words(after: ["fix it and uh", "fix it and uh", "fix it", "fix it"]).text == "fix it")
        #expect(words(after: ["fix it and uh", "fix it and uh", "fix it"]).text == "fix it and uh")
    }

    @Test func theFinalPassIsTakenAtItsWord() {
        var shown = words(after: ["fix the", "fix the"])
        shown.heard("Fix the header, please.", now: Date() + 2, final: true)
        #expect(shown.text == "Fix the header, please.")
    }

    @Test func theSendBarFillsOverTheCountdownAndEmptiesOnWords() {
        let start = Date()
        var watch = VoiceWatch()
        _ = watch.update(VoiceFrame(words: "fix it"), now: start)
        #expect(watch.progress(now: start + 0.5) == 0)
        _ = watch.update(VoiceFrame(words: "fix it"), now: start + 1)
        #expect(watch.progress(now: start + 2.5) == 0.5)
        #expect(watch.progress(now: start + 9) == 1)
        _ = watch.update(VoiceFrame(words: "fix it now"), now: start + 2.6)
        #expect(watch.progress(now: start + 2.7) == 0)
    }

    @Test func levelsRunFromQuietToLoud() {
        #expect(VoiceLevel.of(0) == 1)
        #expect(VoiceLevel.of(0.001) == 1)
        #expect(VoiceLevel.of(0.5) == 8)
        #expect((2...7).contains(VoiceLevel.of(0.02)))
    }
}
#endif
