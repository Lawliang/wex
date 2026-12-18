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

    @MainActor @Test func reshootNamesWhatEachBoxShows() {
        let note = WexDesignNotes.Note(x: 10, y: 20, w: 300, h: 40, text: "Keep this exactly as it is", keep: true,
                                       seen: "api-refactor\n  main · 2 changes", place: "Gemini r1 · Appearance")
        let text = WexDesignNotes.message(page: URL(fileURLWithPath: "/d/p.html"), notes: [note],
                                          file: URL(fileURLWithPath: "/d/p.notes.json"))
        #expect(text.contains("keep #1 (box at 10,20, 300×40 px, on \"Gemini r1 · Appearance\", showing \"api-refactor main · 2 changes\"): Keep this exactly as it is"))
    }
}
#endif
