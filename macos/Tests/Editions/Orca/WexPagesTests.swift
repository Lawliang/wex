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

        restarted.remove(page.path)
        #expect(restarted.pages(of: pane).isEmpty)
        #expect(!FileManager.default.fileExists(atPath: copied.path))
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

    @MainActor @Test func pagesGroupByCategoryNewestFirst() throws {
        let root = try folder()
        let pane = UUID()
        let pages = WexPages(url: root.appendingPathComponent("wex-pages.json"))
        for (name, category) in [("a", WexPages.Category.verify), ("b", nil), ("c", .verify)] {
            let page = root.appendingPathComponent("\(name).html")
            try "<title>Page \(name)</title>".write(to: page, atomically: true, encoding: .utf8)
            pages.add(page, category: category, pane: pane)
        }
        let groups = WexPages.grouped(pages.pages(of: pane))
        #expect(groups.map(\.0) == [.brainstorm, .verify])
        #expect(groups[1].1.map(\.title) == ["Page c", "Page a"])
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
