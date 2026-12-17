#if os(macOS)
import AppKit
import Darwin
import SwiftUI

/// The Monitor's Fix, for what's slowing the Mac. What can't lose anything of yours goes at once:
/// build files and caches that rebuild themselves. Then a short list of what you might free next,
/// safest first, for you to tick. Your files, projects and open work never show up.
@MainActor
final class OrcaMonitorFix: ObservableObject {
    enum Area { case memory, processor, disk }

    struct Ask: Identifiable {
        let id: String
        let title: String
        let detail: String
        /// What it frees, in bytes; 0 when it calms the processor instead.
        let bytes: UInt64
        /// 0 safest … 1 least safe: its color band.
        let risk: Double
        var picked = false
        var result: String?
        /// Its color: 0 green, 1 yellow, 2 orange. The list goes safest first, biggest first in each.
        var band: Int { risk < 0.35 ? 0 : risk < 0.6 ? 1 : 2 }
        let run: @MainActor () async -> String
    }

    @Published private(set) var cleaning = true
    /// What went at once, as "Xcode build files · 38 GB".
    @Published private(set) var cleaned: [String] = []
    @Published private(set) var freedAtOnce: UInt64 = 0
    @Published var asks: [Ask] = []
    @Published private(set) var freeing = false

    let areas: Set<Area>

    /// `only`: one area, from its own tab, whether or not it's full; else every area that's struggling.
    init(reading: OrcaMonitorReading, only: Area? = nil) {
        var areas: Set<Area> = only.map { [$0] } ?? []
        if only == nil, memoryTight(reading) { areas.insert(.memory) }
        if only == nil, reading.cpu >= 85 || reading.thermal.rawValue >= 2 { areas.insert(.processor) }
        if only == nil, reading.diskTotal > 0, Double(reading.diskUsed) / Double(reading.diskTotal) >= 0.9 { areas.insert(.disk) }
        self.areas = areas.isEmpty ? [.memory, .processor, .disk] : areas
        start(reading)
    }

    private func start(_ reading: OrcaMonitorReading) {
        let disk = areas.contains(.disk)
        Task {
            let done = disk ? await Task.detached(priority: .utility) { Self.cleanSafely() }.value : ([], 0)
            cleaned = done.0
            freedAtOnce = done.1
            asks = await makeAsks(reading).sorted { $0.band != $1.band ? $0.band < $1.band : $0.bytes > $1.bytes }
            cleaning = false
        }
    }

    var pickedBytes: UInt64 { asks.filter(\.picked).reduce(0) { $0 + $1.bytes } }

    func freePicked() {
        guard !freeing else { return }
        freeing = true
        Task {
            for index in asks.indices where asks[index].picked && asks[index].result == nil {
                asks[index].result = await asks[index].run()
                asks[index].picked = false
            }
            freeing = false
        }
    }

    // MARK: What it asks about

    private func makeAsks(_ reading: OrcaMonitorReading) async -> [Ask] {
        var asks: [Ask] = []
        if areas.contains(.memory) || areas.contains(.processor) {
            asks += sleepAsk(reading)
            let apps = await Task.detached(priority: .utility) { Self.appMemory() }.value
            asks += testCopyAsks(apps) + appAsks(apps)
        }
        if areas.contains(.disk) {
            asks += await Task.detached(priority: .utility) { Self.diskAsks() }.value
        }
        return asks
    }

    private func sleepAsk(_ reading: OrcaMonitorReading) -> [Ask] {
        guard let canvas = CanvasController.shared else { return [] }
        let idle = canvas.readyToSleep(idle: 15)
        guard !idle.isEmpty else { return [] }
        let panes = Set(idle.map(\.id))
        let bytes = reading.terminals.filter { panes.contains($0.pane) }.reduce(0) { $0 + $1.memory }
        return [Ask(
            id: "sleep", title: "Put \(idle.count) idle terminal\(idle.count == 1 ? "" : "s") to sleep",
            detail: "Idle 15 minutes or more. Each keeps its conversation; a click wakes it.",
            bytes: bytes, risk: 0.25
        ) { [weak canvas] in
            let count = canvas?.fallAsleep(canvas?.readyToSleep(idle: 15) ?? []) ?? 0
            return "\(count) asleep"
        }]
    }

    /// Debug copies of Wex that agents opened to test, outside /Applications.
    private func testCopyAsks(_ apps: [String: UInt64]) -> [Ask] {
        let copies = NSWorkspace.shared.runningApplications.filter { app in
            app.processIdentifier != ProcessInfo.processInfo.processIdentifier
                && app.bundleIdentifier?.hasPrefix("com.lawliang.lostty") == true
                && app.bundleURL?.path.hasPrefix("/Applications/") == false
        }
        guard !copies.isEmpty else { return [] }
        let bytes = copies.compactMap { $0.bundleURL.map { apps[$0.path] ?? 0 } }.reduce(0, +)
        return [Ask(
            id: "copies", title: "Quit \(copies.count) Wex test cop\(copies.count == 1 ? "y" : "ies")",
            detail: "Debug copies agents opened to test. Asked to quit, like ⌘Q.", bytes: bytes, risk: 0.15
        ) {
            for app in copies { app.terminate() }
            return "Asked to quit"
        }]
    }

    /// Apps never offered: Wex, the one you're in, and ones you'd lose something by quitting.
    private static let kept: Set<String> = [
        "com.apple.finder", "com.apple.mail", "com.apple.MobileSMS", "com.apple.dt.Xcode", "com.apple.systempreferences",
    ]

    /// Other apps using a lot of memory, hidden ones first: asked to quit, so they can save.
    private func appAsks(_ apps: [String: UInt64]) -> [Ask] {
        let me = ProcessInfo.processInfo.processIdentifier
        let front = NSWorkspace.shared.frontmostApplication?.processIdentifier
        let found = NSWorkspace.shared.runningApplications.compactMap { app -> (NSRunningApplication, UInt64)? in
            guard app.activationPolicy == .regular, app.processIdentifier != me, app.processIdentifier != front,
                  let id = app.bundleIdentifier, !Self.kept.contains(id), !id.hasPrefix("com.lawliang."),
                  let path = app.bundleURL?.path, !path.hasPrefix("/System/"),
                  let bytes = apps[path], bytes >= 400 << 20 else { return nil }
            return (app, bytes)
        }
        return found.sorted { $0.1 > $1.1 }.prefix(5).map { app, bytes in
            let name = app.localizedName ?? "App"
            return Ask(
                id: "app-\(app.processIdentifier)", title: "Quit \(name)",
                detail: app.isHidden ? "Hidden. Asked to quit, like ⌘Q." : "Open in the back. Asked to quit, like ⌘Q, so it can save.",
                bytes: bytes, risk: app.isHidden ? 0.5 : 0.7
            ) {
                app.terminate()
                return "Asked to quit"
            }
        }
    }

    // MARK: Disk

    private nonisolated static var home: String { NSHomeDirectory() }
    private nonisolated static var derivedData: String { "\(home)/Library/Developer/Xcode/DerivedData" }

    /// Deletes what rebuilds itself and that no build is using: Xcode build folders untouched for an
    /// hour, simulators for iOS versions no longer installed, the simulators' caches, npm's and
    /// Homebrew's download caches. What went, and how much the disk gained.
    private nonisolated static func cleanSafely() -> ([String], UInt64) {
        let before = available()
        var lines: [String] = []
        let old = subfolders(derivedData).filter { touched($0) < Date().addingTimeInterval(-3600) }
        if !old.isEmpty { lines.append("Xcode build files · \(remove(old))") }
        if run("/usr/bin/xcrun", ["simctl", "delete", "unavailable"]) { lines.append("Simulators for iOS versions you no longer have") }
        let simCaches = subfolders("\(home)/Library/Developer/CoreSimulator/Caches")
        if !simCaches.isEmpty { lines.append("Simulator caches · \(remove(simCaches))") }
        let npm = "\(home)/.npm/_cacache"
        if FileManager.default.fileExists(atPath: npm) { lines.append("npm download cache · \(remove([npm]))") }
        for brew in ["/opt/homebrew/bin/brew", "/usr/local/bin/brew"] where FileManager.default.isExecutableFile(atPath: brew) {
            if run(brew, ["cleanup", "-s"]) { lines.append("Homebrew download cache") }
            break
        }
        let after = available()
        return (lines, after > before ? after - before : 0)
    }

    private nonisolated static func diskAsks() -> [Ask] {
        var asks: [Ask] = []
        let trash = subfolders("\(home)/.Trash")
        let trashBytes = trash.reduce(0) { $0 + OrcaMonitorDiskScan.size($1) }
        if trashBytes > 50 << 20 {
            asks.append(Ask(id: "trash", title: "Empty the Trash", detail: "Files you already threw away.",
                            bytes: trashBytes, risk: 0.2) { await Task.detached { remove(trash) }.value })
        }
        let support = subfolders("\(home)/Library/Developer/Xcode/iOS DeviceSupport").sorted { touched($0) > touched($1) }.dropFirst()
        let supportBytes = support.reduce(0) { $0 + OrcaMonitorDiskScan.size($1) }
        if supportBytes > 200 << 20 {
            asks.append(Ask(id: "support", title: "Old iPhone support files",
                            detail: "For iOS versions your phone no longer runs. The newest stays; Xcode fetches others when a phone needs them.",
                            bytes: supportBytes, risk: 0.3) { [support = Array(support)] in await Task.detached { remove(support) }.value })
        }
        let caches = subfolders("\(home)/Library/Caches").filter {
            let name = ($0 as NSString).lastPathComponent
            return !name.hasPrefix("com.lawliang") && name != "LosttyBench"
        }
        let cacheBytes = caches.reduce(0) { $0 + OrcaMonitorDiskScan.size($1) }
        if cacheBytes > 500 << 20 {
            asks.append(Ask(id: "caches", title: "App caches",
                            detail: "Apps rebuild them, so some open a little slower the first time.",
                            bytes: cacheBytes, risk: 0.45) { await Task.detached { remove(caches) }.value })
        }
        let recent = subfolders(derivedData).filter { touched($0) >= Date().addingTimeInterval(-3600) }
        let recentBytes = recent.reduce(0) { $0 + OrcaMonitorDiskScan.size($1) }
        if recentBytes > 500 << 20 {
            asks.append(Ask(id: "builds", title: "Xcode build files in use",
                            detail: "Built in the last hour: the next build of those projects starts from scratch.",
                            bytes: recentBytes, risk: 0.65) { await Task.detached { remove(recent) }.value })
        }
        return asks
    }

    // MARK: Helpers

    private nonisolated static func subfolders(_ path: String) -> [String] {
        ((try? FileManager.default.contentsOfDirectory(atPath: path)) ?? [])
            .filter { $0 != ".DS_Store" }
            .map { (path as NSString).appendingPathComponent($0) }
    }

    /// When a build last wrote to an Xcode build folder.
    private nonisolated static func touched(_ path: String) -> Date {
        ["", "Build/Intermediates.noindex", "Logs/Build", "Index.noindex", "info.plist"]
            .compactMap { sub in
                try? FileManager.default.attributesOfItem(atPath: (path as NSString).appendingPathComponent(sub))[.modificationDate] as? Date
            }
            .max() ?? .distantPast
    }

    /// Deletes `paths`; how much went, as a size.
    @discardableResult
    private nonisolated static func remove(_ paths: [String]) -> String {
        var bytes: UInt64 = 0
        for path in paths {
            let size = OrcaMonitorDiskScan.size(path)
            if (try? FileManager.default.removeItem(atPath: path)) != nil { bytes += size }
        }
        return OrcaMonitorFormat.size(bytes)
    }

    private nonisolated static func run(_ tool: String, _ arguments: [String]) -> Bool {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: tool)
        process.arguments = arguments
        process.standardOutput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        guard (try? process.run()) != nil else { return false }
        process.waitUntilExit()
        return process.terminationStatus == 0
    }

    private nonisolated static func available() -> UInt64 {
        let values = try? URL(fileURLWithPath: home).resourceValues(forKeys: [.volumeAvailableCapacityForImportantUsageKey])
        return UInt64(max(values?.volumeAvailableCapacityForImportantUsage ?? 0, 0))
    }

    /// Memory by app: each process's footprint, added to the app bundle it runs from.
    private nonisolated static func appMemory() -> [String: UInt64] {
        var pids = [pid_t](repeating: 0, count: 8192)
        let count = Int(proc_listallpids(&pids, Int32(pids.count * MemoryLayout<pid_t>.size)))
        var byApp: [String: UInt64] = [:]
        var path = [CChar](repeating: 0, count: Int(MAXPATHLEN) * 4)
        for pid in pids.prefix(max(count, 0)) where pid > 0 {
            guard proc_pidpath(pid, &path, UInt32(path.count)) > 0 else { continue }
            let full = String(cString: path)
            guard let end = full.range(of: ".app/") else { continue }
            let bundle = String(full[..<end.lowerBound]) + ".app"
            var info = rusage_info_v2()
            let ok = withUnsafeMutablePointer(to: &info) {
                $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(pid, RUSAGE_INFO_V2, $0) }
            }
            if ok == 0 { byApp[bundle, default: 0] += info.ri_phys_footprint }
        }
        return byApp
    }
}

/// The Fix tab: what went at once, then the list for you, safest first.
struct OrcaMonitorFixPage: View {
    @ObservedObject var fix: OrcaMonitorFix

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            OrcaMonitorBox(title: fix.cleaning ? "Freeing what's safe…" : "Freed at once") {
                if fix.cleaning {
                    ProgressView().controlSize(.small).frame(maxWidth: .infinity, alignment: .leading)
                } else if fix.cleaned.isEmpty {
                    line("checkmark", "Nothing safe to free right now.", WexTheme.textSecondary)
                } else {
                    ForEach(fix.cleaned, id: \.self) { line("checkmark", $0, WexTheme.success) }
                    if fix.freedAtOnce > 0 {
                        Text("The disk has \(OrcaMonitorFormat.size(fix.freedAtOnce)) more free.")
                            .font(.system(size: 11.5)).foregroundStyle(WexTheme.textSecondary)
                    }
                }
            }
            if !fix.cleaning {
                OrcaMonitorBox(title: fix.asks.isEmpty ? "Nothing else to free" : "Free next? Safest first") {
                    ForEach($fix.asks) { $ask in OrcaMonitorFixRow(ask: $ask, busy: fix.freeing) }
                    if !fix.asks.isEmpty { footer }
                }
            }
        }
        .animation(.easeOut(duration: 0.2), value: fix.cleaning)
    }

    private var footer: some View {
        let picked = fix.asks.filter(\.picked).count
        return HStack {
            Text(picked == 0 ? "Tick what to free." : "\(picked) ticked\(fix.pickedBytes > 0 ? " · about \(OrcaMonitorFormat.size(fix.pickedBytes))" : "")")
                .font(.system(size: 11.5)).foregroundStyle(WexTheme.textSecondary)
            Spacer()
            OrcaMonitorButton(title: fix.freeing ? "Freeing…" : "Free ticked") { fix.freePicked() }
                .disabled(picked == 0 || fix.freeing)
                .opacity(picked == 0 ? 0.5 : 1)
        }
        .padding(.top, 4)
    }

    private func line(_ icon: String, _ text: String, _ color: Color) -> some View {
        HStack(spacing: 7) {
            Image(systemName: icon).font(.system(size: 10, weight: .bold)).foregroundStyle(color)
            Text(text).font(.system(size: 12)).foregroundStyle(WexTheme.textPrimary)
        }
    }
}

private struct OrcaMonitorFixRow: View {
    @Binding var ask: OrcaMonitorFix.Ask
    let busy: Bool
    @State private var hovered = false

    /// Green for the safest, then yellow, then orange.
    private var color: Color {
        [WexTheme.success, WexTheme.warning, Color(losttyHex: 0xE76624)][ask.band]
    }

    var body: some View {
        Button {
            guard ask.result == nil, !busy else { return }
            NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
            ask.picked.toggle()
        } label: {
            HStack(spacing: 9) {
                Image(systemName: ask.result != nil ? "checkmark.circle.fill" : ask.picked ? "checkmark.square.fill" : "square")
                    .font(.system(size: 13)).foregroundStyle(ask.result != nil ? WexTheme.success : ask.picked ? color : WexTheme.textSecondary)
                RoundedRectangle(cornerRadius: 1.5).fill(color).frame(width: 3, height: 26)
                VStack(alignment: .leading, spacing: 1) {
                    Text(ask.title).font(.system(size: 12, weight: .semibold)).foregroundStyle(WexTheme.textPrimary)
                    Text(ask.result ?? ask.detail).font(.system(size: 11)).foregroundStyle(WexTheme.textSecondary).lineLimit(2)
                }
                Spacer(minLength: 6)
                if ask.bytes > 0 {
                    Text(OrcaMonitorFormat.size(ask.bytes)).font(.system(size: 11.5, weight: .medium).monospacedDigit())
                        .foregroundStyle(WexTheme.textPrimary)
                }
            }
            .padding(.vertical, 5).padding(.horizontal, 6)
            .background(RoundedRectangle(cornerRadius: 6).fill(WexTheme.textPrimary.opacity(hovered && ask.result == nil ? 0.05 : 0)))
            .contentShape(Rectangle())
        }
        .buttonStyle(OrcaMonitorPressStyle())
        .onHover { hovered = $0 }
        .opacity(ask.result != nil ? 0.6 : 1)
        .animation(.easeOut(duration: 0.12), value: ask.picked)
    }
}
#endif
