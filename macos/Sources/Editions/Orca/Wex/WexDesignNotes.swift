#if os(macOS)
import AppKit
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

        var valid: Bool {
            [x, y, w, h].allSatisfy { $0.isFinite && Int(exactly: $0.rounded(.towardZero)) != nil }
        }
    }

    /// `__wexUnder(x, y, w, h)`: the words of the part of the page under a box (in the window's own
    /// pixels), looking inside frames the page draws its designs in. The smallest element that covers
    /// most of the box is the part. `__wexWhere(x, y, w, h)`: the screen it's on, each frame on the way
    /// down named by its title and the tabs, states and choices selected in it.
    static let under = """
        window.__wexUnder=function(x,y,w,h){var d=document,ox=0,oy=0,e=null;
        for(var depth=0;depth<6;depth++){var at=d.elementFromPoint(x+w/2-ox,y+h/2-oy);if(!at)break;e=at;
        if(at.tagName==='IFRAME'){try{var r=at.getBoundingClientRect();if(!at.contentDocument)break;ox+=r.left;oy+=r.top;d=at.contentDocument;continue}catch(_){break}}break}
        while(e&&e.parentElement){var b=e.getBoundingClientRect();if(b.width*b.height>=0.8*w*h)break;e=e.parentElement}
        return e?(e.innerText||e.textContent||'').replace(/\\s+/g,' ').trim().slice(0,240):''};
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

    let page: URL
    @Published private(set) var notes: [Note] = []
    /// Dragging boxes over the page.
    @Published var marking = false
    /// A box just dragged, waiting for its note.
    @Published var draft: Note?
    /// What Reshoot did, shown in the bar for a moment.
    @Published var said: String?
    /// Draws the notes on the page again.
    var redraw: () -> Void = {}
    /// Sends `text` to the terminal that made the page: its name, or nil when it's gone.
    var send: (String) -> String? = { _ in nil }

    init(page: URL) {
        self.page = page
        notes = BoundedFile.read(Self.file(for: page), limit: 8 * 1024 * 1024)
            .flatMap { try? JSONDecoder().decode([Note].self, from: $0) }?.filter(\.valid) ?? []
    }

    static func file(for page: URL) -> URL {
        page.deletingLastPathComponent().appendingPathComponent(page.deletingPathExtension().lastPathComponent + ".notes.json")
    }

    func save(_ note: Note) {
        guard note.valid else { return }
        notes.append(note)
        draft = nil
        write()
    }

    func remove(_ note: Note) {
        notes.removeAll { $0.id == note.id }
        write()
    }

    private func write() {
        let url = Self.file(for: page)
        guard (try? FileManager.default.destinationOfSymbolicLink(atPath: url.path)) == nil else { return }
        if let data = try? JSONEncoder().encode(notes) { try? data.write(to: url, options: .atomic) }
        redraw()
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
        var kept: URL?
        if !notes.isEmpty {
            let file = Self.file(for: page)
            let sent = spare(file, "sent")
            if (try? FileManager.default.moveItem(at: file, to: sent)) != nil { kept = sent }
        }
        let text = Self.message(page: page, notes: notes, file: kept)
        guard let name = send(text) else {
            if let kept { try? FileManager.default.moveItem(at: kept, to: Self.file(for: page)) }
            show("Its terminal is gone")
            return
        }
        notes = []
        marking = false
        draft = nil
        redraw()
        show("Sent to \(name)")
    }

    private func show(_ text: String) {
        said = text
        DispatchQueue.main.asyncAfter(deadline: .now() + 3) { [weak self] in
            MainActor.assumeIsolated { if self?.said == text { self?.said = nil } }
        }
    }

    /// One line, as it's typed into the terminal.
    static func message(page: URL, notes: [Note], file: URL?) -> String {
        let readme = "~/.claude/skills/artifact-templates/templates/ui-design/README.md"
        let head = "Reshoot the UI design \(page.path) (its template: \(readme), \"Reshoot\")."
        guard !notes.isEmpty, let file else {
            return head + " No notes: the same brief, a completely fresh take."
        }
        let marks = notes.filter(\.valid).enumerated().map { index, note in
            let words = note.seen.map { $0.split(whereSeparator: \.isWhitespace).prefix(24).joined(separator: " ") }
            let showing = (note.place.map { ", on \"\($0)\"" } ?? "")
                + (words.flatMap { $0.isEmpty ? nil : ", showing \"\($0)\"" } ?? "")
            return "\(note.keep ? "keep" : "change") #\(index + 1) (box at \(Int(note.x)),\(Int(note.y)), "
                + "\(Int(note.w))×\(Int(note.h)) px\(showing)): \(note.text.replacingOccurrences(of: "\n", with: " "))"
        }
        return head + " The owner's notes (also in \(file.path)): " + marks.joined(separator: "; ")
            + ". Keep what's marked keep, change what's marked change, and leave the rest as it is."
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
    weak var web: WKWebView?
    var notes: WexDesignNotes?
    private var start: NSPoint?
    private var box: NSRect? { didSet { needsDisplay = true } }

    /// The design bar over the layer, in its coordinates: the pointer stays an arrow there.
    var bar: NSRect = .zero {
        didSet { if bar != oldValue { window?.invalidateCursorRects(for: self) } }
    }

    override var isFlipped: Bool { true }
    override func acceptsFirstMouse(for event: NSEvent?) -> Bool { true }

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
        start = convert(event.locationInWindow, from: nil)
        box = nil
    }

    override func mouseDragged(with event: NSEvent) {
        guard let start else { return }
        let now = convert(event.locationInWindow, from: nil)
        box = NSRect(x: min(start.x, now.x), y: min(start.y, now.y), width: abs(now.x - start.x), height: abs(now.y - start.y))
    }

    override func mouseUp(with event: NSEvent) {
        start = nil
        guard let box, box.width > 8, box.height > 8, let web else {
            self.box = nil
            return
        }
        // From the view's points to the page's own pixels: its zoom, then where it's scrolled to.
        // Also the words under it, so the box hides when the design shows something else there.
        let view = web.bounds.width
        let js = WexDesignNotes.under + """
            (function(){var s=innerWidth/\(view),a=[\(box.minX)*s,\(box.minY)*s,\(box.width)*s,\(box.height)*s];
            return [scrollX,scrollY,innerWidth,window.__wexUnder.apply(null,a),window.__wexWhere.apply(null,a)]})()
            """
        web.evaluateJavaScript(js) { [weak self] value, _ in
            MainActor.assumeIsolated {
                guard let self, let parts = value as? [Any], parts.count == 5,
                      let scrollX = parts[0] as? Double, let scrollY = parts[1] as? Double,
                      let width = parts[2] as? Double, width > 0 else { return }
                let scale = view / width
                NSHapticFeedbackManager.defaultPerformer.perform(.alignment, performanceTime: .now)
                let draft = WexDesignNotes.Note(x: box.minX / scale + scrollX, y: box.minY / scale + scrollY,
                                                w: box.width / scale, h: box.height / scale, text: "", keep: false,
                                                seen: parts[3] as? String,
                                                place: (parts[4] as? String).flatMap { $0.isEmpty ? nil : $0 })
                if draft.valid { self.notes?.draft = draft }
            }
        }
    }

    /// The box just dragged stays drawn until its note is saved or dropped.
    func clear() { box = nil }

    override func draw(_ dirtyRect: NSRect) {
        NSColor.black.withAlphaComponent(0.12).setFill()
        bounds.fill()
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
                    Text(said).font(.system(size: 11.5)).foregroundStyle(WexTheme.textSecondary).padding(.horizontal, 6)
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
