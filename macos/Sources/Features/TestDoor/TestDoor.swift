import AppKit

/// How an agent tests a Debug Wex without taking the owner's focus. With
/// `WEX_TEST_DOOR` set to a path, the app never comes to the front by itself,
/// keeps drawing while other windows cover it, and takes input written to that
/// path (a FIFO), one command a line, which it feeds to its own window. The
/// owner's cursor, keyboard and front app never move. Release builds ignore it.
///
/// Commands; points are from the window's top-left, as a 1x screenshot of it:
///
///     move X Y            the pointer moves there (hover)
///     click X Y [right]   a click
///     down X Y | drag X Y | up X Y
///     scroll X Y DY       a scroll, DY lines (positive is up)
///     key SPEC            a key, such as `escape`, `return`, `cmd+k`, `shift+tab`, `a`
///     type TEXT           each character of TEXT as a key
///
/// Each command, done, appends `ok <command>` (or `error …`) to `<path>.out`.
enum TestDoor {
    #if DEBUG
    static let path: String? = ProcessInfo.processInfo.environment["WEX_TEST_DOOR"].flatMap { $0.isEmpty ? nil : $0 }
    #else
    static let path: String? = nil
    #endif

    static var isOpen: Bool { path != nil }

    /// Whether `window` counts as on screen: always while the door is open,
    /// as the owner's windows cover a test copy.
    static func showing(_ window: NSWindow?) -> Bool {
        guard let window, window.isVisible else { return false }
        return isOpen || window.occlusionState.contains(.visible)
    }

    private static var pending = ""
    private static var reader: FileHandle?

    /// Starts reading the door's commands, when it is open.
    static func start() {
        guard let path else { return }
        actAsActive()
        keepBehind()
        if access(path, F_OK) != 0 { mkfifo(path, 0o600) }
        // Read and write, so the FIFO never ends when a writer closes it.
        let fd = open(path, O_RDWR)
        guard fd >= 0 else { return }
        let handle = FileHandle(fileDescriptor: fd, closeOnDealloc: true)
        handle.readabilityHandler = { handle in
            let text = String(decoding: handle.availableData, as: UTF8.self)
            DispatchQueue.main.async { take(text) }
        }
        reader = handle
    }

    /// AppKit drops a click, and skips hover, in an app that isn't active:
    /// behind the door the app counts as active while it stays behind.
    private static func actAsActive() {
        guard let method = class_getInstanceMethod(NSApplication.self, #selector(getter: NSApplication.isActive)) else { return }
        let always: @convention(block) (AnyObject) -> Bool = { _ in true }
        method_setImplementation(method, imp_implementationWithBlock(always))
    }

    /// A window brought to the front goes just above the app's own front
    /// window instead, or under the front window of the owner's app: an
    /// app that counts as active would otherwise come over theirs.
    private static func keepBehind() {
        let selector = #selector(NSWindow.order(_:relativeTo:))
        guard let method = class_getInstanceMethod(NSWindow.self, selector) else { return }
        typealias Order = @convention(c) (NSWindow, Selector, Int, Int) -> Void
        let original = unsafeBitCast(method_getImplementation(method), to: Order.self)
        let guarded: @convention(block) (NSWindow, Int, Int) -> Void = { window, place, other in
            if place == NSWindow.OrderingMode.above.rawValue, other == 0, let (mode, number) = behind(window) {
                original(window, selector, mode.rawValue, number)
            } else {
                original(window, selector, place, other)
            }
        }
        method_setImplementation(method, imp_implementationWithBlock(guarded))
    }

    /// Where `window` goes instead of the very front: above the app's own
    /// front window at its level, else below the front window of another app.
    private static func behind(_ window: NSWindow) -> (NSWindow.OrderingMode, Int)? {
        guard let list = CGWindowListCopyWindowInfo(.optionOnScreenOnly, kCGNullWindowID) as? [[String: Any]] else { return nil }
        let me = Int(ProcessInfo.processInfo.processIdentifier), level = window.level.rawValue
        let same = list.filter { ($0[kCGWindowLayer as String] as? Int) == level }
        func number(_ entry: [String: Any]) -> Int { entry[kCGWindowNumber as String] as? Int ?? 0 }
        func pid(_ entry: [String: Any]) -> Int { entry[kCGWindowOwnerPID as String] as? Int ?? 0 }
        if let mine = same.first(where: { pid($0) == me && number($0) != window.windowNumber }) {
            return (.above, number(mine))
        }
        return same.first { pid($0) != me }.map { (.below, number($0)) }
    }

    private static func take(_ text: String) {
        pending += text
        while let end = pending.firstIndex(of: "\n") {
            let line = String(pending[..<end]).trimmingCharacters(in: .whitespaces)
            pending = String(pending[pending.index(after: end)...])
            guard !line.isEmpty else { continue }
            answer(run(line).map { "error \($0): \(line)" } ?? "ok \(line)")
        }
    }

    private static func answer(_ line: String) {
        guard let path, let data = (line + "\n").data(using: .utf8) else { return }
        let out = path + ".out"
        if let handle = FileHandle(forWritingAtPath: out) {
            handle.seekToEndOfFile()
            handle.write(data)
            try? handle.close()
        } else {
            FileManager.default.createFile(atPath: out, contents: data)
        }
    }

    /// The window commands go to: the largest one showing.
    private static var window: NSWindow? {
        NSApp.windows
            .filter { $0.isVisible && $0.level == .normal }
            .max { $0.frame.width * $0.frame.height < $1.frame.width * $1.frame.height }
    }

    /// Runs one command; the reason it couldn't, or nil.
    private static func run(_ line: String) -> String? {
        let words = line.split(separator: " ", maxSplits: 1).map(String.init)
        let verb = words[0], rest = words.count > 1 ? words[1] : ""
        let args = rest.split(separator: " ").map(String.init)
        guard let window else { return "no window" }
        let number = { (i: Int) in args.count > i ? Double(args[i]) : nil }
        func point() -> NSPoint? {
            guard let x = number(0), let y = number(1) else { return nil }
            return NSPoint(x: x, y: window.frame.height - y)
        }
        switch verb {
        case "move":
            guard let p = point() else { return "needs X Y" }
            post(.mouseMoved, at: p, in: window)
        case "click":
            guard let p = point() else { return "needs X Y" }
            let right = args.count > 2 && args[2] == "right"
            post(right ? .rightMouseDown : .leftMouseDown, at: p, in: window)
            post(right ? .rightMouseUp : .leftMouseUp, at: p, in: window)
        case "down", "drag", "up":
            guard let p = point() else { return "needs X Y" }
            post(verb == "down" ? .leftMouseDown : verb == "up" ? .leftMouseUp : .leftMouseDragged, at: p, in: window)
        case "scroll":
            guard let p = point(), let dy = number(2) else { return "needs X Y DY" }
            scroll(dy, at: p, in: window)
        case "key":
            guard let key = Key(rest) else { return "unknown key" }
            press(key, in: window)
        case "type":
            for character in rest {
                guard let key = Key(String(character)) else { return "can't type \(character)" }
                press(key, in: window)
            }
        default:
            return "unknown command"
        }
        return nil
    }

    private static var eventNumber = 0

    /// Into the app's own queue, so a control that tracks the mouse in a
    /// loop of its own reads the rest from there.
    private static func post(_ type: NSEvent.EventType, at point: NSPoint, in window: NSWindow) {
        eventNumber += 1
        guard let event = NSEvent.mouseEvent(
            with: type, location: point, modifierFlags: [], timestamp: ProcessInfo.processInfo.systemUptime,
            windowNumber: window.windowNumber, context: nil, eventNumber: eventNumber, clickCount: 1,
            pressure: type == .leftMouseUp || type == .rightMouseUp || type == .mouseMoved ? 0 : 1) else { return }
        NSApp.postEvent(event, atStart: false)
    }

    private static func scroll(_ lines: Double, at point: NSPoint, in window: NSWindow) {
        let screen = window.convertPoint(toScreen: point)
        let height = NSScreen.screens.first?.frame.height ?? 0
        guard let cg = CGEvent(
            scrollWheelEvent2Source: nil, units: .line, wheelCount: 1, wheel1: Int32(lines), wheel2: 0, wheel3: 0) else { return }
        cg.location = CGPoint(x: screen.x, y: height - screen.y)
        guard let event = NSEvent(cgEvent: cg) else { return }
        NSApp.postEvent(event, atStart: false)
    }

    private static func press(_ key: Key, in window: NSWindow) {
        for type in [NSEvent.EventType.keyDown, .keyUp] {
            guard let event = NSEvent.keyEvent(
                with: type, location: .zero, modifierFlags: key.modifiers,
                timestamp: ProcessInfo.processInfo.systemUptime, windowNumber: window.windowNumber,
                context: nil, characters: key.characters, charactersIgnoringModifiers: key.bare,
                isARepeat: false, keyCode: key.code) else { continue }
            // A key equivalent (cmd+…) goes through the menus, as a real one does.
            if type == .keyDown, !key.modifiers.isDisjoint(with: [.command, .control]),
               NSApp.mainMenu?.performKeyEquivalent(with: event) == true { continue }
            window.sendEvent(event)
        }
    }

    /// A key as `key` names it: `cmd+shift+k`, `escape`, `a`.
    struct Key {
        var code: UInt16
        var bare: String
        var characters: String
        var modifiers: NSEvent.ModifierFlags

        init?(_ spec: String) {
            var parts = spec.count > 1 ? spec.split(separator: "+").map(String.init) : [spec]
            guard let name = parts.popLast() else { return nil }
            var flags: NSEvent.ModifierFlags = []
            for part in parts {
                switch part.lowercased() {
                case "cmd", "command": flags.insert(.command)
                case "shift": flags.insert(.shift)
                case "opt", "option", "alt": flags.insert(.option)
                case "ctrl", "control": flags.insert(.control)
                default: return nil
                }
            }
            let named: [String: (UInt16, String)] = [
                "escape": (53, "\u{1B}"), "return": (36, "\r"), "enter": (36, "\r"), "tab": (48, "\t"),
                "space": (49, " "), "delete": (51, "\u{7F}"), "left": (123, "\u{F702}"), "right": (124, "\u{F703}"),
                "down": (125, "\u{F701}"), "up": (126, "\u{F700}"),
            ]
            if let (code, text) = named[name.lowercased()] {
                self.init(code: code, bare: text, characters: text, modifiers: flags)
                return
            }
            guard name.count == 1, let character = name.first else { return nil }
            let lower = String(character).lowercased()
            guard let code = Self.codes[lower] ?? Self.shifted[String(character)].flatMap({ Self.codes[$0] }) else { return nil }
            if character.isUppercase || Self.shifted[String(character)] != nil { flags.insert(.shift) }
            let text = flags.contains(.control) || flags.contains(.command) ? lower : String(character)
            let bare = flags.contains(.shift) ? String(character).uppercased() : lower
            self.init(code: code, bare: bare, characters: text, modifiers: flags)
        }

        private init(code: UInt16, bare: String, characters: String, modifiers: NSEvent.ModifierFlags) {
            self.code = code
            self.bare = bare
            self.characters = characters
            self.modifiers = modifiers
        }

        /// ANSI key codes.
        private static let codes: [String: UInt16] = [
            "a": 0, "s": 1, "d": 2, "f": 3, "h": 4, "g": 5, "z": 6, "x": 7, "c": 8, "v": 9, "b": 11, "q": 12,
            "w": 13, "e": 14, "r": 15, "y": 16, "t": 17, "1": 18, "2": 19, "3": 20, "4": 21, "6": 22, "5": 23,
            "=": 24, "9": 25, "7": 26, "-": 27, "8": 28, "0": 29, "]": 30, "o": 31, "u": 32, "[": 33, "i": 34,
            "p": 35, "l": 37, "j": 38, "'": 39, "k": 40, ";": 41, "\\": 42, ",": 43, "/": 44, "n": 45, "m": 46,
            ".": 47, "`": 50, " ": 49,
        ]

        /// Shifted characters, by the key they're on.
        private static let shifted: [String: String] = [
            "!": "1", "@": "2", "#": "3", "$": "4", "%": "5", "^": "6", "&": "7", "*": "8", "(": "9", ")": "0",
            "_": "-", "+": "=", "{": "[", "}": "]", "|": "\\", ":": ";", "\"": "'", "<": ",", ">": ".", "?": "/",
            "~": "`",
        ]
    }
}
