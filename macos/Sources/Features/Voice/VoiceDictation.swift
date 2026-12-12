#if os(macOS)
import AppKit
import AVFoundation
import os

/// Backtick dictation for every agent: in a pane running Claude, Codex or
/// Gemini, the backtick key starts Lostty listening (Parakeet, on this
/// Mac) and captions across the bottom of the pane show the words as they
/// come (VoiceCaptions). When you stop talking the send bar fills
/// (VoiceWatch), and when it's full the words are typed into the agent and
/// sent. Backtick again sends at once, Escape
/// drops it, and typing in the pane holds the send. Elsewhere backtick is
/// just a backtick.
@MainActor
final class VoiceDictation {
    static let shared = VoiceDictation()
    static let key = "`"
    static let tick: TimeInterval = 0.3
    /// How often the sound wave moves.
    static let waveTick: TimeInterval = 0.05
    /// How long it listens to nothing before it gives up.
    static let giveUp: TimeInterval = 20
    /// The longest the captions stay up once you've sent.
    static let sendWait: TimeInterval = 2
    /// A second Escape this soon after the one that dropped a message goes
    /// nowhere: in Claude it would stop the turn.
    static let escapeAgain: TimeInterval = 0.6
    private static let loadingNote = "Getting voice ready… keep talking, your words will show up."
    private static let escape: UInt16 = 53
    private static let log = Logger(subsystem: "com.lawliang.lostty", category: "voice")

    /// The one dictation: the pane it types into.
    @MainActor
    private final class Take {
        let pane: UUID
        let recorder = VoiceRecorder()
        let captions = VoiceCaptions()
        var started = Date()
        var watch = VoiceWatch()
        var listening = false

        init(pane: UUID) { self.pane = pane }
    }

    private var take: Take?
    private var timer: Timer?
    private var waveTimer: Timer?
    private var dropped = Date.distantPast
    /// The models are loaded. Until then a dictation records and says so.
    private var ready = false
    private var loading: Task<Void, Never>?

    func start() {
        let isTesting = ProcessInfo.processInfo.environment["XCTestConfigurationFilePath"] != nil
        if !isTesting, VoiceEngine.isDownloaded { load() }
        _ = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            MainActor.assumeIsolated { VoiceDictation.shared.keyDown(event) }
        }
    }

    private func keyDown(_ event: NSEvent) -> NSEvent? {
        guard let view = NSApp.keyWindow?.firstResponder as? Ghostty.SurfaceView else { return event }
        let isKey = event.characters == Self.key && event.modifierFlags.isDisjoint(with: [.command, .control, .option])
        if let take, take.pane == view.id {
            if isKey {
                if !event.isARepeat { finish() }
                return nil
            }
            if event.keyCode == Self.escape {
                drop()
                dropped = Date()
                return nil
            }
            take.watch.typed(now: Date())
            return event
        }
        if event.keyCode == Self.escape, Date().timeIntervalSince(dropped) < Self.escapeAgain { return nil }
        guard isKey, PaneAgentModels.shared.agents[view.id] != nil else { return event }
        if !event.isARepeat {
            finish()
            begin(view)
        }
        return nil
    }

    private func load() {
        guard !ready, loading == nil else { return }
        loading = Task {
            do {
                try await VoiceEngine.shared.prepare()
                ready = true
            } catch {
                Self.log.error("voice: models didn't load: \(error.localizedDescription, privacy: .public)")
                end()?.captions.leave(saying: "Voice couldn't load. Press backtick to try again.", after: 4)
            }
            loading = nil
        }
    }

    private func begin(_ view: Ghostty.SurfaceView) {
        switch AVCaptureDevice.authorizationStatus(for: .audio) {
        case .authorized: break
        case .notDetermined:
            AVCaptureDevice.requestAccess(for: .audio) { granted in
                guard granted else { return }
                Task { @MainActor in VoiceDictation.shared.begin(view) }
            }
            return
        default:
            VoiceCaptions.flash("Allow Lostty the microphone in System Settings › Privacy", on: view)
            return
        }
        let take = Take(pane: view.id)
        do {
            try take.recorder.start()
        } catch {
            Self.log.error("voice: no mic: \(error.localizedDescription, privacy: .public)")
            VoiceCaptions.flash("Lostty can't hear the microphone", on: view)
            return
        }
        self.take = take
        load()
        take.captions.model.live = true
        if !ready { take.captions.model.note = Self.loadingNote }
        take.captions.model.progress = { [weak take] now in take?.watch.progress(now: now) ?? 0 }
        take.captions.attach(to: view)
        timer = Timer.scheduledTimer(withTimeInterval: Self.tick, repeats: true) { _ in
            MainActor.assumeIsolated { VoiceDictation.shared.listen() }
        }
        waveTimer = Timer.scheduledTimer(withTimeInterval: Self.waveTick, repeats: true) { _ in
            MainActor.assumeIsolated {
                guard let take = VoiceDictation.shared.take else { return }
                take.captions.model.level(Double(VoiceLevel.of(take.recorder.level) - 1) / 7)
            }
        }
    }

    /// One pass over everything heard so far.
    private func listen() {
        guard let take else { return }
        guard PaneTyping.surface(take.pane) != nil else { return drop() }
        guard ready else {
            take.started = Date()
            return
        }
        guard !take.listening else { return }
        let heard = take.recorder.heard
        take.listening = true
        Task {
            let words = try? await VoiceEngine.shared.text(of: heard.samples)
            take.listening = false
            guard self.take === take else { return }
            let model = take.captions.model
            let now = Date()
            if let words {
                model.note = nil
                model.words.heard(words, now: now)
            }
            let step = take.watch.update(VoiceFrame(words: model.words.text, level: heard.level), now: now)
            if step == .send { finish() }
            if model.words.words.isEmpty && now.timeIntervalSince(take.started) > Self.giveUp { drop() }
        }
    }

    /// Stops listening and types what it heard into the pane, then Return.
    /// Before the models are loaded nothing was heard, so nothing is sent:
    /// words landing a minute later would go into whatever you're doing then.
    private func finish() {
        guard let take = end() else { return }
        guard ready else {
            take.captions.leave(saying: "Voice wasn't ready yet, so nothing was sent.", after: 1.5)
            return
        }
        let samples = take.recorder.heard.samples
        let model = take.captions.model
        model.note = nil
        model.sent = true
        take.captions.remove(after: Self.sendWait)
        Task {
            if let words = try? await VoiceEngine.shared.text(of: samples) { model.words.heard(words, now: Date(), final: true) }
            take.captions.remove(after: 0.6)
            let message = model.words.text.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !message.isEmpty else { return }
            PaneTyping.type(take.pane, [.text(message)])
            try? await Task.sleep(for: .seconds(TicketDelivery.enterDelay))
            PaneTyping.type(take.pane, [.enter])
        }
    }

    private func drop() {
        end()?.captions.remove()
    }

    @discardableResult
    private func end() -> Take? {
        guard let take else { return nil }
        self.take = nil
        timer?.invalidate()
        timer = nil
        waveTimer?.invalidate()
        waveTimer = nil
        take.recorder.stop()
        return take
    }
}
#endif
