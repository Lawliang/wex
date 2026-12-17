#if os(macOS)
import AppKit
import Darwin
import SwiftUI

/// Everything using memory on the Mac, in Wex or not: each app with all its helper processes,
/// each command-line tool by name, and what's left for macOS. Read while the Memory tab is open,
/// every 10 seconds; never in the background.
struct OrcaMonitorMemoryByApp: View {
    let reading: OrcaMonitorReading
    @State private var groups: [OrcaMonitorMemoryGroup] = []
    @State private var showAll = false

    var body: some View {
        OrcaMonitorBox(title: "Everything using memory, by app") {
            if groups.isEmpty {
                Text("Reading…").font(.system(size: 11.5)).foregroundStyle(WexTheme.textSecondary)
            }
            let rows = rows
            let top = Double(max(rows.first?.bytes ?? 1, 1))
            ForEach(rows) { group in
                HStack(spacing: 8) {
                    Group {
                        if let icon = group.icon {
                            Image(nsImage: icon).resizable().frame(width: 14, height: 14)
                        } else {
                            Image(systemName: group.isSystem ? "apple.logo" : "terminal").font(.system(size: 10))
                                .foregroundStyle(WexTheme.textSecondary).frame(width: 14, height: 14)
                        }
                    }
                    Text(group.label).font(.system(size: 11.5, weight: .medium)).foregroundStyle(WexTheme.textPrimary)
                        .lineLimit(1).frame(width: 200, alignment: .leading)
                    GeometryReader { geo in
                        RoundedRectangle(cornerRadius: 3).fill(group.isSystem ? Color(losttyHex: 0x8A8394) : OrcaMonitorModel.palette[0])
                            .frame(width: max(2, geo.size.width * Double(group.bytes) / top))
                    }
                    .frame(height: 8)
                    Text(OrcaMonitorFormat.size(group.bytes)).font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(WexTheme.textPrimary).frame(width: 70, alignment: .trailing)
                }
            }
            if groups.count > Self.shown {
                OrcaMonitorButton(title: showAll ? "Show fewer" : "Show all \(groups.count)") { showAll.toggle() }
            }
            Text("An app's line adds up all its helper processes. Memory macOS keeps for itself, and processes Wex isn't allowed to read, count under macOS.")
                .font(.system(size: 10.5)).foregroundStyle(WexTheme.textSecondary).fixedSize(horizontal: false, vertical: true)
        }
        .task {
            while !Task.isCancelled {
                groups = await Task.detached(priority: .utility) { OrcaMonitorMemoryGroup.read() }.value
                try? await Task.sleep(for: .seconds(10))
            }
        }
    }

    private static let shown = 10

    /// The biggest groups, then macOS: what the read groups don't cover of the memory in use.
    private var rows: [OrcaMonitorMemoryGroup] {
        guard !groups.isEmpty else { return [] }
        let seen = groups.reduce(0) { $0 + $1.bytes }
        let system = reading.memoryUsed > seen
            ? [OrcaMonitorMemoryGroup(id: "macos", name: "macOS and system", count: 0, bytes: reading.memoryUsed - seen, bundle: nil)] : []
        return Array(groups.prefix(showAll ? groups.count : Self.shown)) + system
    }
}

struct OrcaMonitorMemoryGroup: Identifiable, Equatable {
    let id: String
    let name: String
    /// How many processes it adds up.
    var count: Int
    var bytes: UInt64
    /// The app's bundle, for its icon; nil for a command-line tool.
    let bundle: String?

    var isSystem: Bool { id == "macos" }
    var label: String { count > 1 && bundle == nil ? "\(name) ×\(count)" : name }
    var icon: NSImage? { bundle.map { NSWorkspace.shared.icon(forFile: $0) } }

    /// Every process this user may read, added up by the app it runs from, else by its name.
    nonisolated static func read() -> [OrcaMonitorMemoryGroup] {
        var pids = [pid_t](repeating: 0, count: 8192)
        let found = Int(proc_listallpids(&pids, Int32(pids.count * MemoryLayout<pid_t>.size)))
        var groups: [String: OrcaMonitorMemoryGroup] = [:]
        var path = [CChar](repeating: 0, count: Int(MAXPATHLEN) * 4)
        for pid in pids.prefix(max(found, 0)) where pid > 0 {
            var info = rusage_info_v2()
            let ok = withUnsafeMutablePointer(to: &info) {
                $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) { proc_pid_rusage(pid, RUSAGE_INFO_V2, $0) }
            }
            guard ok == 0, proc_pidpath(pid, &path, UInt32(path.count)) > 0 else { continue }
            let full = String(cString: path)
            let key: String
            let name: String
            var bundle: String?
            if let end = full.range(of: ".app/") {
                key = String(full[..<end.lowerBound]) + ".app"
                bundle = key
                name = (FileManager.default.displayName(atPath: key) as NSString).deletingPathExtension
            } else {
                name = (full as NSString).lastPathComponent
                key = name
            }
            groups[key, default: OrcaMonitorMemoryGroup(id: key, name: name, count: 0, bytes: 0, bundle: bundle)].count += 1
            groups[key]?.bytes += info.ri_phys_footprint
        }
        return groups.values
            .filter { $0.bytes > 20 << 20 }
            .sorted { $0.bytes > $1.bytes }
    }
}
#endif
