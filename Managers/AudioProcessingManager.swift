import Foundation
import AVFoundation
import Accelerate
import Combine

final class AudioProcessingManager: ObservableObject {
    static let shared = AudioProcessingManager()
    
    @Published var isSuperBoostEnabled = false
    @Published var isNoiseReductionEnabled = false
    @Published var isPhoneMicEnabled = false
    @Published var isHeadphoneMicEnabled = false
    @Published var isProcessingActive = false
    
    private var audioEngine: AVAudioEngine?
    private var superBoostNode: AVAudioUnitEQ?
    private var inputNode: AVAudioInputNode?
    
    // For noise reduction
    private var noiseGateThreshold: Float = -40.0 // dB
    private var noiseFloorEstimate: Float = 0.0
    private var adaptiveNoiseFloor: Float = 0.0
    
    private init() {
        setupAudioSession()
    }
    
    func stopAll() {
        guard let engine = audioEngine else { return }

        if engine.isRunning {
            // Remove mic taps
            inputNode?.removeTap(onBus: 0)

            engine.stop()
            engine.reset()
            isProcessingActive = false
            isSuperBoostEnabled = false
            isNoiseReductionEnabled = false
            isPhoneMicEnabled = false
            isHeadphoneMicEnabled = false

            do {
                let session = AVAudioSession.sharedInstance()
                try session.setActive(false, options: .notifyOthersOnDeactivation)
            } catch {
                print("⚠️ Could not deactivate session: \(error)")
            }

            print("🛑 Audio engine stopped due to tab switch")
        }
    }

    func resumeIfNeeded() {
        guard let engine = audioEngine else {
            setupAudioEngine()
            return
        }

        if !engine.isRunning {
            do {
                try engine.start()
                isProcessingActive = true
                print("🎧 Audio engine resumed successfully")
            } catch {
                print("❌ Error resuming audio: \(error)")
                isProcessingActive = false
            }
        } else {
            print("🎧 Audio engine already running")
        }
    }

    func configureForBackgroundMode() {
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.playAndRecord,
                                    mode: .default,
                                    options: [.allowBluetooth,
                                              .allowBluetoothA2DP,
                                              .mixWithOthers,
                                              .defaultToSpeaker])
            try session.setActive(true)
            print("✅ Configured background audio session — continuing mic + playback")
        } catch {
            print("❌ Couldn’t configure background audio session: \(error)")
        }

        // If engine somehow stopped (e.g., due to interruption), resume it
        if !(audioEngine?.isRunning ?? false) {
            resumeIfNeeded()
        }
    }
    
    private func setupAudioSession() {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.playAndRecord,
                                   mode: .default,
                                   options: [.allowBluetooth,
                                           .allowBluetoothA2DP,
                                           .defaultToSpeaker])
            
            try session.setPreferredIOBufferDuration(0.005)
            try session.setPreferredSampleRate(44100)
            
            try session.setActive(true)
            print("✅ Audio session configured successfully")
        } catch {
            print("❌ Error setting up audio session: \(error)")
        }
    }
    
    private func setupAudioEngine() {
        audioEngine?.stop()
        audioEngine = AVAudioEngine()
        guard let engine = audioEngine else { return }
        
        inputNode = engine.inputNode
        
        setupSuperBoostNode()
        setupNoiseReduction()
        
        connectAudioNodes()
        
        startAudioEngine()
    }
    
    private func setupSuperBoostNode() {
        superBoostNode = AVAudioUnitEQ(numberOfBands: 10)
        guard let superBoost = superBoostNode else { return }
        
        let frequencies: [Float] = [31, 62, 125, 250, 500, 1000, 2000, 4000, 8000, 16000]
        for (index, freq) in frequencies.enumerated() {
            if index < superBoost.bands.count {
                superBoost.bands[index].frequency = freq
                superBoost.bands[index].bandwidth = 1.0
                superBoost.bands[index].gain = 0
                superBoost.bands[index].bypass = !isSuperBoostEnabled
                superBoost.bands[index].filterType = .parametric
            }
        }
        
        audioEngine?.attach(superBoost)
    }
    
    private func setupNoiseReduction() {
        guard let input = inputNode else { return }
        
        let inputFormat = input.outputFormat(forBus: 0)
        
        // Install tap for noise reduction processing
        input.installTap(onBus: 0, bufferSize: 1024, format: inputFormat) { [weak self] (buffer, time) in
            guard let self = self, self.isNoiseReductionEnabled else { return }
            self.processNoiseReduction(buffer: buffer)
        }
    }
    
    private func processNoiseReduction(buffer: AVAudioPCMBuffer) {
        guard let channelData = buffer.floatChannelData else { return }
        
        let frameLength = Int(buffer.frameLength)
        let channelCount = Int(buffer.format.channelCount)
        
        for channel in 0..<channelCount {
            let samples = channelData[channel]
            
            // Calculate RMS (Root Mean Square) for noise floor estimation
            var rms: Float = 0.0
            vDSP_rmsqv(samples, 1, &rms, vDSP_Length(frameLength))
            
            // Convert to dB
            let rmsDb = 20 * log10(max(rms, 1e-10))
            
            // Adaptive noise floor estimation (slow attack, fast release)
            if rmsDb < adaptiveNoiseFloor || adaptiveNoiseFloor == 0 {
                adaptiveNoiseFloor = rmsDb * 0.9 + adaptiveNoiseFloor * 0.1
            } else {
                adaptiveNoiseFloor = rmsDb * 0.01 + adaptiveNoiseFloor * 0.99
            }
            
            // Noise gate: attenuate if below threshold
            let threshold = adaptiveNoiseFloor + 6.0 // 6dB above noise floor
            
            if rmsDb < threshold {
                // Apply smooth attenuation
                let attenuation = max(0.1, (rmsDb - adaptiveNoiseFloor) / 12.0) // Gradual reduction
                
                var gain = Float(attenuation)
                vDSP_vsmul(samples, 1, &gain, samples, 1, vDSP_Length(frameLength))
            }
            
            // High-pass filter to remove low-frequency rumble (< 80Hz)
            applyHighPassFilter(samples: samples, frameLength: frameLength, sampleRate: buffer.format.sampleRate)
        }
    }
    
    private func applyHighPassFilter(samples: UnsafeMutablePointer<Float>, frameLength: Int, sampleRate: Double) {
        // Simple high-pass filter implementation
        let cutoffFrequency: Float = 80.0 // Hz
        let rc = 1.0 / (2.0 * .pi * cutoffFrequency)
        let dt = 1.0 / Float(sampleRate)
        let alpha = rc / (rc + dt)
        
        var previousInput: Float = 0.0
        var previousOutput: Float = 0.0
        
        for i in 0..<frameLength {
            let currentInput = samples[i]
            let output = alpha * (previousOutput + currentInput - previousInput)
            samples[i] = output
            
            previousInput = currentInput
            previousOutput = output
        }
    }
    
    private func connectAudioNodes() {
        guard let engine = audioEngine,
              let superBoost = superBoostNode,
              let input = inputNode else { return }
        
        let inputFormat = input.outputFormat(forBus: 0)
        
        // Connect: Input -> SuperBoost -> Output
        engine.connect(input, to: superBoost, format: inputFormat)
        engine.connect(superBoost, to: engine.mainMixerNode, format: inputFormat)
        
        print("✅ Audio nodes connected successfully")
    }
    
    private func startAudioEngine() {
        guard let engine = audioEngine else { return }
        
        if !engine.isRunning {
            do {
                try engine.start()
                isProcessingActive = true
                print("✅ Audio engine started successfully")
            } catch {
                print("❌ Error starting audio engine: \(error)")
                isProcessingActive = false
            }
        }
    }
    
    func stopAudioEngine() {
        guard let engine = audioEngine else { return }
        
        if engine.isRunning {
            // Remove tap if exists
            inputNode?.removeTap(onBus: 0)
            
            engine.stop()
            isProcessingActive = false
            isPhoneMicEnabled = false
            isHeadphoneMicEnabled = false
            print("🛑 Audio engine stopped")
        }
    }
    
    func toggleSuperBoost() {
        isSuperBoostEnabled.toggle()
        applySuperBoost()
        print("🔊 Super Boost: \(isSuperBoostEnabled ? "ON" : "OFF")")
        
        if !isSuperBoostEnabled && !isNoiseReductionEnabled {
            stopAudioEngine()
            return
        }
        
        if isSuperBoostEnabled || isNoiseReductionEnabled {
            if isPhoneMicEnabled || isHeadphoneMicEnabled {
                reconfigureAudioSession(forPhoneMic: isPhoneMicEnabled)
                setupAudioEngine()
            }
        }
    }
    
    func toggleNoiseReduction() {
        isNoiseReductionEnabled.toggle()
        print("🎚️ Noise Reduction: \(isNoiseReductionEnabled ? "ON" : "OFF")")
        
        if !isSuperBoostEnabled && !isNoiseReductionEnabled {
            stopAudioEngine()
            return
        }
        
        if isSuperBoostEnabled || isNoiseReductionEnabled {
            if isPhoneMicEnabled || isHeadphoneMicEnabled {
                reconfigureAudioSession(forPhoneMic: isPhoneMicEnabled)
                setupAudioEngine()
            }
        }
    }
    
    func togglePhoneMic() {
        if isPhoneMicEnabled {
            isPhoneMicEnabled = false
            stopAudioEngine()
        } else {
            isPhoneMicEnabled = true
            isHeadphoneMicEnabled = false
            reconfigureAudioSession(forPhoneMic: true)
            setupAudioEngine()
        }
        print("📱 Phone Mic: \(isPhoneMicEnabled ? "ON" : "OFF")")
    }
    
    func toggleHeadphoneMic() {
        if isHeadphoneMicEnabled {
            isHeadphoneMicEnabled = false
            stopAudioEngine()
        } else {
            isHeadphoneMicEnabled = true
            isPhoneMicEnabled = false
            reconfigureAudioSession(forPhoneMic: false)
            setupAudioEngine()
        }
        print("🎧 Headphone Mic: \(isHeadphoneMicEnabled ? "ON" : "OFF")")
    }
    
    private func applySuperBoost() {
        guard let superBoost = superBoostNode else { return }
        
        if isSuperBoostEnabled {
            let gains: [Float] = [6, 7, 8, 9, 10, 11, 12, 12, 11, 10]
            for (index, gain) in gains.enumerated() {
                if index < superBoost.bands.count {
                    superBoost.bands[index].gain = gain
                    superBoost.bands[index].bypass = false
                }
            }
        } else {
            for band in superBoost.bands {
                band.gain = 0
                band.bypass = true
            }
        }
    }
    
    private func reconfigureAudioSession(forPhoneMic: Bool) {
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setActive(false, options: .notifyOthersOnDeactivation)
            
            if forPhoneMic {
                try session.setCategory(.playAndRecord,
                                       mode: .default,
                                       options: [.allowBluetooth, .allowBluetoothA2DP])
                
                if let builtInMic = session.availableInputs?.first(where: { $0.portType == .builtInMic }) {
                    try session.setPreferredInput(builtInMic)
                }
                
                if let headphones = session.currentRoute.outputs.first(where: {
                    $0.portType == .headphones || $0.portType == .bluetoothA2DP
                }) {
                    print("🎧 Using headphones for output: \(headphones.portName)")
                } else {
                    print("⚠️ No headphone output detected, using default route.")
                }
                
                print("📱 Switched to phone microphone (output remains in headphones)")
                
            } else {
                try session.setCategory(.playAndRecord,
                                       mode: .default,
                                       options: [.allowBluetooth, .allowBluetoothA2DP])
                
                if let bluetoothInput = session.availableInputs?.first(where: {
                    $0.portType == .bluetoothHFP || $0.portType == .bluetoothA2DP
                }) {
                    try session.setPreferredInput(bluetoothInput)
                }
                
                print("🎧 Switched to headset microphone")
            }
            
            try session.setActive(true)
            
        } catch {
            print("❌ Error reconfiguring audio session: \(error)")
        }
    }

    func handleAppDidEnterBackground() {
        print("📱 App entered background - audio continues")
    }
    
    func handleAppWillEnterForeground() {
        if !(audioEngine?.isRunning ?? true) {
            if isPhoneMicEnabled || isHeadphoneMicEnabled {
                setupAudioEngine()
            }
        }
        print("📱 App entered foreground")
    }
}
