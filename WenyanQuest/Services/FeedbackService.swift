import AVFoundation
import Foundation
#if canImport(UIKit)
import UIKit
#endif

final class FeedbackService {
    static let shared = FeedbackService()

    private struct Tone {
        let frequency: Double
        let duration: Double
        let volume: Double
        let waveform: Waveform

        enum Waveform {
            case sine
            case triangle
        }
    }

    private var cachedWAVs: [String: Data] = [:]
    private var activePlayers: [AVAudioPlayer] = []
    private let sampleRate: Double = 22050

    private init() {
        cachedWAVs["correct"] = synthesizeWAV(tones: [
            Tone(frequency: 523.25, duration: 0.085, volume: 0.28, waveform: .triangle), // C5
            Tone(frequency: 783.99, duration: 0.165, volume: 0.30, waveform: .sine)      // G5
        ])
        cachedWAVs["wrong"] = synthesizeWAV(tones: [
            Tone(frequency: 246.94, duration: 0.11, volume: 0.26, waveform: .triangle),  // B3
            Tone(frequency: 196.00, duration: 0.18, volume: 0.28, waveform: .triangle)   // G3
        ])
        cachedWAVs["complete"] = synthesizeWAV(tones: [
            Tone(frequency: 523.25, duration: 0.09, volume: 0.26, waveform: .triangle),  // C5
            Tone(frequency: 659.25, duration: 0.09, volume: 0.27, waveform: .triangle),  // E5
            Tone(frequency: 783.99, duration: 0.10, volume: 0.28, waveform: .sine),      // G5
            Tone(frequency: 1046.50, duration: 0.26, volume: 0.32, waveform: .sine)      // C6
        ])
        cachedWAVs["tap"] = synthesizeWAV(tones: [
            Tone(frequency: 680.0, duration: 0.028, volume: 0.12, waveform: .sine)
        ])
        cachedWAVs["match"] = synthesizeWAV(tones: [
            Tone(frequency: 659.25, duration: 0.06, volume: 0.22, waveform: .sine),      // E5
            Tone(frequency: 987.77, duration: 0.11, volume: 0.24, waveform: .sine)       // B5
        ])
    }

    func playCorrect() {
        playSound(key: "correct")
        triggerNotificationHaptic(.success)
    }

    func playWrong() {
        playSound(key: "wrong")
        triggerNotificationHaptic(.error)
    }

    func playLessonComplete() {
        playSound(key: "complete")
        triggerNotificationHaptic(.success)
    }

    func playTap() {
        playSound(key: "tap")
        triggerImpactHaptic(.light)
    }

    func playMatch() {
        playSound(key: "match")
        triggerImpactHaptic(.medium)
    }

    // MARK: - Playback

    private func playSound(key: String) {
        guard ProgressStore.shared.soundEnabled else { return }
        guard let data = cachedWAVs[key] else { return }

        #if os(iOS)
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
            try session.setActive(true)
        } catch {
            // Best effort only.
        }
        #endif

        do {
            let player = try AVAudioPlayer(data: data, fileTypeHint: AVFileType.wav.rawValue)
            player.prepareToPlay()
            player.play()

            // Prune finished players and retain the new one so ARC doesn't cut audio short.
            activePlayers.removeAll { !$0.isPlaying }
            activePlayers.append(player)
        } catch {
            // Silently ignore playback error.
        }
    }

    // MARK: - Haptics

    #if canImport(UIKit)
    private func triggerImpactHaptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        guard ProgressStore.shared.hapticsEnabled else { return }
        let generator = UIImpactFeedbackGenerator(style: style)
        generator.prepare()
        generator.impactOccurred()
    }

    private func triggerNotificationHaptic(_ type: UINotificationFeedbackGenerator.FeedbackType) {
        guard ProgressStore.shared.hapticsEnabled else { return }
        let generator = UINotificationFeedbackGenerator()
        generator.prepare()
        generator.notificationOccurred(type)
    }
    #else
    private enum FeedbackStub { case success, error, warning, light, medium }
    private func triggerImpactHaptic(_ style: FeedbackStub) {}
    private func triggerNotificationHaptic(_ type: FeedbackStub) {}
    #endif

    // MARK: - In-Memory PCM WAV Synthesizer

    private func synthesizeWAV(tones: [Tone]) -> Data {
        var pcmSamples: [Int16] = []
        let fadeSamples = Int(sampleRate * 0.012)

        for tone in tones {
            let count = max(1, Int(sampleRate * tone.duration))
            for i in 0..<count {
                let t = Double(i) / sampleRate
                let phase = 2.0 * Double.pi * tone.frequency * t
                let rawWave: Double
                switch tone.waveform {
                case .sine:
                    rawWave = sin(phase)
                case .triangle:
                    let norm = (tone.frequency * t).truncatingRemainder(dividingBy: 1.0)
                    rawWave = 4.0 * abs(norm - 0.5) - 1.0
                }

                // Smooth attack & exponential release envelope for pleasant chimes.
                let attack = min(1.0, Double(i) / Double(max(1, fadeSamples)))
                let progress = Double(i) / Double(count)
                let release = pow(1.0 - progress, 0.7)
                let sampleValue = rawWave * tone.volume * attack * release
                let clamped = max(-1.0, min(1.0, sampleValue))
                pcmSamples.append(Int16(clamped * Double(Int16.max)))
            }
        }

        return buildWAVHeader(pcm: pcmSamples, sampleRate: UInt32(sampleRate))
    }

    private func buildWAVHeader(pcm: [Int16], sampleRate: UInt32) -> Data {
        let numChannels: UInt16 = 1
        let bitsPerSample: UInt16 = 16
        let byteRate = sampleRate * UInt32(numChannels) * UInt32(bitsPerSample / 8)
        let blockAlign = numChannels * (bitsPerSample / 8)
        let dataSize = UInt32(pcm.count * MemoryLayout<Int16>.size)
        let chunkSize = 36 + dataSize

        var data = Data()
        data.reserveCapacity(Int(44 + dataSize))

        func appendASCII(_ str: String) {
            data.append(contentsOf: str.utf8)
        }
        func appendLE<T: FixedWidthInteger>(_ value: T) {
            var le = value.littleEndian
            withUnsafeBytes(of: &le) { data.append(contentsOf: $0) }
        }

        appendASCII("RIFF")
        appendLE(chunkSize)
        appendASCII("WAVE")
        appendASCII("fmt ")
        appendLE(UInt32(16)) // PCM subchunk size
        appendLE(UInt16(1))  // AudioFormat = PCM
        appendLE(numChannels)
        appendLE(sampleRate)
        appendLE(byteRate)
        appendLE(blockAlign)
        appendLE(bitsPerSample)
        appendASCII("data")
        appendLE(dataSize)

        for sample in pcm {
            appendLE(sample)
        }
        return data
    }
}
