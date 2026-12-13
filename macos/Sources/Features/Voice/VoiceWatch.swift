#if os(macOS)
import Foundation

/// What a dictation has so far: the words heard, and the sound level
/// (1, quiet, to 8, loud).
struct VoiceFrame: Equatable {
    var words: String
    var level: Int?

    static let bars: [Character] = ["▁", "▂", "▃", "▄", "▅", "▆", "▇", "█"]
}

/// When a dictation sends itself: once words have come in and none has for
/// `quiet` seconds, an unseen `countdown` starts, and when it runs out the
/// message goes. New words call it off. A sound level `maybeSpeech` over
/// the quietest so far (the room's) is you talking again before the
/// words land: it empties the send bar and starts the pause over.
struct VoiceWatch: Equatable {
    /// The pause after your last word before the countdown starts.
    static let quiet: TimeInterval = 1
    static let countdown: TimeInterval = 3
    /// How far over the room's level counts as maybe speech.
    static let maybeSpeech = 2

    enum Step: Equatable { case wait, send }

    var words = ""
    var heard: Date?
    var sendsAt: Date?
    /// When the countdown started.
    var countdownFrom: Date?
    /// The quietest level so far: the room.
    var room: Int?

    /// Typing in the pane: the send waits for you.
    mutating func typed(now: Date) {
        heard = now
        sendsAt = nil
        countdownFrom = nil
    }

    /// How far the countdown to the send has gone, 0 to 1: the send bar.
    func progress(now: Date) -> Double {
        guard let sendsAt, let countdownFrom, sendsAt > countdownFrom else { return 0 }
        return min(1, max(0, now.timeIntervalSince(countdownFrom) / sendsAt.timeIntervalSince(countdownFrom)))
    }

    mutating func update(_ frame: VoiceFrame, now: Date) -> Step {
        var loud = false
        if let level = frame.level {
            let room = min(self.room ?? level, level)
            self.room = room
            loud = level >= room + Self.maybeSpeech
        }
        if frame.words != words {
            words = frame.words
            typed(now: now)
            return .wait
        }
        // Your voice holds the send as soon as it's heard, before its words land.
        if loud, !words.isEmpty {
            typed(now: now)
            return .wait
        }
        if let sendsAt {
            return now >= sendsAt ? .send : .wait
        }
        if let heard, now.timeIntervalSince(heard) >= Self.quiet {
            sendsAt = now.addingTimeInterval(Self.countdown)
            countdownFrom = now
        }
        return .wait
    }
}

/// The words as the captions show them. Each pass hears the whole
/// recording again, and its ending is often a guess at half a word that the
/// next pass takes back. So a word is set, changes or goes only once two
/// passes in a row agree on it, and until then it's a guess, shown faint
/// after the words that are set. Words come in one by one, `pace` apart.
struct VoiceWords: Equatable {
    struct Word: Equatable, Identifiable {
        let id: Int
        var text: String
        /// When it's set.
        var shows: Date
        /// When it last became another word, after it showed.
        var fixed: Date?
    }

    /// A word only the last pass heard.
    struct Guess: Equatable {
        var text: String
        /// When it comes in.
        var shows: Date
    }

    static let pace: TimeInterval = 0.07
    private(set) var words: [Word] = []
    private(set) var guesses: [Guess] = []
    private var made = 0
    /// What the last pass heard.
    private var last: [String] = []

    /// The words that are set.
    var text: String { words.map(\.text).joined(separator: " ") }

    /// A pass heard `text`. The `final` one needs no second pass to agree.
    mutating func heard(_ text: String, now: Date, final: Bool = false) {
        let heard = text.split(whereSeparator: \.isWhitespace).map(String.init)
        // Where the last pass had each word, and where it ended.
        var before = [Int?](repeating: nil, count: heard.count)
        for (old, new) in Self.matches(last, heard) { before[new] = old }
        if final { before = heard.indices.map { $0 } }
        let ended = final ? heard.count : last.count
        let previous = final ? heard : last
        last = heard

        var result: [Word] = []
        var shown = 0, next = 0
        for (old, new) in Self.matches(words.map(\.text), heard) + [(words.count, heard.count)] {
            let from = next == 0 ? -1 : before[next - 1]
            result += settle(
                Array(words[shown..<old]), heard: Array(heard[next..<new]), before: Array(before[next..<new]),
                between: (from, new == heard.count ? ended : before[new]), isEnd: old == words.count, now: now)
            if old < words.count {
                var word = words[old]
                // Its commas and capitals change without a fade, once agreed on too.
                if let at = before[new], previous[at] == heard[new] { word.text = heard[new] }
                result.append(word)
            }
            (shown, next) = (old + 1, new + 1)
        }
        let earlier = words.map(\.shows) + guesses.map(\.shows)
        words = result
        space(now: now)
        guess(from: heard, earlier: earlier, now: now)
    }

    /// What `heard` has past the words that are set. A guess in a place that
    /// already had a word (`earlier`) swaps in without coming in again.
    private mutating func guess(from heard: [String], earlier: [Date], now: Date) {
        let end = Self.matches(words.map(\.text), heard).last ?? (-1, -1)
        var at = now
        guesses = heard.dropFirst(end.1 + words.count - end.0).enumerated().map { index, text in
            let place = words.count + index
            if earlier.indices.contains(place) { return Guess(text: text, shows: earlier[place]) }
            defer { at += Self.pace }
            return Guess(text: text, shows: at)
        }
    }

    /// The words for a stretch where what's shown and what's heard differ:
    /// what's heard if the last pass had it too, in the same place `between`
    /// the words around it, else what's shown. At the end of the
    /// recording, as much of it as the last pass had.
    private mutating func settle(
        _ shown: [Word], heard: [String], before: [Int?], between: (after: Int?, until: Int?), isEnd: Bool, now: Date
    ) -> [Word] {
        guard let after = between.after else { return shown }
        var agreed = 0
        while agreed < heard.count, before[agreed] == after + 1 + agreed { agreed += 1 }
        let isWhole = agreed == heard.count && between.until == after + 1 + agreed
        guard isWhole || (isEnd && agreed > 0 && agreed >= shown.count) else { return shown }
        return heard.prefix(agreed).enumerated().map { index, text in
            guard index < shown.count else {
                made += 1
                return Word(id: made - 1, text: text, shows: now)
            }
            var word = shown[index]
            word.text = text
            if word.shows <= now { word.fixed = now }
            return word
        }
    }

    /// Words that came in together show one after another.
    private mutating func space(now: Date) {
        var at = now
        for index in words.indices where words[index].shows >= now {
            words[index].shows = max(at, index > 0 ? words[index - 1].shows + Self.pace : at)
            at = words[index].shows
        }
    }

    /// The words `old` and `new` share, in order, by their places in each.
    /// Capitals and punctuation don't make another word.
    private static func matches(_ old: [String], _ new: [String]) -> [(Int, Int)] {
        let old = old.map(bare), new = new.map(bare)
        var removed = Set<Int>(), inserted = Set<Int>()
        for change in new.difference(from: old) {
            switch change {
            case .remove(let offset, _, _): removed.insert(offset)
            case .insert(let offset, _, _): inserted.insert(offset)
            }
        }
        return Array(zip(old.indices.filter { !removed.contains($0) }, new.indices.filter { !inserted.contains($0) }))
    }

    private static func bare(_ word: String) -> String {
        let bare = word.lowercased().filter { $0.isLetter || $0.isNumber }
        return bare.isEmpty ? word : bare
    }
}

/// The mic's loudness (RMS of 16 kHz samples) as a level from 1 to 8:
/// -60 dB and under is 1, -15 dB and over is 8.
enum VoiceLevel {
    static func of(_ rms: Float) -> Int {
        let db = 20 * log10(max(rms, 1e-6))
        let step = (db + 60) / 45 * 7
        return min(8, max(1, Int(step.rounded()) + 1))
    }
}
#endif
