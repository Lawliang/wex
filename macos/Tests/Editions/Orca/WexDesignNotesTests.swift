#if os(macOS)
import Foundation
import Testing
import WebKit
@testable import Lostty

struct WexDesignNotesTests {
    private let folder = FileManager.default.temporaryDirectory.appendingPathComponent("orca-visual-\(UUID().uuidString)")

    private func page(_ name: String, bytes: Int = 20) throws -> URL {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent(name)
        try Data(repeating: 0x20, count: bytes).write(to: url)
        return url
    }

    @MainActor private func readTrace(_ page: URL) throws -> [[String: Any]] {
        let data = try #require(BoundedFile.read(WexDesignNotes.traceFile(for: page), limit: WexDesignNotes.traceLimit))
        let text = try #require(String(data: data, encoding: .utf8))
        return try text.split(separator: "\n").map { line in
            let obj = try JSONSerialization.jsonObject(with: Data(line.utf8))
            return try #require(obj as? [String: Any])
        }
    }

    @MainActor @Test func notesIgnoreLinksAndInvalidCoordinates() throws {
        let html = try page("design.html")
        let other = try page("other.html")
        let link = WexDesignNotes.file(for: html)
        try FileManager.default.createSymbolicLink(at: link, withDestinationURL: other)
        let notes = WexDesignNotes(page: html)
        notes.save(.init(x: 1e100, y: 1, w: 1, h: 1, text: "", keep: false))
        #expect(notes.notes.isEmpty)
        notes.save(.init(x: 0, y: 1, w: 1, h: 1, text: "", keep: false))
        #expect(try Data(contentsOf: other) == Data(repeating: 0x20, count: 20))
    }

    @MainActor @Test func reshootNamesWhatEachBoxShowsAndRequestsReceipt() {
        let note = WexDesignNotes.Note(x: 10, y: 20, w: 300, h: 40, text: "Keep this exactly as it is", keep: true,
                                       seen: "api-refactor\n  main · 2 changes", place: "Gemini r1 · Appearance")
        let pageURL = URL(fileURLWithPath: "/d/p.html")
        let text = WexDesignNotes.message(page: pageURL, notes: [note],
                                          file: URL(fileURLWithPath: "/d/p.notes.json"))
        #expect(!text.contains("\n"))
        #expect(text.contains("keep #1 (id \(note.id.uuidString), box at 10,20, 300×40 px, on \"Gemini r1 · Appearance\", showing \"api-refactor main · 2 changes\"): Keep this exactly as it is"))
        #expect(text.contains("/d/p.trace.jsonl"))
        #expect(text.contains("\"step\":\"understand\""))
        #expect(text.contains("\"step\":\"redraw\""))
        #expect(text.contains("\"who\":\"agent\""))

        let fresh = WexDesignNotes.message(page: pageURL, notes: [], file: nil)
        #expect(fresh.contains("No notes"))
        #expect(!fresh.contains("\"step\":\"understand\""))
    }

    @MainActor @Test func traceWritesDrawReadSaveCropAndSend() throws {
        let html = try page("index.html")
        let notes = WexDesignNotes(page: html)
        let pngBytes = Data([0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
        var capturedRect: NSRect?
        notes.snapshot = { rect, done in
            capturedRect = rect
            done(pngBytes)
        }

        let note = WexDesignNotes.Note(x: 463, y: 391, w: 451, h: 80, text: "Keep this card", keep: true,
                                       seen: "api-refactor Claude · Working", place: "Gemini r1 › Appearance")
        notes.pendingPick = WexDesignNotes.Pick(
            noteID: note.id,
            viewBox: .init(x: 463, y: 191, w: 451, h: 80),
            pageBox: .init(x: 463, y: 391, w: 451, h: 80),
            viewportBox: .init(x: 463, y: 191, w: 451, h: 80),
            zoom: 1.0, scrollX: 0, scrollY: 200,
            tag: "div", classes: ["wex-mini-card", "anim-smoke"], path: "div#live-card",
            elementRect: .init(x: 424, y: 189, w: 448, h: 79),
            elementViewRect: NSRect(x: 424, y: 189, width: 448, height: 79),
            seen: "api-refactor Claude · Working", place: "Gemini r1 › Appearance"
        )
        notes.save(note)

        #expect(capturedRect == NSRect(x: 424, y: 189, width: 448, height: 79))
        let cropURL = WexDesignNotes.cropFile(for: html, note: note.id)
        #expect(try Data(contentsOf: cropURL) == pngBytes)

        var sentMessage: String?
        notes.send = { text in
            sentMessage = text
            return "Settings redesign"
        }
        notes.reshoot()

        let entries = try readTrace(html)
        #expect(entries.count == 4)
        #expect(entries.map { $0["step"] as? String } == ["draw", "read", "save", "send"])
        for entry in entries {
            #expect(entry["who"] as? String == "code")
            #expect(entry["note"] as? String == note.id.uuidString)
            #expect((entry["at"] as? String)?.isEmpty == false)
        }

        let drawIn = try #require(entries[0]["in"] as? [String: Any])
        let drawOut = try #require(entries[0]["out"] as? [String: Any])
        #expect(drawIn["zoom"] as? Double == 1.0)
        #expect((drawIn["viewBox"] as? [String: Any])?["w"] as? Double == 451)
        #expect((drawOut["pageBox"] as? [String: Any])?["y"] as? Double == 391)

        let readOut = try #require(entries[1]["out"] as? [String: Any])
        #expect(readOut["tag"] as? String == "div")
        #expect(readOut["classes"] as? [String] == ["wex-mini-card", "anim-smoke"])
        #expect(readOut["path"] as? String == "div#live-card")
        #expect((readOut["rect"] as? [String: Any])?["w"] as? Double == 448)
        #expect(readOut["seen"] as? String == "api-refactor Claude · Working")
        #expect(readOut["place"] as? String == "Gemini r1 › Appearance")
        #expect(readOut["crop"] as? String == "index.trace/\(note.id.uuidString)-drawn.png")

        let saveIn = try #require(entries[2]["in"] as? [String: Any])
        #expect(saveIn["keep"] as? Bool == true)
        #expect(saveIn["text"] as? String == "Keep this card")

        let sendOut = try #require(entries[3]["out"] as? [String: Any])
        #expect(sendOut["terminal"] as? String == "Settings redesign")
        #expect(sendOut["message"] as? String == sentMessage)
    }

    @MainActor @Test func traceAndCropDoNotFollowSymlinks() throws {
        let html = try page("linked.html")
        let targetTrace = try page("target-trace.txt")
        let targetDir = folder.appendingPathComponent("target-dir")
        try FileManager.default.createDirectory(at: targetDir, withIntermediateDirectories: true)

        try FileManager.default.createSymbolicLink(at: WexDesignNotes.traceFile(for: html), withDestinationURL: targetTrace)
        try FileManager.default.createSymbolicLink(at: WexDesignNotes.traceFolder(for: html), withDestinationURL: targetDir)

        let notes = WexDesignNotes(page: html)
        notes.snapshot = { _, done in done(Data([1, 2, 3, 4])) }
        let note = WexDesignNotes.Note(x: 1, y: 2, w: 30, h: 40, text: "Test", keep: false)
        notes.pendingPick = WexDesignNotes.Pick(
            noteID: note.id,
            viewBox: .init(x: 1, y: 2, w: 30, h: 40),
            pageBox: .init(x: 1, y: 2, w: 30, h: 40),
            viewportBox: .init(x: 1, y: 2, w: 30, h: 40),
            zoom: 1, scrollX: 0, scrollY: 0,
            tag: "div", classes: [], path: "div",
            elementRect: .init(x: 1, y: 2, w: 30, h: 40),
            elementViewRect: NSRect(x: 1, y: 2, width: 30, height: 40),
            seen: "", place: nil
        )
        notes.save(note)

        #expect(try Data(contentsOf: targetTrace) == Data(repeating: 0x20, count: 20))
        #expect(try FileManager.default.contentsOfDirectory(atPath: targetDir.path).isEmpty)
    }
}
#endif
