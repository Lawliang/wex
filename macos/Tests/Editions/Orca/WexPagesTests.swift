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
}
#endif
