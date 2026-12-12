import Foundation

/// Keeps supported Chinese on Suxin and uses Apple for unsupported text spans.
@MainActor final class LocalSpeechProvider: SpeechProvider {
    var voices: [VoiceDescriptor] { suxin.voices + apple.voices }
    var onEvent: ((SpeechEvent) -> Void)?
    private let apple: SpeechProvider
    private let suxin: SuxinSpeechProvider
    private var active: SpeechProvider?
    private var generation = 0
    private var paused = false
    private var planning: Task<Void, Never>?
    private var deferredStart: (source: SpeechProvider, request: SpeechRequest, whole: SpeechRequest?, part: SpeechChunk?)?
    private var remaining: ArraySlice<SuxinRoutingPart> = []
    private var lookahead: SpeechRequest?
    init(apple: SpeechProvider? = nil, suxin: SuxinSpeechProvider? = nil) {
        self.apple = apple ?? AppleSpeechProvider(); self.suxin = suxin ?? SuxinSpeechProvider()
    }
    func speak(_ request: SpeechRequest) throws {
        generation += 1
        planning?.cancel(); planning = nil
        remaining = []; lookahead = nil; deferredStart = nil
        paused = false
        onEvent?(.notice(nil))
        guard request.voiceID == SuxinSpeechProvider.voiceID else {
            try start(apple, request: request)
            return
        }
        active?.pause()
        let token = generation
        onEvent?(.preparing(true))
        planning = Task { [weak self] in
            guard let self else { return }
            let parts: [SuxinRoutingPart]
            do {
                parts = try await self.suxin.routing(request)
            } catch {
                guard self.generation == token, !Task.isCancelled else { return }
                self.planning = nil
                self.onEvent?(.failed(error.localizedDescription))
                return
            }
            guard self.generation == token, !Task.isCancelled else { return }
            self.planning = nil
            self.remaining = parts[...]
            do { try self.startNextPart(of: request) }
            catch { self.onEvent?(.failed(error.localizedDescription)) }
        }
    }

    private func startNextPart(of whole: SpeechRequest) throws {
        guard let part = remaining.popFirst() else {
            onEvent?(.preparing(false)); onEvent?(.finished)
            return
        }
        let begin = whole.chunk.startUTF16 + part.chunk.startUTF16
        let end = whole.chunk.startUTF16 + part.chunk.endUTF16
        let chunk = SpeechChunk(text: part.chunk.text, startUTF16: begin, endUTF16: end)
        let request = SpeechRequest(stableID: "\(whole.stableID):\(begin)", chunk: chunk,
                                    voiceID: whole.voiceID, rate: whole.rate, contextText: whole.contextText)
        if part.useSystemVoice {
            try startFallback(request, of: whole, part: part.chunk)
        } else {
            try start(suxin, request: request, whole: whole, part: part.chunk)
        }
    }

    private func startFallback(_ request: SpeechRequest, of whole: SpeechRequest, part: SpeechChunk) throws {
        let rate = min(0.65, max(0.35, 0.5 * request.rate))
        let fallback = SpeechRequest(stableID: request.stableID, chunk: request.chunk, voiceID: nil, rate: rate)
        try start(apple, request: fallback, whole: whole, part: part)
    }

    private func start(_ source: SpeechProvider, request: SpeechRequest, whole: SpeechRequest? = nil,
                       part: SpeechChunk? = nil) throws {
        generation += 1
        // Routing and voice transitions can finish after the user pauses.
        // Do not submit even a short utterance until playback is requested.
        if paused {
            deferredStart = (source, request, whole, part)
            onEvent?(.preparing(false))
            return
        }
        let token = generation
        if active !== source {
            active?.cancel()
            onEvent?(.voice(nil))
        }
        active = source
        let usesSuxin = source === suxin
        if !usesSuxin {
            if part != nil { onEvent?(.notice(ReaderLocalization.text("本段使用系统语音"))) }
            onEvent?(.preparing(false))
        } else {
            onEvent?(.notice(nil))
        }
        source.onEvent = { [weak self] event in
            guard let self, self.generation == token else { return }
            switch event {
            case .started where usesSuxin:
                self.onEvent?(.voice(ReaderLocalization.text("苏心")))
                self.onEvent?(event)
            case .range(let start, let length):
                self.onEvent?(.range(startUTF16: (part?.startUTF16 ?? 0) + start, length: length))
            case .finished where !self.remaining.isEmpty:
                guard let whole, let part else { return }
                self.onEvent?(.range(startUTF16: part.endUTF16, length: 0))
                do { try self.startNextPart(of: whole) }
                catch { self.onEvent?(.failed(error.localizedDescription)) }
            default:
                self.onEvent?(event)
            }
        }
        if usesSuxin, let whole, let part {
            suxin.onUnsupported = { [weak self] in
                guard let self, self.generation == token else { return }
                do { try self.startFallback(request, of: whole, part: part) }
                catch { self.onEvent?(.failed(error.localizedDescription)) }
            }
        }
        try source.speak(request)
        if usesSuxin, let lookahead { suxin.prefetch(lookahead) }
    }
    func pause() { paused = true; active?.pause() }
    func resume() throws {
        paused = false
        if let pending = deferredStart {
            deferredStart = nil
            try start(pending.source, request: pending.request, whole: pending.whole, part: pending.part)
        } else if planning == nil {
            try active?.resume()
        }
    }
    func cancel() {
        generation += 1
        planning?.cancel(); planning = nil
        remaining = []; lookahead = nil; deferredStart = nil
        active?.cancel(); active = nil
    }
    func prefetch(_ request: SpeechRequest) {
        guard request.voiceID == SuxinSpeechProvider.voiceID else { return }
        lookahead = request
        if planning == nil && active === suxin { suxin.prefetch(request) }
    }
}
