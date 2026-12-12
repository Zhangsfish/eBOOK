import Foundation
import Combine
import AVFoundation
import MediaPlayer

@MainActor final class SpeechController: ObservableObject {
    enum Status: String {
        case stopped = "已停止", playing = "正在朗读", paused = "已暂停"
        var title: String { ReaderLocalization.text(rawValue) }
    }
    @Published private(set) var status: Status = .stopped
    @Published private(set) var book: BookRecord?
    @Published private(set) var position = TextPosition()
    @Published private(set) var document: BookDocument?
    @Published var error: String?
    @Published private(set) var preparing = false
    @Published private(set) var notice: String?
    @Published private(set) var activeVoiceName: String?
    let provider: SpeechProvider
    private weak var library: LibraryModel?
    private var storage: BookStorage?
    private var hasUtterance = false
    private var generation = 0
    private var lastSave = Date.distantPast
    private var interruptedGeneration: Int?
    private let managesAudio: Bool
    private var observers: [NSObjectProtocol] = []
    private var commands: [(MPRemoteCommand, Any)] = []

    init(provider: SpeechProvider? = nil, managesAudio: Bool = true) {
        self.provider = provider ?? LocalSpeechProvider()
        self.managesAudio = managesAudio
        if managesAudio { configureSystemControls() }
    }

    func attach(_ library: LibraryModel) { self.library = library }

    func load(_ book: BookRecord, document: BookDocument, storage: BookStorage) {
        if self.book?.id == book.id { return }
        stop()
        self.book = book; self.document = document; self.storage = storage
        position = document.clamped(book.listening); status = .paused
        updateNowPlaying()
    }

    func play() {
        guard status != .playing, book != nil, let document, let last = document.blocks.last else { return }
        interruptedGeneration = nil
        do {
            if managesAudio {
                let session = AVAudioSession.sharedInstance()
                try session.setCategory(.playback, mode: .spokenAudio, options: [])
                try session.setActive(true)
            }
            status = .playing
            if hasUtterance { try provider.resume() }
            else {
                if position.block == document.blocks.count - 1, position.utf16Offset >= last.utf16Count {
                    position = TextPosition()
                }
                try speakNext()
            }
            updateNowPlaying()
        } catch { fail(error) }
    }

    func pause() {
        // A lock-screen pause during a call supersedes the system's later resume hint.
        interruptedGeneration = nil
        guard status == .playing else { return }
        provider.pause()
        markPaused(deactivate: true)
    }

    private func markPaused(deactivate: Bool) {
        status = .paused; persist(); updateNowPlaying()
        if managesAudio && deactivate { try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation) }
    }

    private func discardUtterance() {
        generation += 1
        interruptedGeneration = nil
        provider.cancel()
        hasUtterance = false; preparing = false; notice = nil
        activeVoiceName = nil
    }

    func stop() {
        discardUtterance()
        status = .stopped; persist()
        if managesAudio { try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation) }
        updateNowPlaying()
    }

    func clearBook() {
        stop(); book = nil; document = nil; storage = nil
        if managesAudio { MPNowPlayingInfoCenter.default().nowPlayingInfo = nil }
    }

    func seek(_ target: TextPosition) {
        guard let document else { return }
        let shouldPlay = status == .playing
        discardUtterance()
        position = document.clamped(target); persist()
        if shouldPlay {
            do { try speakNext() } catch { fail(error) }
        }
        updateNowPlaying()
    }

    func skipParagraph(_ delta: Int) {
        guard let document, let storage, let book, document.blocks.indices.contains(position.block) else { return }
        do {
            let currentBlock = document.blocks[position.block]
            let text = currentBlock.imagePath == nil ? try storage.text(for: currentBlock, book: book.id) : ""
            let expression = try NSRegularExpression(pattern: "\\n{2,}")
            let length = text.utf16.count
            let starts = [0] + expression.matches(in: text, range: NSRange(location: 0, length: length))
                .map { $0.range.location + $0.range.length }.filter { $0 < length }
            if delta > 0 {
                if let next = starts.first(where: { $0 > position.utf16Offset }) {
                    seek(TextPosition(block: position.block, utf16Offset: next))
                } else {
                    var index = position.block + 1
                    while let next = document.nextTextBlock(from: index) {
                        let candidate = try storage.text(for: document.blocks[next], book: book.id)
                        if !candidate.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            seek(TextPosition(block: next)); return
                        }
                        index = next + 1
                    }
                    seek(TextPosition(block: position.block, utf16Offset: length))
                }
            } else {
                let currentStart = starts.last(where: { $0 <= position.utf16Offset }) ?? 0
                if position.utf16Offset > currentStart { seek(TextPosition(block: position.block, utf16Offset: currentStart)) }
                else if let previous = starts.last(where: { $0 < currentStart }) {
                    seek(TextPosition(block: position.block, utf16Offset: previous))
                } else if position.block > 0 {
                    var previous = position.block - 1
                    while previous >= 0 {
                        if document.blocks[previous].imagePath != nil { previous -= 1; continue }
                        let previousText = try storage.text(for: document.blocks[previous], book: book.id)
                        if !previousText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                            let previousLength = previousText.utf16.count
                            let starts = expression.matches(in: previousText, range: NSRange(location: 0, length: previousLength))
                                .map { $0.range.location + $0.range.length }.filter { $0 < previousLength }
                            seek(TextPosition(block: previous, utf16Offset: starts.last ?? 0)); return
                        }
                        previous -= 1
                    }
                }
            }
        } catch { fail(error) }
    }
    func skipChapter(_ delta: Int) {
        guard let document, !document.chapters.isEmpty else { return }
        let current = document.chapters.lastIndex(where: { $0.firstBlock <= position.block }) ?? 0
        if delta > 0 && current == document.chapters.count - 1 { return }
        let target = min(document.chapters.count - 1, max(0, current + delta))
        seek(TextPosition(block: document.chapters[target].firstBlock))
    }

    func updatePreferences(_ preferences: ReaderPreferences) {
        guard let library else { return }
        let previous = library.state.preferences
        library.setPreferences(preferences)
        let updated = library.state.preferences
        guard book != nil, previous.voiceIdentifier != updated.voiceIdentifier || speechRate(previous) != speechRate(updated) else { return }
        error = nil
        seek(position)
    }

    func interruptionBegan() {
        guard status == .playing else { return }
        // A system interruption can invalidate queued audio. Rebuild from the
        // last confirmed position and ignore callbacks from those old buffers.
        discardUtterance()
        interruptedGeneration = generation
        markPaused(deactivate: false)
    }
    func interruptionEnded(shouldResume: Bool) {
        let resume = shouldResume && status == .paused && interruptedGeneration == generation
        interruptedGeneration = nil
        if resume { play() }
    }
    func headphonesDisconnected() {
        // The phone may already be paused by an interruption. Never let its
        // end automatically route a private book to the speaker.
        interruptedGeneration = nil
        guard status == .playing || hasUtterance else { return }
        discardUtterance()
        markPaused(deactivate: true)
    }
    func persist() {
        if let book { library?.updateListening(book.id, position: position) }
        lastSave = Date()
    }

    private func speakNext() throws {
        guard let document, let storage, let book else { return }
        while let nextBlock = document.nextTextBlock(from: position.block) {
            if nextBlock != position.block { position = TextPosition(block: nextBlock) }
            let block = document.blocks[position.block]
            let text = try storage.text(for: block, book: book.id)
            let preferences = library?.state.preferences ?? ReaderPreferences()
            let candidates = speechChunks(text, preferences: preferences, start: position.utf16Offset)
            if let current = candidates.firstIndex(where: { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }) {
                let chunk = candidates[current]
                generation += 1
                let token = generation, blockIndex = position.block
                provider.onEvent = { [weak self] event in
                    guard let self, self.generation == token, self.position.block == blockIndex else { return }
                    switch event {
                    case .preparing(let value): self.preparing = value
                    case .notice(let value): self.notice = value
                    case .voice(let name):
                        if self.activeVoiceName != name { self.activeVoiceName = name }
                    case .started: break
                    case .range(let start, _):
                        self.position.utf16Offset = min(block.utf16Count, chunk.startUTF16 + start)
                        if Date().timeIntervalSince(self.lastSave) >= 1 { self.persist() }
                    case .finished:
                        self.hasUtterance = false; self.preparing = false
                        self.position.utf16Offset = chunk.endUTF16
                        self.persist()
                        if self.status == .playing {
                            do { try self.speakNext() } catch { self.fail(error) }
                        }
                    case .cancelled:
                        self.discardUtterance()
                        self.markPaused(deactivate: true)
                    case .failed(let message): self.fail(ReaderError.invalid(message))
                    }
                }
                hasUtterance = true
                try provider.speak(request(chunk, block: blockIndex, book: book, preferences: preferences, context: text))
                // A speculative read must never cancel valid foreground audio.
                // A damaged block still reports an error when playback reaches it.
                if let next = candidates.dropFirst(current + 1).first {
                    provider.prefetch(request(next, block: blockIndex, book: book, preferences: preferences, context: text))
                } else if let index = document.nextTextBlock(from: blockIndex + 1),
                          let nextText = try? storage.text(for: document.blocks[index], book: book.id) {
                    if let next = speechChunks(nextText, preferences: preferences, start: 0).first {
                        provider.prefetch(request(next, block: index, book: book, preferences: preferences, context: nextText))
                    }
                }
                updateNowPlaying(); return
            }
            guard position.block + 1 < document.blocks.count else { break }
            position = TextPosition(block: position.block + 1)
        }
        if let last = document.blocks.last {
            position = TextPosition(block: last.id, utf16Offset: last.utf16Count)
        }
        stop()
    }

    private func request(_ chunk: SpeechChunk, block: Int, book: BookRecord, preferences: ReaderPreferences, context: String) -> SpeechRequest {
        let rate = speechRate(preferences)
        let stableID = "\(book.fingerprint):\(block):\(chunk.startUTF16):\(preferences.voiceIdentifier ?? "zh-CN"):\(rate)"
        return SpeechRequest(stableID: stableID, chunk: chunk, voiceID: preferences.voiceIdentifier, rate: rate, contextText: context)
    }
    private func speechRate(_ preferences: ReaderPreferences) -> Float {
        preferences.voiceIdentifier == SuxinSpeechProvider.voiceID ? preferences.suxinRate : preferences.speechRate
    }
    private func speechChunks(_ text: String, preferences: ReaderPreferences, start: Int) -> [SpeechChunk] {
        let model = preferences.voiceIdentifier == SuxinSpeechProvider.voiceID
        return model ? SuxinSegmentation.windows(text, startUTF16: start)
            : TextChunker.chunks(text, maximumUTF16: 280, startUTF16: start)
    }

    private func fail(_ error: Error) {
        self.error = error.localizedDescription
        discardUtterance()
        markPaused(deactivate: true)
    }

    private func updateNowPlaying() {
        guard managesAudio, let book else { return }
        var info: [String: Any] = [MPMediaItemPropertyTitle: book.title,
                                  MPMediaItemPropertyArtist: book.author ?? ReaderLocalization.text("朗读"),
                                  MPNowPlayingInfoPropertyPlaybackRate: status == .playing ? 1.0 : 0.0]
        if let document, document.blocks.indices.contains(position.block) {
            let chapter = document.blocks[position.block].chapter
            if document.chapters.indices.contains(chapter) { info[MPMediaItemPropertyAlbumTitle] = document.chapters[chapter].title }
        }
        MPNowPlayingInfoCenter.default().nowPlayingInfo = info
    }

    private func configureSystemControls() {
        let center = MPRemoteCommandCenter.shared()
        func bind(_ command: MPRemoteCommand, _ action: @escaping @MainActor () -> Void) {
            let token = command.addTarget { _ in Task { @MainActor in action() }; return .success }
            commands.append((command, token))
        }
        bind(center.playCommand) { [weak self] in self?.play() }
        bind(center.pauseCommand) { [weak self] in self?.pause() }
        bind(center.togglePlayPauseCommand) { [weak self] in
            if self?.status == .playing { self?.pause() } else { self?.play() }
        }
        bind(center.nextTrackCommand) { [weak self] in self?.skipChapter(1) }
        bind(center.previousTrackCommand) { [weak self] in self?.skipChapter(-1) }
        center.changePlaybackPositionCommand.isEnabled = false // Speech has no truthful audio duration.
        observers.append(NotificationCenter.default.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: .main) { [weak self] notification in
            guard let raw = notification.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
                  let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }
            Task { @MainActor in
                if type == .began { self?.interruptionBegan() }
                else {
                    let options = AVAudioSession.InterruptionOptions(rawValue: notification.userInfo?[AVAudioSessionInterruptionOptionKey] as? UInt ?? 0)
                    self?.interruptionEnded(shouldResume: options.contains(.shouldResume))
                }
            }
        })
        observers.append(NotificationCenter.default.addObserver(forName: AVAudioSession.routeChangeNotification, object: nil, queue: .main) { [weak self] notification in
            if notification.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt == AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue {
                Task { @MainActor in self?.headphonesDisconnected() }
            }
        })
    }
}
