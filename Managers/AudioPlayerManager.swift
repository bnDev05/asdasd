
import Foundation
import AVFoundation
import Combine

final class AudioPlayerManager: NSObject, ObservableObject {
    static let shared = AudioPlayerManager()
    
    @Published var isPlaying = false
    @Published var currentTime: TimeInterval = 0
    @Published var duration: TimeInterval = 0
    @Published var volume: Float = 0.5
    @Published var currentRecording: Recording?
    
    private var audioPlayer: AVAudioPlayer?
    private var timer: Timer?
    
    private override init() {
        super.init()
        setupAudioSession()
    }
    
    private func setupAudioSession() {
        do {
            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(.playback, mode: .default, options: [.defaultToSpeaker, .duckOthers])
            try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            print("❌ Failed to setup audio session: \(error)")
        }
    }
    
    func playRecording(_ recording: Recording) {
        if currentRecording?.id != recording.id {
            stopPlayback()
        }
        
        currentRecording = recording
        
        let fileExists = FileManager.default.fileExists(atPath: recording.url.path)
        print("📁 File check - Path: \(recording.url.path)")
        print("📁 File exists: \(fileExists)")
        
        guard fileExists else {
            print("❌ Recording file not found at: \(recording.url.path)")
            return
        }
        
        if let fileSize = try? FileManager.default.attributesOfItem(atPath: recording.url.path)[.size] as? Int64 {
            print("📊 File size: \(fileSize) bytes")
            if fileSize == 0 {
                print("❌ Recording file is empty (0 bytes)")
                return
            }
        }
        
        do {
            audioPlayer = try AVAudioPlayer(contentsOf: recording.url)
            
            guard let player = audioPlayer else {
                print("❌ Failed to create audio player instance")
                return
            }
            
            player.delegate = self
            player.volume = volume
            duration = player.duration
            currentTime = 0
            
            if !player.play() {
                print("❌ Failed to call play() on audio player")
                audioPlayer = nil
                return
            }
            
            isPlaying = true
            startTimer()
            
            print("✅ Playing recording: \(recording.name) - Duration: \(duration)s - File size: \(recording.fileSize) bytes")
        } catch let error as NSError {
            print("❌ Failed to create audio player: \(error)")
            print("❌ Error code: \(error.code)")
            print("❌ Error description: \(error.description)")
            print("❌ File path: \(recording.url.path)")
            
            if let audioData = try? Data(contentsOf: recording.url) {
                print("📊 Audio data size: \(audioData.count) bytes")
                
                let firstBytes = audioData.prefix(4)
                print("📊 First 4 bytes: \(firstBytes.map { String(format: "%02X", $0) }.joined(separator: " "))")
            }
            
            audioPlayer = nil
            return
        }
    }
    
    func pausePlayback() {
        audioPlayer?.pause()
        isPlaying = false
        stopTimer()
    }
    
    func resumePlayback() {
        audioPlayer?.play()
        isPlaying = true
        startTimer()
    }
    
    func stopPlayback() {
        audioPlayer?.stop()
        audioPlayer = nil
        isPlaying = false
        currentTime = 0
        duration = 0
        stopTimer()
        currentRecording = nil
    }
    
    func seek(to time: TimeInterval) {
        guard let player = audioPlayer else { return }
        player.currentTime = time
        currentTime = time
    }
    
    func setVolume(_ newVolume: Float) {
        volume = max(0, min(1, newVolume))
        audioPlayer?.volume = volume
    }
    
    private func startTimer() {
        stopTimer()
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            guard let self = self, let player = self.audioPlayer else { return }
            self.currentTime = player.currentTime
        }
    }
    
    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
    
    func formatTime(_ time: TimeInterval) -> String {
        let minutes = Int(time) / 60
        let seconds = Int(time) % 60
        return String(format: "%02d:%02d", minutes, seconds)
    }
}

extension AudioPlayerManager: AVAudioPlayerDelegate {
    func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
        isPlaying = false
        currentTime = 0
        stopTimer()
        print("✅ Playback finished")
    }
}
