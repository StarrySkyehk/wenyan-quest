import AVFoundation
import Foundation
import Observation

@Observable
final class SpeechService {
    static let shared = SpeechService()

    private(set) var isSpeaking: Bool = false
    private let synthesizer = AVSpeechSynthesizer()
    private let delegateProxy = SynthesizerDelegateProxy()

    private init() {
        delegateProxy.onStateChange = { [weak self] speaking in
            DispatchQueue.main.async {
                self?.isSpeaking = speaking
            }
        }
        synthesizer.delegate = delegateProxy
    }

    func speak(_ text: String, accent: SpeechAccent? = nil, rate: Float? = nil) {
        let cleaned = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }

        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }

        configureAudioSession()

        let resolvedAccent = accent ?? ProgressStore.shared.speechAccent
        let resolvedRate = min(
            max(rate ?? ProgressStore.shared.speechRate, AVSpeechUtteranceMinimumSpeechRate),
            AVSpeechUtteranceMaximumSpeechRate
        )

        let utterance = AVSpeechUtterance(string: cleaned)
        utterance.voice = selectVoice(for: resolvedAccent)
        utterance.rate = resolvedRate
        utterance.pitchMultiplier = 1.0
        utterance.volume = 1.0

        DispatchQueue.main.async {
            self.isSpeaking = true
        }
        synthesizer.speak(utterance)
    }

    func stop() {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        DispatchQueue.main.async {
            self.isSpeaking = false
        }
    }

    private func configureAudioSession() {
        #if os(iOS)
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
            try session.setActive(true)
        } catch {
            // Non-fatal; proceed with default synthesizer audio session.
        }
        #endif
    }

    private func selectVoice(for accent: SpeechAccent) -> AVSpeechSynthesisVoice? {
        let voices = AVSpeechSynthesisVoice.speechVoices()

        for code in accent.preferredVoiceCodes {
            if let exact = AVSpeechSynthesisVoice(language: code) {
                return exact
            }
            if let matched = voices.first(where: { $0.language.lowercased() == code.lowercased() }) {
                return matched
            }
        }

        if let anyChinese = voices.first(where: { $0.language.lowercased().hasPrefix("zh") }) {
            return anyChinese
        }
        return AVSpeechSynthesisVoice(language: "zh-HK") ?? AVSpeechSynthesisVoice(language: "zh-CN")
    }
}

private final class SynthesizerDelegateProxy: NSObject, AVSpeechSynthesizerDelegate {
    var onStateChange: ((Bool) -> Void)?

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didStart utterance: AVSpeechUtterance) {
        onStateChange?(true)
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        onStateChange?(false)
    }

    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        onStateChange?(false)
    }
}
