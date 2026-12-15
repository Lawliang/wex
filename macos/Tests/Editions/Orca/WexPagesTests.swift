#if os(macOS)
import Foundation
import Testing
@testable import Lostty

struct WexPagesTests {
    private func folder() throws -> URL {
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("WexPagesTests-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        return url
    }

    @Test func aPageLinksToTheFilesBesideIt() {
        let html = #"<img src="shot.png"><video src='clips/a.mp4'></video><a href="https://x.com">x</a>"#
            + ##"<link href="/abs.css"><div style="background:url(bg%20one.jpg)"></div><a href="#top">t</a>"##
        #expect(WexPages.links(in: html) == ["shot.png", "clips/a.mp4", "bg one.jpg"])
    }

    @MainActor @Test func aPageOutlivesItsFileThroughWexsCopy() throws {
        let root = try folder()
        let pages = root.appendingPathComponent("scratch")
        try FileManager.default.createDirectory(at: pages.appendingPathComponent("clips"), withIntermediateDirectories: true)
        let page = pages.appendingPathComponent("drag.html")
        try #"<title>Drag</title><video src="clips/a.mp4"></video><img src="../secret.png">"#.write(to: page, atomically: true, encoding: .utf8)
        try Data("clip".utf8).write(to: pages.appendingPathComponent("clips/a.mp4"))
        try Data("no".utf8).write(to: root.appendingPathComponent("secret.png"))
        let list = root.appendingPathComponent("wex-pages.json")
        let pane = UUID()

        WexPages(url: list).add(page, pane: pane)
        try FileManager.default.removeItem(at: pages)

        let restarted = WexPages(url: list)
        let kept = try #require(restarted.pages(of: pane).first)
        #expect(kept.title == "Drag")
        #expect(kept.url.path != page.path)
        let copied = kept.url.deletingLastPathComponent()
        #expect(FileManager.default.fileExists(atPath: copied.appendingPathComponent("clips/a.mp4").path))
        #expect(!FileManager.default.fileExists(atPath: copied.deletingLastPathComponent().appendingPathComponent("secret.png").path))

        restarted.archive(page.path)
        #expect(restarted.pages(of: pane).isEmpty)
        #expect(!FileManager.default.fileExists(atPath: copied.path))
        let shelved = try FileManager.default.contentsOfDirectory(
            at: restarted.archive.appendingPathComponent(pane.uuidString), includingPropertiesForKeys: nil)
        #expect(shelved.count == 1)
        #expect(FileManager.default.fileExists(atPath: shelved[0].appendingPathComponent("clips/a.mp4").path))
        try? FileManager.default.removeItem(at: root)
    }

    @Test func aCheckIsDoneOnceOpenedAndOtherPagesGoStaleByKind() {
        let now = Date()
        func page(_ title: String, _ kind: WexPages.Category?, fresh: Bool = false, starred: Bool? = nil, days: Double) -> WexPages.Page {
            WexPages.Page(path: "/p/\(title).html", title: title, fresh: fresh, made: now.addingTimeInterval(-days * 86400),
                          category: kind, starred: starred)
        }
        #expect(WexPages.use(page("Pop-up closes on one click", nil, days: 0), now: now) == .done)
        #expect(WexPages.use(page("Proof", .verify, fresh: true, days: 30), now: now) == .inUse)
        #expect(WexPages.use(page("Proof", .verify, starred: true, days: 30), now: now) == .inUse)
        #expect(WexPages.use(page("Options", .brainstorm, days: 3), now: now) == .inUse)
        #expect(WexPages.use(page("Options", .brainstorm, days: 8), now: now) == .stale)
        #expect(WexPages.use(page("Usage", .research, days: 8), now: now) == .inUse)
        #expect(WexPages.use(page("Launch film", .marketing, days: 90), now: now) == .inUse)
    }

    @MainActor @Test func cleanupArchivesOnlyATerminalsDonePages() throws {
        let root = try folder()
        let pane = UUID()
        let pages = WexPages(url: root.appendingPathComponent("wex-pages.json"))
        for name in ["Menu fixed", "Options"] {
            let page = root.appendingPathComponent("\(name).html")
            try "<title>\(name)</title>".write(to: page, atomically: true, encoding: .utf8)
            pages.add(page, pane: pane)
            pages.opened(page.path)
        }
        #expect(pages.cleanable(pane).map(\.title) == ["Menu fixed"])
        pages.clean(pane)
        #expect(pages.pages(of: pane).map(\.title) == ["Options"])
    }

    @MainActor @Test func aStarredPageListsFirst() throws {
        let root = try folder()
        let pane = UUID()
        let pages = WexPages(url: root.appendingPathComponent("wex-pages.json"))
        for name in ["a", "b", "c"] {
            let page = root.appendingPathComponent("\(name).html")
            try "<title>\(name)</title>".write(to: page, atomically: true, encoding: .utf8)
            pages.add(page, pane: pane)
        }
        pages.toggleStar(root.appendingPathComponent("a.html").path)
        #expect(WexPages.ordered(pages.pages(of: pane)).map(\.title) == ["a", "c", "b"])
        let restarted = WexPages(url: root.appendingPathComponent("wex-pages.json"))
        #expect(restarted.page(root.appendingPathComponent("a.html").path)?.starred == true)
        restarted.toggleStar(root.appendingPathComponent("a.html").path)
        #expect(WexPages.ordered(restarted.pages(of: pane)).map(\.title) == ["c", "b", "a"])
        try? FileManager.default.removeItem(at: root)
    }

    @MainActor @Test func aPageListedBeforeCopiesGetsOneAtLaunch() throws {
        let root = try folder()
        let page = root.appendingPathComponent("old.html")
        try "<title>Old</title>".write(to: page, atomically: true, encoding: .utf8)
        let pane = UUID()
        let list = root.appendingPathComponent("wex-pages.json")
        let saved = [pane.uuidString: [WexPages.Page(path: page.path, title: "Old", fresh: false, made: nil, copy: nil)]]
        try JSONEncoder().encode(saved).write(to: list)

        let copy = try #require(WexPages(url: list).pages(of: pane).first?.copy)
        #expect(FileManager.default.fileExists(atPath: copy))
        try? FileManager.default.removeItem(at: root)
    }

    @MainActor @Test func aPageKeepsItsCategory() throws {
        let root = try folder()
        let pane = UUID()
        let pages = WexPages(url: root.appendingPathComponent("wex-pages.json"))
        for (name, category) in [("a", WexPages.Category.verify), ("b", nil), ("c", .verify)] {
            let page = root.appendingPathComponent("\(name).html")
            try "<title>Page \(name)</title>".write(to: page, atomically: true, encoding: .utf8)
            pages.add(page, category: category, pane: pane)
        }
        #expect(pages.pages(of: pane).map(\.group) == [.verify, .brainstorm, .verify])
        let restarted = WexPages(url: root.appendingPathComponent("wex-pages.json"))
        #expect(restarted.pages(of: pane).first?.category == .verify)
        try? FileManager.default.removeItem(at: root)
    }

    @Test func aPageWithoutACategoryIsGuessedFromItsTitle() {
        #expect(WexPages.Category.guess("Side menu: wider, with option C") == .brainstorm)
        #expect(WexPages.Category.guess("Page pop-up: scroll and zoom, recording") == .verify)
        #expect(WexPages.Category.guess("Side menu tap: render glitch") == .investigate)
        #expect(WexPages.Category.guess("Mac memory cleanup") == .research)
        #expect(WexPages.Category.guess("Retire the Orca edition") == .planning)
        #expect(WexPages.Category.guess("Wex launch video, first cut") == .marketing)
    }
}
#endif
