#if os(macOS)
import AppKit
import CryptoKit
import Darwin
import SwiftUI
import WebKit

/// A UI design page's notes: boxes the owner drags over parts of the design, each with what to keep or
/// change. Kept beside the page as `<name>.notes.json`, drawn on the page, and sent with Reshoot.
@MainActor
final class WexDesignNotes: ObservableObject {
    struct Note: Codable, Identifiable, Equatable {
        var id = UUID()
        /// The box, in the page's own pixels from its top left, so it stays on the part it marks.
        var x, y, w, h: Double
        var text: String
        /// Keep this part as it is; else change it.
        var keep: Bool
        /// The words under the box when it was drawn. The box shows only while they're under it again,
        /// so it hides when the design switches to another tab, state or alternative. Nil: always shown.
        var seen: String?
        /// Which screen the box was drawn on: the frame's title and the tabs, states and choices selected
        /// on the way down ("Gemini r1 › Appearance"). The box shows only there. Nil: drawn before this.
        var place: String?
        /// Short CSS path of the picked element.
        var path: String?
        /// Short outerHTML snippet of the picked element.
        var snippet: String?

        var valid: Bool {
            [x, y, w, h].allSatisfy { $0.isFinite && Int(exactly: $0.rounded(.towardZero)) != nil }
        }
    }

    struct Rect: Codable, Equatable {
        var x, y, w, h: Double
    }

    struct Pick: Equatable {
        var noteID: UUID
        var viewBox: Rect
        var pageBox: Rect
        var viewportBox: Rect
        var zoom: Double
        var scrollX: Double
        var scrollY: Double
        var tag: String
        var classes: [String]
        var path: String
        var snippet: String
        var elementRect: Rect?
        var elementViewRect: NSRect?
        var seen: String
        var place: String?
    }

    struct ImageComparison: Equatable {
        var same: Bool
        var diff: Double
        var sizeDiff: Double
    }

    struct FindResult: Decodable, Equatable {
        var innerWidth: Double
        var rect: [Double]
        var matchedBy: String
    }

    private struct TraceLine<In: Encodable, Out: Encodable>: Encodable {
        var at: String
        var note: String?
        var step: String
        var who: String
        var input: In
        var output: Out

        enum CodingKeys: String, CodingKey {
            case at, note, step, who
            case input = "in"
            case output = "out"
        }
    }

    private struct DrawIn: Encodable {
        var viewBox: Rect
        var zoom: Double
        var scrollX: Double
        var scrollY: Double
    }

    private struct DrawOut: Encodable {
        var pageBox: Rect
    }

    private struct ReadIn: Encodable {
        var viewportBox: Rect
    }

    private struct ReadOut: Encodable {
        var tag: String
        var classes: [String]
        var path: String
        var snippet: String
        var rect: Rect?
        var seen: String
        var place: String?
        var crop: String?
    }

    private struct SaveIn: Encodable {
        var keep: Bool
        var text: String
    }

    private struct SaveOut: Encodable {
        var file: String
        var count: Int
    }

    private struct SendIn: Encodable {
        var file: String?
        var count: Int
        var pageHash: String?
    }

    private struct SendOut: Encodable {
        var terminal: String
        var message: String
    }

    private struct VerifyIn: Encodable {
        var batch: String
        var expected: String
        var matchedBy: String?
    }

    private struct VerifyOut: Encodable {
        var same: Bool
        var diff: Double?
        var sizeDiff: Double?
        var crop: String?
    }

    private struct ReceiptIn: Encodable {
        var batch: String
    }

    static let traceLimit = 8 * 1024 * 1024
    static let cropLimit = 8 * 1024 * 1024
    static let diffThreshold = 0.02
    static let sizeDiffThreshold = 0.08

    /// `__wexPick(x, y, w, h)` picks the smallest element covering at least 80% of the box (in the
    /// window's viewport pixels), looking inside iframes and returning its rect with iframe offsets
    /// added. `__wexUnder`, `__wexPickRect` and `__wexPickInfo` all share `__wexPick`.
    static let under = """
        window.__wexPick=function(x,y,w,h){var d=document,ox=0,oy=0,e=null;
        for(var depth=0;depth<6;depth++){var at=d.elementFromPoint(x+w/2-ox,y+h/2-oy);if(!at)break;e=at;
        if(at.tagName==='IFRAME'){try{var r=at.getBoundingClientRect();if(!at.contentDocument)break;ox+=r.left;oy+=r.top;d=at.contentDocument;continue}catch(_){break}}break}
        while(e&&e.parentElement){var b=e.getBoundingClientRect();if(b.width*b.height>=0.8*w*h)break;e=e.parentElement}
        if(!e)return null;var b=e.getBoundingClientRect();return {el:e,rect:[b.left+ox,b.top+oy,b.width,b.height]}};
        window.__wexUnder=function(x,y,w,h){var p=window.__wexPick(x,y,w,h);
        return p?(p.el.innerText||p.el.textContent||'').replace(/\\s+/g,' ').trim().slice(0,240):''};
        window.__wexPickRect=function(x,y,w,h){var p=window.__wexPick(x,y,w,h);return p?p.rect:null};
        window.__wexPickInfo=function(x,y,w,h){var p=window.__wexPick(x,y,w,h);if(!p)return null;
        var e=p.el,tag=(e.tagName||'').toLowerCase(),cls=[].slice.call(e.classList||[]);
        var segs=[],cur=e;for(var i=0;i<4&&cur&&cur.nodeType===1;i++){var s=(cur.tagName||'').toLowerCase();
        if(cur.id){segs.unshift(s+'#'+cur.id);break}var cs=[].slice.call(cur.classList||[]).slice(0,2);
        if(cs.length)s+='.'+cs.join('.');segs.unshift(s);cur=cur.parentElement}
        var seen=(e.innerText||e.textContent||'').replace(/\\s+/g,' ').trim().slice(0,240);
        var html=(e.outerHTML||'').slice(0,16000);
        return {tag:tag,classes:cls,path:segs.join(' > '),html:html,rect:p.rect,seen:seen}};
        window.__wexWhere=function(x,y,w,h){var d=document,ox=0,oy=0,out=[],name='';
        var pick='[aria-selected="true"],[aria-pressed="true"],[aria-current]:not([aria-current="false"]),.is-active,.active,.selected,.current,.on';
        for(var depth=0;depth<6;depth++){var seen=[];[].forEach.call(d.querySelectorAll(pick),function(el){
        if(!el.getClientRects().length)return;var t=(el.innerText||'').replace(/\\s+/g,' ').trim();
        if(t.length>1&&t.length<=30&&seen.indexOf(t)<0&&seen.length<5)seen.push(t)});
        var level=[name].concat(seen).filter(function(t){return t}).join(' · ');if(level)out.push(level);
        var at=d.elementFromPoint(x+w/2-ox,y+h/2-oy);if(!at||at.tagName!=='IFRAME')break;
        try{var r=at.getBoundingClientRect();if(!at.contentDocument)break;ox+=r.left;oy+=r.top;name=at.title||'';d=at.contentDocument}catch(_){break}}
        return out.join(' › ').slice(0,300)};
        """

    /// `__wexFind(path, seen, place)`: finds a previously marked element in the new round, first by
    /// CSS path inside the frame for the same alternative, falling back to best word match with `seen`.
    static let find = """
        window.__wexFind=function(path,seen,place){
        var base=function(t){return (t||'').trim().replace(/\\s+r\\d+$/i,'').trim().toLowerCase()};
        var words=function(t){var m=(t||'').toLowerCase().split(/[^a-z0-9]+/).filter(function(x){return x.length>2});
        var u=[];m.forEach(function(x){if(u.indexOf(x)<0)u.push(x)});return u};
        var tw=words(seen);
        var score=function(el){if(!tw.length)return 0;var ew=words(el.innerText||el.textContent||'');
        if(!ew.length)return 0;var hits=tw.filter(function(x){return ew.indexOf(x)>=0}).length;
        if(hits<tw.length*0.5)return 0;return (2*hits)/(tw.length+ew.length)};
        var vis=function(el){var b=el.getBoundingClientRect();return b.width>0&&b.height>0?b:null};
        var levels=(place||'').split(' › ').map(function(s){return s.trim()}).filter(Boolean);
        var frameLevel=levels.length>1?levels[1]:(levels[0]||'');
        var target=base(frameLevel.split(' · ')[0]||'');
        var frames=[];var collect=function(d,ox,oy,depth){if(depth>5)return;
        [].forEach.call(d.querySelectorAll('iframe'),function(f){try{var r=f.getBoundingClientRect();
        if(!f.contentDocument||r.width<=0||r.height<=0)return;
        frames.push({doc:f.contentDocument,ox:ox+r.left,oy:oy+r.top,title:f.title||'',base:base(f.title||'')});
        collect(f.contentDocument,ox+r.left,oy+r.top,depth+1)}catch(_){}})};
        collect(document,0,0,0);
        var scopes=[];
        if(frames.length){
        var exact=target?frames.filter(function(f){return f.base===target}):[];
        var partial=(!exact.length&&target)?frames.filter(function(f){return f.base&&(f.base.indexOf(target)>=0||target.indexOf(f.base)>=0)}):[];
        scopes=exact.length?exact:(partial.length?partial:(target?[]:frames));
        }else{scopes=[{doc:document,ox:0,oy:0}]}
        var pickIn=function(sc){var d=sc.doc,el=null,by=null;
        if(path){try{var ms=[].filter.call(d.querySelectorAll(path),function(x){return vis(x)});
        if(ms.length===1){el=ms[0];by='path'}
        else if(ms.length>1){ms.sort(function(a,b){return score(b)-score(a)});el=ms[0];by='path'}}catch(_){}}
        if(!el&&tw.length&&d.body){var best=null,bestS=0,bestA=1e18;
        [].forEach.call(d.body.querySelectorAll('*'),function(x){
        if(/^(SCRIPT|STYLE|NOSCRIPT|SVG|PATH)$/.test(x.tagName))return;
        var b=vis(x);if(!b)return;var s=score(x);if(s<=0)return;var a=b.width*b.height;
        if(s>bestS+0.001||(Math.abs(s-bestS)<=0.001&&a<bestA)){best=x;bestS=s;bestA=a}});
        if(best){el=best;by='words'}}
        if(!el)return null;var b=el.getBoundingClientRect();
        var vh=(d.defaultView||window).innerHeight;
        if(b.top<0||b.bottom>vh){try{el.scrollIntoView({block:'nearest',inline:'nearest'});b=el.getBoundingClientRect()}catch(_){}}
        return {innerWidth:innerWidth,rect:[b.left+sc.ox,b.top+sc.oy,b.width,b.height],matchedBy:by}};
        for(var i=0;i<scopes.length;i++){var hit=pickIn(scopes[i]);if(hit)return JSON.stringify(hit)}
        return null};
        """

    let page: URL
    @Published private(set) var notes: [Note] = []
    /// Dragging boxes over the page.
    @Published var marking = false
    /// A box just dragged, waiting for its note.
    @Published var draft: Note? {
        didSet { if draft == nil { pendingPick = nil } }
    }
    /// What Reshoot or Verify reported, shown in the bar.
    @Published var said: String?
    /// Sticky `said` messages stay until clicked.
    @Published private(set) var saidSticky = false
    /// Draw and read trace metadata held until the draft is saved or dropped.
    var pendingPick: Pick?
    /// Draws the notes on the page again.
    var redraw: () -> Void = {}
    /// Sends `text` to the terminal that made the page: its name, or nil when it's gone.
    var send: (String) -> String? = { _ in nil }
    /// Captures a PNG snapshot of a view-point rect on the page's web view.
    var snapshot: ((NSRect, @escaping (Data?) -> Void) -> Void)?
    /// Runs JavaScript on the page's web view.
    var evaluate: ((String, @escaping (Any?) -> Void) -> Void)?
    /// Current width of the page's web view in points.
    var viewWidth: () -> Double = { 0 }
    private var verifyToken = 0

    init(page: URL) {
        self.page = page
        notes = BoundedFile.read(Self.file(for: page), limit: 8 * 1024 * 1024)
            .flatMap { try? JSONDecoder().decode([Note].self, from: $0) }?.filter(\.valid) ?? []
    }

    static func file(for page: URL) -> URL {
        page.deletingLastPathComponent().appendingPathComponent(page.deletingPathExtension().lastPathComponent + ".notes.json")
    }

    static func traceFile(for page: URL) -> URL {
        page.deletingLastPathComponent().appendingPathComponent(page.deletingPathExtension().lastPathComponent + ".trace.jsonl")
    }

    static func traceFolder(for page: URL) -> URL {
        page.deletingLastPathComponent().appendingPathComponent(page.deletingPathExtension().lastPathComponent + ".trace")
    }

    static func cropFile(for page: URL, note id: UUID, suffix: String = "drawn") -> URL {
        traceFolder(for: page).appendingPathComponent("\(id.uuidString)-\(suffix).png")
    }

    /// Cuts an element's outerHTML to a compact one-line snippet (at most `limit` characters),
    /// trimming long attribute values and long text runs while keeping tags, ids and classes.
    static func snippet(from html: String, limit: Int = 600) -> String {
        var text = html.replacingOccurrences(of: "\\s+", with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return "" }
        text = trimMatches(in: text, pattern: "([a-zA-Z0-9_:-]+=)(\"[^\"]{48,}\"|'[^']{48,}')") { full, groups in
            guard groups.count == 2 else { return full }
            let val = groups[1]
            let quote = String(val.prefix(1))
            let inner = val.dropFirst().dropLast()
            return groups[0] + quote + String(inner.prefix(40)) + "…" + quote
        }
        text = trimMatches(in: text, pattern: ">([^<]{80,})<") { full, groups in
            guard groups.count == 1 else { return full }
            return ">" + String(groups[0].prefix(72)).trimmingCharacters(in: .whitespaces) + "…<"
        }
        guard text.count > limit else { return text }
        return String(text.prefix(max(limit - 1, 0))) + "…"
    }

    private static func trimMatches(in source: String, pattern: String, transform: (String, [String]) -> String) -> String {
        guard let regex = try? NSRegularExpression(pattern: pattern) else { return source }
        let ns = source as NSString
        let matches = regex.matches(in: source, range: NSRange(location: 0, length: ns.length))
        guard !matches.isEmpty else { return source }
        var out = ""
        var cursor = 0
        for match in matches {
            if match.range.location > cursor {
                out += ns.substring(with: NSRange(location: cursor, length: match.range.location - cursor))
            }
            let full = ns.substring(with: match.range)
            var groups: [String] = []
            for idx in 1..<match.numberOfRanges {
                let r = match.range(at: idx)
                groups.append(r.location == NSNotFound ? "" : ns.substring(with: r))
            }
            out += transform(full, groups)
            cursor = match.range.location + match.range.length
        }
        if cursor < ns.length {
            out += ns.substring(from: cursor)
        }
        return out
    }

    /// Scales both PNGs to 64×64 grayscale and compares their mean pixel difference and relative size.
    static func compareImages(_ first: Data, _ second: Data) -> ImageComparison? {
        guard let cgA = NSBitmapImageRep(data: first)?.cgImage,
              let cgB = NSBitmapImageRep(data: second)?.cgImage,
              cgA.width > 0, cgA.height > 0, cgB.width > 0, cgB.height > 0 else { return nil }
        let dw = abs(Double(cgA.width - cgB.width)) / Double(max(cgA.width, cgB.width))
        let dh = abs(Double(cgA.height - cgB.height)) / Double(max(cgA.height, cgB.height))
        let sizeDiff = max(dw, dh)
        let sizeChanged = (abs(cgA.width - cgB.width) > 4 && dw > sizeDiffThreshold)
            || (abs(cgA.height - cgB.height) > 4 && dh > sizeDiffThreshold)
        guard let grayA = grayscaleBytes(cgA, size: 64),
              let grayB = grayscaleBytes(cgB, size: 64) else { return nil }
        var total = 0
        for i in 0..<grayA.count {
            total += abs(Int(grayA[i]) - Int(grayB[i]))
        }
        let meanDiff = Double(total) / (Double(grayA.count) * 255.0)
        let roundedDiff = (meanDiff * 10_000).rounded() / 10_000
        let roundedSize = (sizeDiff * 10_000).rounded() / 10_000
        return ImageComparison(same: !sizeChanged && meanDiff < diffThreshold, diff: roundedDiff, sizeDiff: roundedSize)
    }

    private static func grayscaleBytes(_ image: CGImage, size: Int) -> [UInt8]? {
        var bytes = [UInt8](repeating: 0, count: size * size)
        let space = CGColorSpaceCreateDeviceGray()
        let ok = bytes.withUnsafeMutableBytes { buf -> Bool in
            guard let base = buf.baseAddress,
                  let ctx = CGContext(data: base, width: size, height: size, bitsPerComponent: 8,
                                      bytesPerRow: size, space: space, bitmapInfo: CGImageAlphaInfo.none.rawValue) else {
                return false
            }
            ctx.interpolationQuality = .medium
            ctx.setFillColor(gray: 0, alpha: 1)
            ctx.fill(CGRect(x: 0, y: 0, width: size, height: size))
            ctx.draw(image, in: CGRect(x: 0, y: 0, width: size, height: size))
            return true
        }
        return ok ? bytes : nil
    }

    func save(_ note: Note) {
        guard note.valid else { return }
        let pick = pendingPick?.noteID == note.id ? pendingPick : nil
        notes.append(note)
        let cropName = captureCrop(for: note, pick: pick)
        if let pick {
            recordTrace(note: note.id, step: "draw",
                        input: DrawIn(viewBox: pick.viewBox, zoom: pick.zoom, scrollX: pick.scrollX, scrollY: pick.scrollY),
                        output: DrawOut(pageBox: pick.pageBox))
            recordTrace(note: note.id, step: "read",
                        input: ReadIn(viewportBox: pick.viewportBox),
                        output: ReadOut(tag: pick.tag, classes: pick.classes, path: pick.path, snippet: pick.snippet,
                                        rect: pick.elementRect, seen: pick.seen, place: pick.place, crop: cropName))
        }
        recordTrace(note: note.id, step: "save",
                    input: SaveIn(keep: note.keep, text: note.text),
                    output: SaveOut(file: Self.file(for: page).lastPathComponent, count: notes.count))
        pendingPick = nil
        draft = nil
        write()
    }

    private func captureCrop(for note: Note, pick: Pick?) -> String? {
        guard let pick, let snapshot else { return nil }
        let fallback = NSRect(x: pick.viewBox.x, y: pick.viewBox.y, width: pick.viewBox.w, height: pick.viewBox.h)
        let rect = pick.elementViewRect ?? fallback
        guard rect.width > 0, rect.height > 0 else { return nil }
        let cropURL = Self.cropFile(for: page, note: note.id)
        let limit = Self.cropLimit
        snapshot(rect) { png in
            guard let png else { return }
            Self.writeRegularFile(png, to: cropURL, limit: limit)
        }
        return Self.traceFolder(for: page).lastPathComponent + "/" + cropURL.lastPathComponent
    }

    func remove(_ note: Note) {
        notes.removeAll { $0.id == note.id }
        write()
    }

    /// Called when the page finishes loading or reloading: redraws marks and verifies any pending sent batch.
    func pageLoaded() {
        redraw()
        verifyToken += 1
        let token = verifyToken
        Task { [weak self] in
            try? await Task.sleep(nanoseconds: 350_000_000)
            guard let self, self.verifyToken == token else { return }
            await self.verifyPending()
        }
    }

    /// Verifies the latest unchecked `<page>.notes.sent-N.json` batch once the page has changed since send.
    func verifyPending() async {
        let trace = readTraceState()
        guard let batch = latestUncheckedBatch(excluding: trace.verifiedBatches) else { return }
        if let sentHash = trace.sendHashByBatch[batch.url.lastPathComponent],
           let currentHash = Self.fileHash(page), sentHash == currentHash {
            return
        }
        let validNotes = batch.notes.filter(\.valid)
        guard !validNotes.isEmpty else { return }

        var keptSame = 0
        var keptChanged = 0
        var missingReceipts = 0

        for note in validNotes {
            let outcome = await verifyNote(note, batchName: batch.url.lastPathComponent)
            if note.keep {
                if outcome { keptSame += 1 } else { keptChanged += 1 }
            }
            let missing = recordMissingReceipts(for: note, batchName: batch.url.lastPathComponent,
                                                understood: trace.understood, redrawn: trace.redrawn)
            if missing { missingReceipts += 1 }
        }

        if let text = Self.verifySummary(keptSame: keptSame, keptChanged: keptChanged, missingReceipts: missingReceipts) {
            show(text, sticky: true)
        }
    }

    private func verifyNote(_ note: Note, batchName: String) async -> Bool {
        let expected = note.keep ? "same" : "changed"
        let found = await findElement(for: note)
        guard let found, found.rect.count == 4, found.innerWidth > 0 else {
            recordTrace(note: note.id, step: "verify",
                        input: VerifyIn(batch: batchName, expected: expected, matchedBy: nil),
                        output: VerifyOut(same: false, diff: nil, sizeDiff: nil, crop: nil))
            return false
        }
        let width = viewWidth()
        let scale = width > 0 ? width / found.innerWidth : 1
        let viewRect = NSRect(x: found.rect[0] * scale, y: found.rect[1] * scale,
                              width: found.rect[2] * scale, height: found.rect[3] * scale)
        var cropName: String?
        var redrawnData: Data?
        if let snapshot, viewRect.width > 0, viewRect.height > 0 {
            redrawnData = await withCheckedContinuation { cont in
                snapshot(viewRect) { cont.resume(returning: $0) }
            }
            if let png = redrawnData {
                let url = Self.cropFile(for: page, note: note.id, suffix: "redrawn")
                Self.writeRegularFile(png, to: url, limit: Self.cropLimit)
                cropName = Self.traceFolder(for: page).lastPathComponent + "/" + url.lastPathComponent
            }
        }
        let drawnData = BoundedFile.read(Self.cropFile(for: page, note: note.id, suffix: "drawn"), limit: Self.cropLimit)
        let cmp = (drawnData.flatMap { d in redrawnData.flatMap { r in Self.compareImages(d, r) } })
        let same = cmp?.same ?? false
        recordTrace(note: note.id, step: "verify",
                    input: VerifyIn(batch: batchName, expected: expected, matchedBy: found.matchedBy),
                    output: VerifyOut(same: same, diff: cmp?.diff, sizeDiff: cmp?.sizeDiff, crop: cropName))
        return same
    }

    private func findElement(for note: Note) async -> FindResult? {
        guard let evaluate else { return nil }
        let args = [note.path ?? "", note.seen ?? "", note.place ?? ""]
        guard let argData = try? JSONEncoder().encode(args),
              let argJSON = String(data: argData, encoding: .utf8) else { return nil }
        let js = "if(!window.__wexFind){" + Self.find + "}(function(a){return window.__wexFind(a[0],a[1],a[2])})(\(argJSON))"
        let raw: Any? = await withCheckedContinuation { cont in
            evaluate(js) { cont.resume(returning: $0) }
        }
        guard let json = raw as? String, let data = json.data(using: .utf8) else { return nil }
        return try? JSONDecoder().decode(FindResult.self, from: data)
    }

    private func recordMissingReceipts(for note: Note, batchName: String,
                                       understood: Set<String>, redrawn: Set<String>) -> Bool {
        let key = note.id.uuidString.lowercased()
        var missing = false
        if !understood.contains(key) {
            recordTrace(note: note.id, step: "receipt", input: ReceiptIn(batch: batchName), output: "missing understand")
            missing = true
        }
        if !redrawn.contains(key) {
            recordTrace(note: note.id, step: "receipt", input: ReceiptIn(batch: batchName), output: "missing redraw")
            missing = true
        }
        return missing
    }

    static func verifySummary(keptSame: Int, keptChanged: Int, missingReceipts: Int) -> String? {
        var keepPart: String?
        if keptSame > 0 && keptChanged > 0 {
            keepPart = "Checked: \(keptSame) kept \(keptSame == 1 ? "part" : "parts") the same, \(keptChanged) changed"
        } else if keptSame > 0 {
            keepPart = "Checked: \(keptSame) kept \(keptSame == 1 ? "part" : "parts") the same"
        } else if keptChanged > 0 {
            keepPart = "\(keptChanged) kept \(keptChanged == 1 ? "part" : "parts") changed"
        }
        let receiptPart = missingReceipts > 0
            ? "\(missingReceipts) \(missingReceipts == 1 ? "mark" : "marks") not acknowledged"
            : nil
        let parts = [keepPart, receiptPart].compactMap { $0 }
        if !parts.isEmpty { return parts.joined(separator: " · ") }
        return "Checked: all marks acknowledged"
    }

    private struct TraceState {
        var verifiedBatches: Set<String> = []
        var sendHashByBatch: [String: String] = [:]
        var understood: Set<String> = []
        var redrawn: Set<String> = []
    }

    private func readTraceState() -> TraceState {
        var state = TraceState()
        guard let data = BoundedFile.read(Self.traceFile(for: page), limit: Self.traceLimit),
              let text = String(data: data, encoding: .utf8) else { return state }
        for line in text.split(separator: "\n") {
            guard let obj = (try? JSONSerialization.jsonObject(with: Data(line.utf8))) as? [String: Any],
                  let step = obj["step"] as? String else { continue }
            let who = obj["who"] as? String
            if step == "verify", let input = obj["in"] as? [String: Any], let batch = input["batch"] as? String {
                state.verifiedBatches.insert(batch)
            } else if step == "send", let input = obj["in"] as? [String: Any],
                      let filePath = input["file"] as? String, let hash = input["pageHash"] as? String {
                state.sendHashByBatch[URL(fileURLWithPath: filePath).lastPathComponent] = hash
            } else if who == "agent", let noteID = obj["note"] as? String {
                let key = noteID.lowercased()
                if step == "understand" { state.understood.insert(key) }
                if step == "redraw" { state.redrawn.insert(key) }
            }
        }
        return state
    }

    private struct SentBatch {
        var index: Int
        var url: URL
        var notes: [Note]
    }

    private func latestUncheckedBatch(excluding verified: Set<String>) -> SentBatch? {
        let dir = page.deletingLastPathComponent()
        let prefix = page.deletingPathExtension().lastPathComponent + ".notes.sent-"
        guard let names = try? FileManager.default.contentsOfDirectory(atPath: dir.path) else { return nil }
        var candidates: [(Int, URL)] = []
        for name in names where name.hasPrefix(prefix) && name.hasSuffix(".json") && !verified.contains(name) {
            let mid = name.dropFirst(prefix.count).dropLast(5)
            if let num = Int(mid) {
                candidates.append((num, dir.appendingPathComponent(name)))
            }
        }
        candidates.sort { $0.0 > $1.0 }
        for (index, url) in candidates {
            if let data = BoundedFile.read(url, limit: 8 * 1024 * 1024),
               let decoded = try? JSONDecoder().decode([Note].self, from: data), !decoded.isEmpty {
                return SentBatch(index: index, url: url, notes: decoded)
            }
        }
        return nil
    }

    private static func fileHash(_ url: URL) -> String? {
        guard let data = BoundedFile.read(url, limit: 16 * 1024 * 1024) else { return nil }
        return SHA256.hash(data: data).prefix(8).map { String(format: "%02x", $0) }.joined()
    }

    func dismissSaid() {
        said = nil
        saidSticky = false
    }

    private func write() {
        let url = Self.file(for: page)
        guard (try? FileManager.default.destinationOfSymbolicLink(atPath: url.path)) == nil else { return }
        if let data = try? JSONEncoder().encode(notes) { try? data.write(to: url, options: .atomic) }
        redraw()
    }

    private func recordTrace<In: Encodable, Out: Encodable>(note: UUID?, step: String, input: In, output: Out) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.withoutEscapingSlashes]
        let line = TraceLine(at: Date().ISO8601Format(), note: note?.uuidString, step: step, who: "code",
                             input: input, output: output)
        guard var data = try? encoder.encode(line) else { return }
        data.append(0x0A)
        Self.appendLine(data, to: Self.traceFile(for: page), limit: Self.traceLimit)
    }

    private static func appendLine(_ data: Data, to url: URL, limit: Int) {
        let fd = open(url.path, O_WRONLY | O_CREAT | O_APPEND | O_CLOEXEC | O_NOFOLLOW, 0o644)
        guard fd >= 0 else { return }
        defer { close(fd) }
        var info = stat()
        guard fstat(fd, &info) == 0, info.st_mode & S_IFMT == S_IFREG,
              Int(info.st_size) + data.count <= limit else { return }
        writeAll(data, to: fd)
    }

    private static func writeRegularFile(_ data: Data, to url: URL, limit: Int) {
        guard data.count <= limit else { return }
        let dir = url.deletingLastPathComponent()
        var dirInfo = stat()
        if lstat(dir.path, &dirInfo) == 0 {
            guard dirInfo.st_mode & S_IFMT == S_IFDIR else { return }
        } else if mkdir(dir.path, 0o755) != 0 {
            return
        }
        let fd = open(url.path, O_WRONLY | O_CREAT | O_TRUNC | O_CLOEXEC | O_NOFOLLOW, 0o644)
        guard fd >= 0 else { return }
        defer { close(fd) }
        var info = stat()
        guard fstat(fd, &info) == 0, info.st_mode & S_IFMT == S_IFREG else { return }
        writeAll(data, to: fd)
    }

    private static func writeAll(_ data: Data, to fd: Int32) {
        data.withUnsafeBytes { raw in
            guard let base = raw.baseAddress else { return }
            var written = 0
            while written < raw.count {
                let n = Darwin.write(fd, base.advanced(by: written), raw.count - written)
                if n <= 0 {
                    if n < 0 && errno == EINTR { continue }
                    return
                }
                written += n
            }
        }
    }

    /// A name beside `file` that isn't taken: `<name>.<tag>-1.json`, `-2`, …
    private func spare(_ file: URL, _ tag: String) -> URL {
        let base = file.deletingPathExtension().path
        var index = 1
        while FileManager.default.fileExists(atPath: "\(base).\(tag)-\(index).json") { index += 1 }
        return URL(fileURLWithPath: "\(base).\(tag)-\(index).json")
    }

    /// Asks the terminal that made the page for another take: the same brief with no notes, else with
    /// them. The notes go with it, kept in a file of their own, and the page starts clean.
    func reshoot() {
        let sentNotes = notes
        var kept: URL?
        if !sentNotes.isEmpty {
            let file = Self.file(for: page)
            let sent = spare(file, "sent")
            if (try? FileManager.default.moveItem(at: file, to: sent)) != nil { kept = sent }
        }
        let text = Self.message(page: page, notes: sentNotes, file: kept)
        guard let name = send(text) else {
            if let kept { try? FileManager.default.moveItem(at: kept, to: Self.file(for: page)) }
            show("Its terminal is gone")
            return
        }
        let sendIn = SendIn(file: kept?.path, count: sentNotes.count, pageHash: Self.fileHash(page))
        let sendOut = SendOut(terminal: name, message: text)
        if sentNotes.isEmpty {
            recordTrace(note: nil, step: "send", input: sendIn, output: sendOut)
        } else {
            for note in sentNotes {
                recordTrace(note: note.id, step: "send", input: sendIn, output: sendOut)
            }
        }
        notes = []
        marking = false
        draft = nil
        redraw()
        show("Sent to \(name)")
    }

    private func show(_ text: String, sticky: Bool = false) {
        said = text
        saidSticky = sticky
        guard !sticky else { return }
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            MainActor.assumeIsolated { if self?.said == text && self?.saidSticky == false { self?.said = nil } }
        }
    }

    /// One line, as it's typed into the terminal.
    static func message(page: URL, notes: [Note], file: URL?) -> String {
        let readme = "~/.claude/skills/artifact-templates/templates/ui-design/README.md"
        let head = "Reshoot the UI design \(page.path) (its template: \(readme), \"Reshoot\")."
        guard !notes.isEmpty, let file else {
            return head + " No notes: the same brief, a completely fresh take."
        }
        let trace = traceFile(for: page).path
        let marks = notes.filter(\.valid).enumerated().map { index, note in
            let words = note.seen.map { $0.split(whereSeparator: \.isWhitespace).prefix(24).joined(separator: " ") }
            let pathPart = note.path.flatMap { $0.isEmpty ? nil : ", element \"\($0)\"" } ?? ""
            let htmlPart = note.snippet.flatMap { raw -> String? in
                let clean = raw.replacingOccurrences(of: "\n", with: " ").replacingOccurrences(of: "`", with: "'")
                return clean.isEmpty ? nil : ", html `\(clean)`"
            } ?? ""
            let showing = (note.place.map { ", on \"\($0)\"" } ?? "")
                + pathPart + htmlPart
                + (words.flatMap { $0.isEmpty ? nil : ", showing \"\($0)\"" } ?? "")
            return "\(note.keep ? "keep" : "change") #\(index + 1) (id \(note.id.uuidString), box at \(Int(note.x)),\(Int(note.y)), "
                + "\(Int(note.w))×\(Int(note.h)) px\(showing)): \(note.text.replacingOccurrences(of: "\n", with: " "))"
        }
        let receipt = " Before redrawing, append one JSON line per mark to \(trace): "
            + "{\"step\":\"understand\",\"who\":\"agent\",\"note\":\"<id>\",\"out\":\"which element in your HTML you took the mark to be, and what you will do\"}."
            + " Once you write the new round, append one more line per mark: "
            + "{\"step\":\"redraw\",\"who\":\"agent\",\"note\":\"<id>\",\"out\":\"the new file\"}."
        return head + " The owner's notes (also in \(file.path); trace in \(trace)): " + marks.joined(separator: "; ")
            + ". Keep what's marked keep, change what's marked change, and leave the rest as it is." + receipt
    }

    /// The script that draws the notes on the page: a numbered box each, green to keep, amber to change.
    var script: String {
        let json = (try? JSONEncoder().encode(notes)).flatMap { String(data: $0, encoding: .utf8) } ?? "[]"
        return Self.under + """
            (function(n){var o=document.getElementById('__wexMarks');if(o)o.remove();
            if(window.__wexMarksTick){clearInterval(window.__wexMarksTick);window.__wexMarksTick=null}
            (window.__wexMarksStop||[]).forEach(function(f){f()});window.__wexMarksStop=[];if(!n.length)return;
            var c=document.createElement('div');c.id='__wexMarks';
            c.style.cssText='position:absolute;left:0;top:0;width:0;height:0;z-index:2147483647;pointer-events:none';
            n.forEach(function(m,i){var col=m.keep?'#3FB27F':'#E0A93B';var b=document.createElement('div');
            b.style.cssText='position:absolute;box-sizing:border-box;border-radius:6px;left:'+m.x+'px;top:'+m.y+'px;width:'+m.w+'px;height:'+m.h+'px;border:2px solid '+col+';background:'+col+'1f';
            var t=document.createElement('div');t.textContent=i+1;
            t.style.cssText='position:absolute;left:-10px;top:-10px;width:20px;height:20px;border-radius:10px;display:grid;place-items:center;font:600 11px -apple-system,sans-serif;color:#111;background:'+col;
            b.appendChild(t);c.appendChild(b)});document.body.appendChild(c);
            var words=function(t){return (t||'').toLowerCase().split(/[^a-z0-9]+/).filter(function(x){return x.length>2})};
            var share=function(a,b,part){var s=words(a);if(!s.length)return true;var now=words(b);
            return s.filter(function(x){return now.indexOf(x)>=0}).length>=s.length*part};
            var same=function(a,b){return share(a,b,0.5)};
            var check=function(){[].forEach.call(c.children,function(b,i){var m=n[i];if(m.seen==null)return;
            var x=m.x-scrollX,y=m.y-scrollY,here=m.place==null||share(m.place,window.__wexWhere(x,y,m.w,m.h),0.7);
            b.style.display=here&&same(m.seen,window.__wexUnder(x,y,m.w,m.h))?'':'none'})};
            var q=false,docs=[];var soon=function(){if(q)return;q=true;setTimeout(function(){q=false;check()},30)};
            var watch=function(d){if(docs.indexOf(d)>=0)return;docs.push(d);
            var o=new MutationObserver(function(rs){if(rs.some(function(r){return !c.contains(r.target)}))soon()});
            o.observe(d.documentElement,{subtree:true,childList:true,attributes:true,characterData:true});
            var evs=['click','keyup','scroll','transitionend','animationend'];evs.forEach(function(e){d.addEventListener(e,soon,true)});
            window.__wexMarksStop.push(function(){o.disconnect();evs.forEach(function(e){d.removeEventListener(e,soon,true)})})};
            var frames=function(d){[].forEach.call(d.querySelectorAll('iframe'),function(f){try{var x=f.contentDocument;
            if(x&&x.documentElement){watch(x);frames(x)}}catch(e){}})};
            var tick=function(){frames(document);check()};
            watch(document);tick();window.__wexMarksTick=setInterval(tick,400)})(\(json));
            """
    }
}

/// Over the page while marking: a drag draws a box, and letting go asks for its note.
final class WexMarkLayer: NSView {
    private struct ReadPayload: Decodable {
        struct Info: Decodable {
            var tag: String
            var classes: [String]
            var path: String
            var html: String?
            var rect: [Double]
            var seen: String
        }
        var scrollX: Double
        var scrollY: Double
        var innerWidth: Double
        var info: Info?
        var place: String
    }

    weak var web: WKWebView? { didSet { wireWeb() } }
    var notes: WexDesignNotes? { didSet { wireWeb() } }
    private var start: NSPoint?
    private var box: NSRect? { didSet { needsDisplay = true } }
    private var picked: NSRect? { didSet { needsDisplay = true } }
    private var pickTask: DispatchWorkItem?
    private var lastPick: CFAbsoluteTime = 0
    private var pickToken = 0

    /// The design bar over the layer, in its coordinates: the pointer stays an arrow there.
    var bar: NSRect = .zero {
        didSet { if bar != oldValue { window?.invalidateCursorRects(for: self) } }
    }

    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

    private func wireWeb() {
        guard let notes else { return }
        notes.viewWidth = { [weak web] in Double(web?.bounds.width ?? 0) }
        notes.evaluate = { [weak web] js, done in
            guard let web else { return done(nil) }
            web.evaluateJavaScript(js) { value, _ in
                MainActor.assumeIsolated { done(value) }
            }
        }
        notes.snapshot = { [weak web] rect, done in
            guard let web else { return done(nil) }
            let clipped = rect.intersection(web.bounds)
            guard clipped.width > 0, clipped.height > 0 else { return done(nil) }
            let config = WKSnapshotConfiguration()
            config.rect = clipped
            web.takeSnapshot(with: config) { image, _ in
                guard let tiff = image?.tiffRepresentation,
                      let rep = NSBitmapImageRep(data: tiff),
                      let png = rep.representation(using: .png, properties: [:]) else {
                    done(nil)
                    return
                }
                done(png)
            }
        }
    }

    /// The crosshair while a box can be dragged: not while its note is being written, nor over the bar.
    override func resetCursorRects() {
        guard notes?.draft == nil else { return }
        let cut = bar.intersection(bounds)
        guard !cut.isEmpty else { return addCursorRect(bounds, cursor: .crosshair) }
        for rect in [NSRect(x: 0, y: 0, width: bounds.width, height: cut.minY),
                     NSRect(x: 0, y: cut.maxY, width: bounds.width, height: bounds.height - cut.maxY),
                     NSRect(x: 0, y: cut.minY, width: cut.minX, height: cut.height),
                     NSRect(x: cut.maxX, y: cut.minY, width: bounds.width - cut.maxX, height: cut.height)]
        where rect.width > 0 && rect.height > 0 {
            addCursorRect(rect, cursor: .crosshair)
        }
    }

    override func mouseDown(with event: NSEvent) {
        pickTask?.cancel()
        pickTask = nil
        pickToken += 1
        start = convert(event.locationInWindow, from: nil)
        box = nil
        picked = nil
    }

    override func mouseDragged(with event: NSEvent) {
        guard let start else { return }
        let now = convert(event.locationInWindow, from: nil)
        let current = NSRect(x: min(start.x, now.x), y: min(start.y, now.y), width: abs(now.x - start.x), height: abs(now.y - start.y))
        box = current
        guard current.width > 8, current.height > 8 else {
            pickTask?.cancel()
            pickTask = nil
            picked = nil
            return
        }
        schedulePick(for: current)
    }

    private func schedulePick(for rect: NSRect) {
        let elapsed = CFAbsoluteTimeGetCurrent() - lastPick
        pickTask?.cancel()
        if elapsed >= 0.08 {
            pickTask = nil
            probePick(for: rect)
        } else {
            let work = DispatchWorkItem { [weak self] in
                MainActor.assumeIsolated {
                    guard let self, let box = self.box, box.width > 8, box.height > 8 else { return }
                    self.pickTask = nil
                    self.probePick(for: box)
                }
            }
            pickTask = work
            DispatchQueue.main.asyncAfter(deadline: .now() + (0.08 - elapsed), execute: work)
        }
    }

    private func probePick(for rect: NSRect) {
        guard let web, web.bounds.width > 0 else { return }
        lastPick = CFAbsoluteTimeGetCurrent()
        let view = web.bounds.width
        let token = pickToken
        let js = "if(!window.__wexPickRect){" + WexDesignNotes.under + "}" + """
            (function(){var s=innerWidth/\(view);
            var r=window.__wexPickRect(\(rect.minX)*s,\(rect.minY)*s,\(rect.width)*s,\(rect.height)*s);
            return r?[innerWidth,r[0],r[1],r[2],r[3]]:null})()
            """
        web.evaluateJavaScript(js) { [weak self] value, _ in
            MainActor.assumeIsolated {
                guard let self, self.pickToken == token, self.box != nil else { return }
                guard let nums = value as? [Double], nums.count == 5, nums[0] > 0 else {
                    self.picked = nil
                    return
                }
                let scale = view / nums[0]
                let outline = NSRect(x: nums[1] * scale, y: nums[2] * scale, width: nums[3] * scale, height: nums[4] * scale)
                let finite = [outline.minX, outline.minY, outline.width, outline.height].allSatisfy(\.isFinite)
                self.picked = finite && outline.width > 0 && outline.height > 0 ? outline : nil
            }
        }
    }

    override func mouseUp(with event: NSEvent) {
        start = nil
        pickTask?.cancel()
        pickTask = nil
        pickToken += 1
        let token = pickToken
        guard let box, box.width > 8, box.height > 8, let web, web.bounds.width > 0 else {
            self.box = nil
            self.picked = nil
            return
        }
        let view = web.bounds.width
        let js = WexDesignNotes.under + """
            (function(){var s=innerWidth/\(view),a=[\(box.minX)*s,\(box.minY)*s,\(box.width)*s,\(box.height)*s];
            return JSON.stringify({scrollX:scrollX,scrollY:scrollY,innerWidth:innerWidth,
            info:window.__wexPickInfo.apply(null,a),place:window.__wexWhere.apply(null,a)})})()
            """
        web.evaluateJavaScript(js) { [weak self] value, _ in
            MainActor.assumeIsolated {
                guard let self, self.pickToken == token,
                      let json = value as? String, let data = json.data(using: .utf8),
                      let read = try? JSONDecoder().decode(ReadPayload.self, from: data),
                      read.innerWidth > 0 else { return }
                let scale = view / read.innerWidth
                let viewportBox = WexDesignNotes.Rect(x: box.minX / scale, y: box.minY / scale,
                                                      w: box.width / scale, h: box.height / scale)
                let pageBox = WexDesignNotes.Rect(x: viewportBox.x + read.scrollX, y: viewportBox.y + read.scrollY,
                                                  w: viewportBox.w, h: viewportBox.h)
                var elementRect: WexDesignNotes.Rect?
                var elementViewRect: NSRect?
                if let r = read.info?.rect, r.count == 4, r.allSatisfy(\.isFinite), r[2] > 0, r[3] > 0 {
                    elementRect = WexDesignNotes.Rect(x: r[0], y: r[1], w: r[2], h: r[3])
                    let viewRect = NSRect(x: r[0] * scale, y: r[1] * scale, width: r[2] * scale, height: r[3] * scale)
                    elementViewRect = viewRect
                    self.picked = viewRect
                } else {
                    self.picked = nil
                }
                let seen = read.info?.seen ?? ""
                let place = read.place.isEmpty ? nil : read.place
                let path = read.info?.path ?? ""
                let snippet = WexDesignNotes.snippet(from: read.info?.html ?? "")
                NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
                let draft = WexDesignNotes.Note(x: pageBox.x, y: pageBox.y, w: pageBox.w, h: pageBox.h,
                                                text: "", keep: false, seen: seen, place: place,
                                                path: path.isEmpty ? nil : path,
                                                snippet: snippet.isEmpty ? nil : snippet)
                guard draft.valid else { return }
                let viewBox = WexDesignNotes.Rect(x: box.minX, y: box.minY, w: box.width, h: box.height)
                self.notes?.pendingPick = WexDesignNotes.Pick(
                    noteID: draft.id, viewBox: viewBox, pageBox: pageBox, viewportBox: viewportBox,
                    zoom: scale, scrollX: read.scrollX, scrollY: read.scrollY,
                    tag: read.info?.tag ?? "", classes: read.info?.classes ?? [], path: path, snippet: snippet,
                    elementRect: elementRect, elementViewRect: elementViewRect, seen: seen, place: place
                )
                self.notes?.draft = draft
            }
        }
    }

    /// The box just dragged stays drawn until its note is saved or dropped.
    func clear() {
        pickTask?.cancel()
        pickTask = nil
        pickToken += 1
        box = nil
        picked = nil
    }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.black.withAlphaComponent(0.12).setFill()
        bounds.fill()
        if let picked {
            let outline = NSBezierPath(roundedRect: picked, xRadius: 4, yRadius: 4)
            NSColor(losttyHex: 0x64A5F6).withAlphaComponent(0.08).setFill()
            outline.fill()
            NSColor(losttyHex: 0x64A5F6).setStroke()
            outline.lineWidth = 1.5
            outline.stroke()
        }
        guard let box else { return }
        let path = NSBezierPath(roundedRect: box, xRadius: 6, yRadius: 6)
        NSColor(losttyHex: 0xE0A93B).withAlphaComponent(0.14).setFill()
        path.fill()
        NSColor(losttyHex: 0xE0A93B).setStroke()
        path.lineWidth = 2
        path.setLineDash([6, 4], count: 2, phase: 0)
        path.stroke()
    }
}

/// A UI design page's two buttons, at its bottom right: Mark, to drag a box over a part and note what
/// to keep or change, and Reshoot, for another take with those notes. Marking, it turns into the note.
struct WexDesignBar: View {
    @ObservedObject var notes: WexDesignNotes
    @State private var text = ""
    @State private var keep = false
    @State private var listing = false
    @FocusState private var typing: Bool

    var body: some View {
        VStack(alignment: .trailing, spacing: 8) {
            if notes.draft != nil { editor.transition(.opacity.combined(with: .move(edge: .bottom))) }
            HStack(spacing: 6) {
                if let said = notes.said {
                    Button {
                        notes.dismissSaid()
                    } label: {
                        Text(said).font(.system(size: 11.5)).foregroundStyle(WexTheme.textSecondary)
                            .padding(.horizontal, 8).frame(height: 26).contentShape(Capsule())
                    }
                    .buttonStyle(WexDesignPress())
                    .backport.pointerStyle(.link)
                    .help("Click to dismiss")
                    .transition(.opacity)
                }
                if !notes.notes.isEmpty {
                    WexDesignButton(symbol: "list.bullet", title: "\(notes.notes.count)", help: "The notes on this design") {
                        listing.toggle()
                    }
                    .popover(isPresented: $listing, arrowEdge: .top) { list }
                }
                WexDesignButton(symbol: "rectangle.dashed", title: notes.marking ? "Done" : "Mark", on: notes.marking,
                                help: "Drag a box over a part of the design and note what to keep or change") {
                    notes.marking.toggle()
                    if !notes.marking { notes.draft = nil }
                }
                WexDesignButton(symbol: "arrow.triangle.2.circlepath",
                                title: notes.notes.isEmpty ? "Reshoot" : "Reshoot with \(notes.notes.count)",
                                help: notes.notes.isEmpty ? "Ask for a fresh take on the same brief"
                                    : "Ask for another take that keeps and changes what the notes say") {
                    notes.reshoot()
                }
            }
            .padding(5)
            .background(Capsule().fill(Color(losttyHex: 0x17151B).opacity(0.96)))
            .overlay(Capsule().strokeBorder(WexTheme.hairline, lineWidth: 1))
            .shadow(color: .black.opacity(0.45), radius: 14, y: 6)
        }
        .animation(.easeOut(duration: 0.16), value: notes.draft)
        .animation(.easeOut(duration: 0.16), value: notes.said)
        .padding(14)
    }

    private var editor: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Note \(notes.notes.count + 1)").font(.system(size: 11, weight: .semibold)).foregroundStyle(WexTheme.textSecondary)
            TextField("What to keep or change here", text: $text, axis: .vertical)
                .textFieldStyle(.plain).font(.system(size: 12.5)).lineLimit(2...5)
                .padding(8).background(RoundedRectangle(cornerRadius: 7).fill(Color(losttyHex: 0x0E0C11)))
                .focused($typing)
                .onSubmit(save)
                .backport.onKeyPress(.return) { _ in save(); return .handled }
            HStack(spacing: 6) {
                WexDesignChoice(title: "Keep", color: Color(losttyHex: 0x3FB27F), on: keep) { keep = true }
                WexDesignChoice(title: "Change", color: Color(losttyHex: 0xE0A93B), on: !keep) { keep = false }
                Spacer()
                WexDesignButton(symbol: "xmark", title: "", help: "Drop this box") { close() }
                WexDesignButton(symbol: "checkmark", title: "Save", on: true, help: "Save the note (Return)") { save() }
            }
        }
        .padding(12)
        .frame(width: 320)
        .background(RoundedRectangle(cornerRadius: 12).fill(Color(losttyHex: 0x17151B).opacity(0.97)))
        .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(WexTheme.hairline, lineWidth: 1))
        .shadow(color: .black.opacity(0.45), radius: 14, y: 6)
        .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) { typing = true } }
        .onExitCommand(perform: close)
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: 6) {
            ForEach(Array(notes.notes.enumerated()), id: \.element.id) { index, note in
                HStack(alignment: .top, spacing: 8) {
                    Text("\(index + 1)").font(.system(size: 10.5, weight: .bold)).foregroundStyle(.black)
                        .frame(width: 18, height: 18)
                        .background(Circle().fill(note.keep ? Color(losttyHex: 0x3FB27F) : Color(losttyHex: 0xE0A93B)))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(note.keep ? "Keep" : "Change").font(.system(size: 10.5, weight: .semibold))
                            .foregroundStyle(WexTheme.textSecondary)
                        Text(note.text).font(.system(size: 12)).fixedSize(horizontal: false, vertical: true)
                    }
                    Spacer(minLength: 8)
                    WexDesignButton(symbol: "trash", title: "", help: "Remove this note") { notes.remove(note) }
                }
            }
        }
        .padding(12)
        .frame(width: 300)
    }

    private func save() {
        guard var note = notes.draft else { return }
        // Keep or Change alone is a note too.
        let words = text.trimmingCharacters(in: .whitespacesAndNewlines)
        note.text = words.isEmpty ? (keep ? "Keep this exactly as it is" : "Rework this part, your call how") : words
        note.keep = keep
        notes.save(note)
        NSHapticFeedbackManager.defaultPerformer.perform(.levelChange, performanceTime: .now)
        text = ""
        keep = false
    }

    private func close() {
        notes.draft = nil
        text = ""
    }
}

/// A button in the design bar: a soft tile under the pointer, pressed in, the pointing hand, a tap.
struct WexDesignButton: View {
    let symbol: String
    let title: String
    var on = false
    let help: String
    let action: () -> Void
    @State private var inside = false

    var body: some View {
        Button {
            NSHapticFeedbackManager.defaultPerformer.perform(.generic, performanceTime: .now)
            action()
        } label: {
            HStack(spacing: 5) {
                Image(systemName: symbol).font(.system(size: 11, weight: .semibold))
                if !title.isEmpty { Text(title).font(.system(size: 12, weight: .medium)) }
            }
            .foregroundStyle(on ? Color.black : inside ? WexTheme.textPrimary : WexTheme.textSecondary)
            .padding(.horizontal, title.isEmpty ? 7 : 10)
            .frame(height: 26)
            .background(Capsule().fill(on ? Color(losttyHex: 0xE0A93B) : inside ? Color.white.opacity(0.09) : .clear))
            .contentShape(Capsule())
        }
        .buttonStyle(WexDesignPress())
        .onHover { inside = $0 }
        .backport.pointerStyle(.link)
        .help(help)
        .accessibilityLabel(title.isEmpty ? help : title)
        .animation(.easeOut(duration: 0.12), value: inside)
        .animation(.easeOut(duration: 0.12), value: on)
    }
}

private struct WexDesignChoice: View {
    let title: String
    let color: Color
    let on: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Circle().fill(color).frame(width: 7, height: 7)
                Text(title).font(.system(size: 11.5, weight: .medium))
            }
            .foregroundStyle(on ? WexTheme.textPrimary : WexTheme.textSecondary)
            .padding(.horizontal, 9).frame(height: 24)
            .background(Capsule().fill(on ? color.opacity(0.22) : Color.white.opacity(0.05)))
            .overlay(Capsule().strokeBorder(on ? color.opacity(0.7) : .clear, lineWidth: 1))
            .contentShape(Capsule())
        }
        .buttonStyle(WexDesignPress())
        .backport.pointerStyle(.link)
        .animation(.easeOut(duration: 0.12), value: on)
    }
}

private struct WexDesignPress: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.scaleEffect(configuration.isPressed ? 0.95 : 1)
            .animation(.easeOut(duration: 0.08), value: configuration.isPressed)
    }
}
#endif
