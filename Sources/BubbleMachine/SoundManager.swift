import AVFoundation

enum BubbleSound {
    case blow       // 轻柔"呼~"声
    case release    // 短促"啵"
    case pop        // 清脆破裂
    case smallPop   // 小泡泡连发"啵啵"
}

@MainActor
final class SoundManager {
    private let engine = AVAudioEngine()
    private var buffers: [BubbleSound: AVAudioPCMBuffer] = [:]

    func preloadAll() {
        buffers[.blow] = generateTone(frequency: 220, duration: 0.5, waveform: .sine, fadeIn: 0.1)
        buffers[.release] = generateTone(frequency: 440, duration: 0.08, waveform: .sine, fadeIn: 0)
        buffers[.pop] = generatePop()
        buffers[.smallPop] = generateTone(frequency: 600, duration: 0.04, waveform: .sine, fadeIn: 0)
    }

    func play(_ sound: BubbleSound, volume: Float = 1.0) {
        guard let buffer = buffers[sound] else { return }
        let player = AVAudioPlayerNode()
        engine.attach(player)
        engine.connect(player, to: engine.mainMixerNode, format: buffer.format)
        player.volume = volume
        player.scheduleBuffer(buffer, at: nil, options: .interrupts, completionHandler: nil)
        player.play()

        // auto-detach after playback
        let delay = Double(buffer.frameLength) / buffer.format.sampleRate + 0.1
        DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
            guard let self else { return }
            engine.detach(player)
        }
    }

    // MARK: - Tone generation

    private enum Waveform { case sine }

    private func generateTone(frequency: Float, duration: TimeInterval, waveform: Waveform, fadeIn: TimeInterval) -> AVAudioPCMBuffer {
        let sampleRate: Double = 44100
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount)!
        buffer.frameLength = frameCount

        let data = buffer.floatChannelData![0]
        for i in 0..<Int(frameCount) {
            let t = Double(i) / sampleRate
            var sample: Float
            switch waveform {
            case .sine:
                sample = Float(sin(2.0 * .pi * Double(frequency) * t))
            }
            // fade-in
            if t < fadeIn {
                sample *= Float(t / fadeIn)
            }
            // fade-out (last 10%)
            let fadeOutStart = duration * 0.9
            if t > fadeOutStart {
                sample *= Float(1.0 - (t - fadeOutStart) / (duration - fadeOutStart))
            }
            data[i] = sample * 0.3
        }
        return buffer
    }

    private func generatePop() -> AVAudioPCMBuffer {
        // 清脆破裂声：高频短脉冲 + 噪声衰减
        let sampleRate: Double = 44100
        let duration: TimeInterval = 0.15
        let frameCount = AVAudioFrameCount(sampleRate * duration)
        let format = AVAudioFormat(standardFormatWithSampleRate: sampleRate, channels: 1)!
        let buffer = AVAudioPCMBuffer(pcmFormat: format, frameCapacity: frameCount)!
        buffer.frameLength = frameCount

        let data = buffer.floatChannelData![0]
        for i in 0..<Int(frameCount) {
            let t = Double(i) / sampleRate
            let envelope = exp(-t * 30.0)  // fast decay
            let tone = sin(2.0 * .pi * 1200.0 * t)
            let noise = Double.random(in: -1...1) * 0.3
            data[i] = Float(tone * 0.4 + noise) * Float(envelope) * 0.3
        }
        return buffer
    }
}
