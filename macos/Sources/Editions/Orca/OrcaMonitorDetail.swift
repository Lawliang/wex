#if os(macOS)
import AppKit
import SwiftUI

/// A meter's own tab: its meter, its graph over ten minutes, and what's behind it.
struct OrcaMonitorDetail: View {
    @ObservedObject var model: OrcaMonitorModel
    let reading: OrcaMonitorReading
    let tab: OrcaMonitorTab
    /// Opens the Fix tab for one area, full or not.
    var fix: (OrcaMonitorFix.Area) -> Void = { _ in }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            switch tab {
            case .memory:
                meter(OrcaMonitorMeters.memory(reading, nil), fix: ("Free up memory…", .memory))
                OrcaMonitorBox(title: "Memory, last 10 minutes") { OrcaMonitorHistory(model: model, reading: reading, measure: .memory) }
                OrcaMonitorBox(title: "Every app and process, most memory first") { OrcaMonitorProcesses(model: model, reading: reading, measure: .memory) }
            case .processor:
                meter(OrcaMonitorMeters.processor(reading, nil), fix: ("Calm the processor…", .processor))
                OrcaMonitorBox(title: "Processor, last 10 minutes") { OrcaMonitorHistory(model: model, reading: reading, measure: .processor) }
                OrcaMonitorBox(title: "What's working the processor") { OrcaMonitorProcesses(model: model, reading: reading, measure: .processor) }
            case .graphics:
                meter(OrcaMonitorMeters.graphics(reading, nil))
                OrcaMonitorBox(title: "Graphics, last 10 minutes") {
                    OrcaMonitorLine(points: model.gpuHistory.map { ($0.at, $0.busy) }, end: reading.at, top: 100,
                                    color: OrcaMonitorModel.palette[0], label: { "\(Int($0.rounded()))%" })
                }
                note("High is normal while a local model answers; it rarely slows other apps. macOS tells how busy the whole graphics chip is, not which app uses it, so there's no split by terminal here.")
            case .heat:
                meter(OrcaMonitorMeters.heat(reading, nil), fix: ("Cool it down…", .processor))
                OrcaMonitorBox(title: "Heat, last 10 minutes") {
                    OrcaMonitorLine(points: model.thermalHistory.map { ($0.at, Double($0.state)) }, end: reading.at, top: 3,
                                    color: WexTheme.warning, label: { OrcaMonitorFormat.thermal(Int($0)).word })
                }
                note("Heat only makes the Mac lag once macOS slows the chip to cool it: \"Slowing\". Until then, look at Memory and Processor. What heats it is what keeps the processor and graphics busy.")
            case .disk:
                meter(OrcaMonitorMeters.disk(reading, nil), fix: ("Free up disk…", .disk))
                OrcaMonitorDiskFolders()
            case .now, .fix:
                EmptyView()
            }
        }
    }

    private func meter(_ meter: OrcaMonitorMeter, fix area: (String, OrcaMonitorFix.Area)? = nil) -> some View {
        HStack(alignment: .top, spacing: 10) {
            meter.frame(maxWidth: 260, alignment: .leading)
            if let area { OrcaMonitorButton(title: area.0) { fix(area.1) } }
        }
    }

    private func note(_ text: String) -> some View {
        Text(text).font(.system(size: 11.5)).foregroundStyle(WexTheme.textSecondary).fixedSize(horizontal: false, vertical: true)
    }
}

/// Every process Wex knows of, in its terminals and outside, by memory or processor.
struct OrcaMonitorProcesses: View {
    @ObservedObject var model: OrcaMonitorModel
    let reading: OrcaMonitorReading
    let measure: OrcaMonitorMeasure

    var body: some View {
        let cores = Double(max(reading.cores, 1))
        let all = reading.terminals.flatMap { t in t.processes.map { ($0, t.pane) } } + reading.outside.map { ($0, OrcaMonitorModel.outside) }
        let rows = all.sorted { measure == .memory ? $0.0.memory > $1.0.memory : $0.0.cpu > $1.0.cpu }.prefix(15)
        let top = max(rows.first.map { measure == .memory ? Double($0.0.memory) : $0.0.cpu / cores } ?? 1, 1e-9)
        VStack(spacing: 3) {
            ForEach(Array(rows.enumerated()), id: \.offset) { _, row in
                let value = measure == .memory ? Double(row.0.memory) : row.0.cpu / cores
                HStack(spacing: 8) {
                    Text(row.0.name).font(.system(size: 11.5, weight: .medium)).foregroundStyle(WexTheme.textPrimary)
                        .lineLimit(1).frame(width: 170, alignment: .leading)
                    RoundedRectangle(cornerRadius: 2).fill(model.color(of: row.1)).frame(width: 8, height: 8)
                    Text(model.name(of: row.1)).font(.system(size: 11)).foregroundStyle(WexTheme.textSecondary)
                        .lineLimit(1).frame(width: 130, alignment: .leading)
                    GeometryReader { geo in
                        RoundedRectangle(cornerRadius: 3).fill(Color.white.opacity(0.35))
                            .frame(width: max(2, geo.size.width * value / top))
                    }
                    .frame(height: 6)
                    Text(measure == .memory ? OrcaMonitorFormat.size(row.0.memory) : OrcaMonitorFormat.percent(value) + "%")
                        .font(.system(size: 11, design: .monospaced)).foregroundStyle(WexTheme.textPrimary)
                        .frame(width: 64, alignment: .trailing)
                    Group {
                        if row.1 != OrcaMonitorModel.outside {
                            OrcaMonitorButton(title: "Show") { model.show(row.1) }
                        } else {
                            Color.clear
                        }
                    }
                    .frame(width: 52, alignment: .trailing)
                }
            }
        }
    }
}

/// A plain line over ten minutes: graphics busy, or heat.
struct OrcaMonitorLine: View {
    let points: [(Date, Double)]
    let end: Date
    let top: Double
    let color: Color
    let label: (Double) -> String

    var body: some View {
        Canvas { context, size in
            let plot = CGRect(x: 54, y: 6, width: size.width - 54, height: size.height - 22)
            let start = end.addingTimeInterval(-OrcaMonitorModel.keep)
            func x(_ date: Date) -> CGFloat { plot.minX + plot.width * CGFloat(date.timeIntervalSince(start) / OrcaMonitorModel.keep) }
            func y(_ value: Double) -> CGFloat { plot.maxY - plot.height * CGFloat(min(value / top, 1)) }
            for value in [0, top / 2, top] {
                var rule = Path()
                rule.move(to: CGPoint(x: plot.minX, y: y(value)))
                rule.addLine(to: CGPoint(x: plot.maxX, y: y(value)))
                context.stroke(rule, with: .color(.white.opacity(0.06)), lineWidth: 1)
                context.draw(Text(label(value)).font(.system(size: 9)).foregroundStyle(WexTheme.textSecondary),
                             at: CGPoint(x: plot.minX - 5, y: y(value)), anchor: .trailing)
            }
            guard points.count > 1 else { return }
            var line = Path()
            line.move(to: CGPoint(x: x(points[0].0), y: y(points[0].1)))
            for point in points.dropFirst() { line.addLine(to: CGPoint(x: x(point.0), y: y(point.1))) }
            context.stroke(line, with: .color(color), style: StrokeStyle(lineWidth: 2, lineJoin: .round))
            for (i, fraction) in [0.0, 1.0].enumerated() {
                let date = start.addingTimeInterval(OrcaMonitorModel.keep * fraction)
                context.draw(Text(OrcaMonitorFormat.time(date)).font(.system(size: 9, design: .monospaced))
                    .foregroundStyle(WexTheme.textSecondary),
                             at: CGPoint(x: x(date), y: size.height - 5), anchor: i == 0 ? .leading : .trailing)
            }
        }
        .frame(height: 110)
    }
}

/// Where the disk's space went, among the folders that grow while you build and run models: measured
/// only when asked, never in the background.
struct OrcaMonitorDiskFolders: View {
    @StateObject private var scan = OrcaMonitorDiskScan.shared

    var body: some View {
        OrcaMonitorBox(title: "Where the space went", trailing: AnyView(OrcaMonitorButton(title: scan.scanning ? "Measuring…" : "Measure") { scan.run() })) {
            if scan.folders.isEmpty {
                Text(scan.scanning ? "Measuring the folders: this can take a minute." : "Measure reads the folders below once; it doesn't keep watching.")
                    .font(.system(size: 11.5)).foregroundStyle(WexTheme.textSecondary)
            }
            let top = Double(max(scan.folders.map(\.bytes).max() ?? 1, 1))
            ForEach(scan.folders, id: \.path) { folder in
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(folder.name).font(.system(size: 11.5, weight: .medium)).foregroundStyle(WexTheme.textPrimary)
                        Text(folder.why).font(.system(size: 10.5)).foregroundStyle(WexTheme.textSecondary)
                    }
                    .frame(width: 230, alignment: .leading)
                    GeometryReader { geo in
                        RoundedRectangle(cornerRadius: 3).fill(OrcaMonitorModel.palette[0])
                            .frame(width: max(2, geo.size.width * Double(folder.bytes) / top))
                    }
                    .frame(height: 8)
                    Text(OrcaMonitorFormat.size(folder.bytes)).font(.system(size: 11, design: .monospaced))
                        .foregroundStyle(WexTheme.textPrimary).frame(width: 70, alignment: .trailing)
                    OrcaMonitorButton(title: "Reveal") { NSWorkspace.shared.activateFileViewerSelecting([URL(fileURLWithPath: folder.path)]) }
                }
            }
            if let at = scan.at {
                Text("Measured \(at.formatted(.relative(presentation: .named))). Wex never deletes these; remove what you don't need yourself.")
                    .font(.system(size: 10.5)).foregroundStyle(WexTheme.textSecondary)
            }
        }
    }
}

@MainActor
final class OrcaMonitorDiskScan: ObservableObject {
    static let shared = OrcaMonitorDiskScan()
    /// A measurement is kept this long before Measure reads again.
    static let keep: TimeInterval = 15 * 60

    struct Folder: Equatable {
        var name: String
        var why: String
        var path: String
        var bytes: UInt64
    }

    @Published private(set) var folders: [Folder] = []
    @Published private(set) var scanning = false
    @Published private(set) var at: Date?

    nonisolated static var candidates: [(String, String, String)] {
        let home = FileManager.default.homeDirectoryForCurrentUser.path
        return [
            ("Xcode builds", "DerivedData: rebuilt when deleted", "\(home)/Library/Developer/Xcode/DerivedData"),
            ("iPhone simulators", "CoreSimulator devices", "\(home)/Library/Developer/CoreSimulator/Devices"),
            ("Local models", "Ollama's downloaded models", "\(home)/.ollama/models"),
            ("Model downloads", "Hugging Face cache", "\(home)/.cache/huggingface"),
            ("App caches", "Library/Caches", "\(home)/Library/Caches"),
            ("Downloads", "your Downloads folder", "\(home)/Downloads"),
        ]
    }

    func run() {
        guard !scanning else { return }
        if let at, Date().timeIntervalSince(at) < Self.keep { return }
        scanning = true
        Task.detached(priority: .background) {
            let measured = Self.candidates.compactMap { name, why, path -> Folder? in
                guard FileManager.default.fileExists(atPath: path) else { return nil }
                return Folder(name: name, why: why, path: path, bytes: Self.size(path))
            }
            await MainActor.run {
                self.folders = measured.sorted { $0.bytes > $1.bytes }
                self.at = Date()
                self.scanning = false
            }
        }
    }

    nonisolated static func size(_ path: String) -> UInt64 {
        let keys: [URLResourceKey] = [.totalFileAllocatedSizeKey, .isRegularFileKey]
        guard let walk = FileManager.default.enumerator(at: URL(fileURLWithPath: path), includingPropertiesForKeys: keys,
                                                        options: [], errorHandler: { _, _ in true }) else { return 0 }
        var total: UInt64 = 0
        for case let url as URL in walk {
            guard let values = try? url.resourceValues(forKeys: Set(keys)), values.isRegularFile == true else { continue }
            total += UInt64(values.totalFileAllocatedSize ?? 0)
        }
        return total
    }
}
#endif
