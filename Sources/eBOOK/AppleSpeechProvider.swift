import AVFoundation
import NaturalLanguage

// Retain delegate payloads until the main-queue delivery. Only identity is used;
// the framework object is never inspected or mutated off the main actor.
private struct UtteranceReference: @unchecked Sendable { let value: AVSpeechUtterance }

@MainActor final class AppleSpeechProvider: NSObject, SpeechProvider, AVSpeechSynthesizerDelegate {
    private let synthesizer = AVSpeechSynthesizer()
    private var current: AVSpeechUtterance?
    private var wantsPause = false
    var onEvent: ((SpeechEvent) -> Void)?
    var voices: [VoiceDescriptor] {
        AVSpeechSynthesisVoice.speechVoices().map {
            VoiceDescriptor(id: $0.identifier, name: $0.name, language: $0.language, requiresNetwork: false)
        }.sorted { ($0.language, $0.name, $0.id) < ($1.language, $1.name, $1.id) }
    }
    override init() {
        super.init()
        synthesizer.delegate = self
        synthesizer.usesApplicationAudioSession = true
    }
    func speak(_ request: SpeechRequest) throws {
        cancel()
        let utterance = AVSpeechUtterance(string: request.chunk.text)
        let voice: AVSpeechSynthesisVoice?
        if let id = request.voiceID {
            guard let selected = AVSpeechSynthesisVoice(identifier: id), selected.identifier == id else {
                throw ReaderError.unsupported("所选语音不可用，请选择其他语音。")
            }
            voice = selected
        } else {
            voice = AVSpeechSynthesisVoice(language: Self.preferredVoiceLanguage(for: request.chunk.text))
        }
        guard let voice else { throw ReaderError.unsupported("未找到可用的系统语音，请在 iOS 设置的辅助功能→朗读内容中下载。") }
        utterance.voice = voice
        utterance.rate = min(AVSpeechUtteranceMaximumSpeechRate, max(AVSpeechUtteranceMinimumSpeechRate, request.rate))
        utterance.postUtteranceDelay = request.chunk.text.hasSuffix("\n") ? 0.18 : 0.05
        current = utterance; wantsPause = false
        synthesizer.speak(utterance)
    }
    func pause() { wantsPause = true; synthesizer.pauseSpeaking(at: .immediate) }
    func resume() throws {
        wantsPause = false
        if !synthesizer.continueSpeaking(), !synthesizer.isSpeaking {
            throw ReaderError.invalid("朗读已停止，请再次播放。")
        }
    }
    func cancel() { current = nil; wantsPause = false; synthesizer.stopSpeaking(at: .immediate) }

    /// Only the automatic system voice follows the current bounded text span.
    /// An explicitly selected voice always wins; Suxin's Chinese model is unchanged.
    static func preferredVoiceLanguage(for text: String, explicitLanguage: String? = nil) -> String {
        if let explicitLanguage { return explicitLanguage }
        let sample = String(text.prefix(512))
        let letters = sample.unicodeScalars.filter { CharacterSet.letters.contains($0) }
        guard !letters.isEmpty else { return "zh-CN" }
        if letters.allSatisfy(\.isASCII) { return "en-US" }
        let recognizer = NLLanguageRecognizer()
        recognizer.processString(sample)
        return recognizer.dominantLanguage == .english ? "en-US" : "zh-CN"
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        let reference = UtteranceReference(value: utterance)
        DispatchQueue.main.async { [weak self] in
            guard let self, self.matches(reference) else { return }
            if self.wantsPause { self.synthesizer.pauseSpeaking(at: .immediate) }
            if let name = reference.value.voice?.name { self.onEvent?(.voice(name)) }
            self.onEvent?(.started)
        }
    }
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, willSpeakRangeOfSpeechString characterRange: NSRange, utterance: AVSpeechUtterance) {
        let reference = UtteranceReference(value: utterance)
        DispatchQueue.main.async { [weak self] in
            guard let self, self.matches(reference) else { return }
            self.onEvent?(.range(startUTF16: characterRange.location, length: characterRange.length))
        }
    }
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let reference = UtteranceReference(value: utterance)
        DispatchQueue.main.async { [weak self] in
            guard let self, self.matches(reference) else { return }
            self.current = nil; self.onEvent?(.finished)
        }
    }
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        let reference = UtteranceReference(value: utterance)
        DispatchQueue.main.async { [weak self] in
            guard let self, self.matches(reference) else { return }
            self.current = nil; self.onEvent?(.cancelled)
        }
    }
    private func matches(_ reference: UtteranceReference) -> Bool { reference.value === current }
}
