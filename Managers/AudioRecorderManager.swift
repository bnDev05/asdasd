
import Foundation
import AVFoundation
import Combine

final class AudioRecorderManager: NSObject, ObservableObject {
    static let shared = AudioRecorderManager()
    
    @Published var isRecording = false
    @Published var isPaused = false
    @Published var recordingTime: TimeInterval = 0
    @Published var audioLevels: [Float] = Array(repeating: 0, count: 32)
    
    private var audioRecorder: AVAudioRecorder?
    private var timer: Timer?
    private var levelTimer: Timer?
    private var recordingStartTime: Date?
    private var pausedTime: TimeInterval = 0
    
    private override init() {
        super.init()
    }
    
    func requestMicrophonePermission(completion: @escaping (Bool) -> Void) {
        AVAudioSession.sharedInstance().requestRecordPermission { granted in
            DispatchQueue.main.async {
                completion(granted)
            }
        }
    }
    
    func startRecording() {
        guard !isRecording else { return }
        
        audioRecorder = nil
        
        configureAudioSession()
        
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        let recordingsPath = documentsPath.appendingPathComponent("Recordings")
        try? FileManager.default.createDirectory(at: recordingsPath, withIntermediateDirectories: true)
        
        let fileName = "temp_recording_\(UUID().uuidString).m4a"
        let fileURL = recordingsPath.appendingPathComponent(fileName)
        
        try? FileManager.default.removeItem(at: fileURL)
        
        let settings: [String: Any] = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 44100.0,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue,
            AVEncoderBitRateKey: 128000
        ]
        
        do {
            audioRecorder = try AVAudioRecorder(url: fileURL, settings: settings)
            guard let recorder = audioRecorder else {
                print("❌ Failed to initialize audio recorder")
                return
            }
            
            recorder.delegate = self
            recorder.isMeteringEnabled = true
            
            let recordingStarted = recorder.record()
            guard recordingStarted else {
                print("❌ Failed to start recording on AVAudioRecorder")
                audioRecorder = nil
                return
            }
            
            isRecording = true
            isPaused = false
            recordingTime = 0
            pausedTime = 0
            recordingStartTime = Date()
            audioLevels = Array(repeating: 0, count: 32)
            
            startTimer()
            startLevelTimer()
            
            print("✅ Recording started at: \(fileURL.path)")
        } catch {
            print("❌ Failed to start recording: \(error)")
            audioRecorder = nil
            isRecording = false
        }
    }
    
    func pauseRecording() {
        guard isRecording, !isPaused else { return }
        
        audioRecorder?.pause()
        isPaused = true
        pausedTime = recordingTime
        stopTimer()
        stopLevelTimer()
        audioLevels = Array(repeating: 0, count: 32)
        
        print("✅ Recording paused")
    }
    
    func resumeRecording() {
        guard isRecording, isPaused else { return }
        
        audioRecorder?.record()
        isPaused = false
        recordingStartTime = Date()
        
        startTimer()
        startLevelTimer()
        
        print("✅ Recording resumed")
    }
    
    func stopRecording() -> URL? {
        guard isRecording else { return nil }
        
        stopTimer()
        stopLevelTimer()
        
        audioRecorder?.stop()
        let recordedURL = audioRecorder?.url
        
        isRecording = false
        isPaused = false
        recordingTime = 0
        pausedTime = 0
        audioLevels = Array(repeating: 0, count: 32)
        
        if let url = recordedURL {
            print("✅ Recording stopped - File: \(url.path)")
        }
        
        audioRecorder = nil
        
        return recordedURL
    }
    
    func resetForNewRecording() {
        isRecording = false
        isPaused = false
        recordingTime = 0
        pausedTime = 0
        audioLevels = Array(repeating: 0, count: 32)
        stopTimer()
        stopLevelTimer()
        audioRecorder = nil
        recordingStartTime = nil
    }
    
    private func configureAudioSession() {
        let audioSession = AVAudioSession.sharedInstance()
        
        do {
            try audioSession.setActive(false, options: .notifyOthersOnDeactivation)
            
            Thread.sleep(forTimeInterval: 0.1)
            
            try audioSession.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker, .duckOthers])
            try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
            
            print("✅ Audio session configured")
        } catch {
            print("❌ Failed to configure audio session: \(error)")
        }
    }
    
    private func startTimer() {
        stopTimer()
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            if let startTime = self.recordingStartTime {
                self.recordingTime = self.pausedTime + Date().timeIntervalSince(startTime)
            }
        }
    }
    
    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
    
    private func startLevelTimer() {
        stopLevelTimer()
        levelTimer = Timer.scheduledTimer(withTimeInterval: 0.05, repeats: true) { [weak self] _ in
            guard let self = self, let recorder = self.audioRecorder, self.isRecording else { return }
            
            recorder.updateMeters()
            let averagePower = recorder.averagePower(forChannel: 0)
            let normalizedLevel = pow(10, averagePower / 20)
            
            DispatchQueue.main.async {
                self.updateAudioLevels(with: normalizedLevel)
            }
        }
    }
    
    private func stopLevelTimer() {
        levelTimer?.invalidate()
        levelTimer = nil
    }
    
    private func updateAudioLevels(with newLevel: Float) {
        audioLevels.removeFirst()
        audioLevels.append(max(0, min(1, newLevel)))
    }
    
    func formatTime(_ time: TimeInterval) -> String {
        let hours = Int(time) / 3600
        let minutes = Int(time) % 3600 / 60
        let seconds = Int(time) % 60
        
        if hours > 0 {
            return String(format: "%02d:%02d:%02d", hours, minutes, seconds)
        } else {
            return String(format: "%02d:%02d", minutes, seconds)
        }
    }
}

extension AudioRecorderManager: AVAudioRecorderDelegate {
    func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {
        if !flag {
            print("❌ Recording failed")
        }
    }
}
