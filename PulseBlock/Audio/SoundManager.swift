import AVFoundation
import Foundation

/// Lock-free real-time DSP state for procedural focus soundscapes (Pink Rain, Warm Brown Noise, Soft Lo-Fi Drone).
private final class AmbientSoundscapeDSP {
    // 0 = off, 1 = pinkRain, 2 = brownNoise, 3 = lofiDrone
    var modeCode: Int32 = 0
    var targetGain: Float = 0.0
    var currentGain: Float = 0.0

    // Xorshift64* fast audio-thread PRNG
    private var rngState: UInt64 = 0x9E37_79B9_7F4A_7C15

    // Paul Kellet pink noise state
    private var b0: Float = 0
    private var b1: Float = 0
    private var b2: Float = 0
    private var b3: Float = 0
    private var b4: Float = 0
    private var b5: Float = 0
    private var b6: Float = 0

    // Brown noise integrator + gentle LP smoother
    private var brownState: Float = 0
    private var rainDropEnv: Float = 0
    private var rainDropPhase: Double = 0
    private var rainDropFreq: Double = 900

    // Lo-Fi Drone harmonic oscillators & slow breathing LFO
    private var phase1: Double = 0
    private var phase2: Double = 0
    private var phase3: Double = 0
    private var lfoPhase: Double = 0

    private let sampleRate: Double = 44_100.0

    private func nextWhite() -> Float {
        var x = rngState
        x ^= x >> 12
        x ^= x << 25
        x ^= x >> 27
        rngState = x
        let mixed = x &* 2_685_821_657_736_338_717
        let normalized = Double(mixed >> 11) / Double(1 << 53)
        return Float(normalized * 2.0 - 1.0)
    }

    func nextSample() -> Float {
        // Smooth gain ramp to prevent clicks on start/stop/switch
        let step: Float = 0.00045
        if currentGain < targetGain {
            currentGain = min(targetGain, currentGain + step)
        } else if currentGain > targetGain {
            currentGain = max(targetGain, currentGain - step)
        }

        let code = modeCode
        if code == 0 && currentGain <= 0.0001 {
            return 0
        }

        var raw: Float = 0
        switch code {
        case 1:
            // Pink Rain: Paul Kellet pink noise + delicate occasional soft raindrop taps
            let white = nextWhite()
            b0 = 0.99886 * b0 + white * 0.0555179
            b1 = 0.99332 * b1 + white * 0.0750759
            b2 = 0.96900 * b2 + white * 0.1538520
            b3 = 0.86650 * b3 + white * 0.3104856
            b4 = 0.55000 * b4 + white * 0.5329522
            b5 = -0.7616 * b5 - white * 0.0168980
            let pink = (b0 + b1 + b2 + b3 + b4 + b5 + b6 + white * 0.5362) * 0.032
            b6 = white * 0.115926

            // Sparse gentle droplet shimmer
            if rainDropEnv < 0.001 && white > 0.9992 {
                rainDropEnv = 0.08
                rainDropFreq = 720.0 + Double(abs(white)) * 520.0
                rainDropPhase = 0
            }
            var dropSample: Float = 0
            if rainDropEnv > 0.0005 {
                rainDropPhase += (2.0 * Double.pi * rainDropFreq) / sampleRate
                dropSample = Float(sin(rainDropPhase)) * rainDropEnv
                rainDropEnv *= 0.994
            }
            raw = pink + dropSample

        case 2:
            // Warm Brown Noise: cozy ADHD focus blanket
            let white = nextWhite()
            brownState = (brownState + (0.024 * white)) / 1.024
            if brownState > 1.0 { brownState = 1.0 }
            if brownState < -1.0 { brownState = -1.0 }
            raw = brownState * 0.36

        case 3:
            // Soft Lo-Fi Drone: warm Cmaj7/Fmaj9-inspired fifth + octave breathing pad + faint vinyl hush
            let twoPi = 2.0 * Double.pi
            lfoPhase += (twoPi * 0.14) / sampleRate
            if lfoPhase > twoPi { lfoPhase -= twoPi }
            let breath = 0.65 + 0.35 * sin(lfoPhase)

            phase1 += (twoPi * 130.81) / sampleRate // C3
            phase2 += (twoPi * 196.00) / sampleRate // G3
            phase3 += (twoPi * 246.94) / sampleRate // B3
            if phase1 > twoPi { phase1 -= twoPi }
            if phase2 > twoPi { phase2 -= twoPi }
            if phase3 > twoPi { phase3 -= twoPi }

            let pad = (sin(phase1) * 0.50 + sin(phase2) * 0.30 + sin(phase3) * 0.16) * breath
            let white = nextWhite()
            brownState = (brownState + (0.015 * white)) / 1.015
            raw = Float(pad) * 0.14 + brownState * 0.06

        default:
            raw = 0
        }

        return raw * currentGain
    }
}

/// Procedural tactile SFX & real-time ambient focus soundscape synthesizer (zero external audio files, respects .ambient).
final class SoundManager {
    static let shared = SoundManager()

    var isMuted: Bool {
        get { UserDefaults.standard.bool(forKey: "PulseBlock.soundMuted") }
        set {
            UserDefaults.standard.set(newValue, forKey: "PulseBlock.soundMuted")
            if newValue {
                dsp.targetGain = 0.0
                dsp.modeCode = 0
            } else if activeSoundscape != .off {
                applySoundscapeToDSP(activeSoundscape)
            }
        }
    }

    private(set) var activeSoundscape: SoundscapeType = .off

    private let engine = AVAudioEngine()
    private let playerNodes: [AVAudioPlayerNode]
    private var nextNodeIndex = 0
    private let audioFormat: AVAudioFormat
    private let dsp = AmbientSoundscapeDSP()
    private var sourceNode: AVAudioSourceNode?
    private var isEngineConfigured = false

    private init() {
        self.audioFormat = AVAudioFormat(standardFormatWithSampleRate: 44_100, channels: 1)!
        self.playerNodes = (0..<6).map { _ in AVAudioPlayerNode() }
        configureEngineIfNeeded()
    }

    private func configureEngineIfNeeded() {
        guard !isEngineConfigured else { return }

        #if os(iOS)
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? session.setActive(true)
        #endif

        for node in playerNodes {
            engine.attach(node)
            engine.connect(node, to: engine.mainMixerNode, format: audioFormat)
        }

        let capturedDSP = dsp
        let ambientNode = AVAudioSourceNode(format: audioFormat) { _, _, frameCount, audioBufferList -> OSStatus in
            let ablPointer = UnsafeMutableAudioBufferListPointer(audioBufferList)
            let frames = Int(frameCount)
            for frame in 0..<frames {
                let sample = capturedDSP.nextSample()
                for buffer in ablPointer {
                    if let data = buffer.mData {
                        let ptr = data.assumingMemoryBound(to: Float.self)
                        ptr[frame] = sample
                    }
                }
            }
            return noErr
        }
        sourceNode = ambientNode
        engine.attach(ambientNode)
        engine.connect(ambientNode, to: engine.mainMixerNode, format: audioFormat)

        engine.prepare()
        do {
            try engine.start()
            isEngineConfigured = true
        } catch {
            isEngineConfigured = false
        }
    }

    private func ensureRunning() -> Bool {
        guard !isMuted else { return false }
        if !isEngineConfigured {
            configureEngineIfNeeded()
        }
        if !engine.isRunning {
            try? engine.start()
        }
        return engine.isRunning
    }

    // MARK: - Ambient Focus Soundscapes

    func setSoundscape(_ type: SoundscapeType, playing: Bool) {
        activeSoundscape = playing ? type : .off
        guard !isMuted, playing, type != .off else {
            dsp.targetGain = 0.0
            dsp.modeCode = 0
            return
        }
        guard ensureRunning() else { return }
        applySoundscapeToDSP(type)
    }

    func stopSoundscape() {
        activeSoundscape = .off
        dsp.targetGain = 0.0
        dsp.modeCode = 0
    }

    private func applySoundscapeToDSP(_ type: SoundscapeType) {
        switch type {
        case .off:
            dsp.modeCode = 0
            dsp.targetGain = 0.0
        case .pinkRain:
            dsp.modeCode = 1
            dsp.targetGain = 0.85
        case .brownNoise:
            dsp.modeCode = 2
            dsp.targetGain = 0.90
        case .lofiDrone:
            dsp.modeCode = 3
            dsp.targetGain = 0.80
        }
    }

    // MARK: - Tactile Mechanical & Warm Chime SFX

    private func playTone(
        startFreq: Double,
        endFreq: Double,
        duration: Double,
        volume: Float = 0.16,
        harmonicMix: Double = 0.18,
        decayPower: Double = 2.0
    ) {
        guard ensureRunning() else { return }

        let sampleRate = audioFormat.sampleRate
        let frameCount = AVAudioFrameCount(max(1, Int(sampleRate * duration)))
        guard let buffer = AVAudioPCMBuffer(pcmFormat: audioFormat, frameCapacity: frameCount),
              let channelData = buffer.floatChannelData?[0] else {
            return
        }
        buffer.frameLength = frameCount

        var phase: Double = 0.0
        for i in 0..<Int(frameCount) {
            let t = Double(i) / Double(frameCount)
            let freq = startFreq + (endFreq - startFreq) * t
            phase += (2.0 * Double.pi * freq) / sampleRate

            let attack = min(1.0, t * 40.0)
            let decay = pow(1.0 - t, decayPower)
            let env = attack * decay

            let fundamental = sin(phase)
            let overtone = sin(phase * 2.0) * harmonicMix
            channelData[i] = Float((fundamental + overtone) * env) * volume
        }

        let node = playerNodes[nextNodeIndex]
        nextNodeIndex = (nextNodeIndex + 1) % playerNodes.count
        node.scheduleBuffer(buffer, at: nil, options: [], completionHandler: nil)
        if !node.isPlaying {
            node.play()
        }
    }

    /// Physical Braun/Leica-style mechanical rotary dial detent click.
    func playDialTick(major: Bool = false) {
        if major {
            playTone(startFreq: 1380, endFreq: 360, duration: 0.018, volume: 0.18, harmonicMix: 0.35, decayPower: 3.4)
        } else {
            playTone(startFreq: 1050, endFreq: 420, duration: 0.012, volume: 0.11, harmonicMix: 0.25, decayPower: 3.8)
        }
    }

    func playSoftTap() {
        playTone(startFreq: 480, endFreq: 640, duration: 0.045, volume: 0.11, harmonicMix: 0.12, decayPower: 2.2)
    }

    func playParkPop() {
        playTone(startFreq: 390, endFreq: 740, duration: 0.08, volume: 0.14, harmonicMix: 0.22, decayPower: 2.0)
    }

    func playIgnitionStart() {
        playTone(startFreq: 440, endFreq: 554.37, duration: 0.12, volume: 0.16, harmonicMix: 0.18, decayPower: 1.8)
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.07) { [weak self] in
            self?.playTone(startFreq: 659.25, endFreq: 659.25, duration: 0.18, volume: 0.15, harmonicMix: 0.15, decayPower: 1.6)
        }
    }

    func playGentleComplete() {
        let chord: [Double] = [392.00, 493.88, 587.33, 783.99]
        for (idx, freq) in chord.enumerated() {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(idx) * 0.10) { [weak self] in
                self?.playTone(startFreq: freq, endFreq: freq * 1.004, duration: 0.36, volume: 0.16, harmonicMix: 0.12, decayPower: 1.5)
            }
        }
    }
}
