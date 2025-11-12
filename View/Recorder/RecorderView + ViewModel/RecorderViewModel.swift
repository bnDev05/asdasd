
import SwiftUI
import Combine
import AVFoundation

final class RecorderViewModel: ObservableObject {
    @Published var recorderStatus: Int = 0
    @Published var recordings: [Recording] = []
    @Published var isSavingRecording: Bool = false
    @Published var recordingName: String = "Record \(Int.random(in: 1...999))"
    @Published var audioLevels: [Float] = Array(repeating: 0, count: 32)
    @Published var recordingTime: TimeInterval = 0
    
    private let recorderManager = AudioRecorderManager.shared
    private let recordingStore = RecordingStore.shared
    private var cancellables = Set<AnyCancellable>()
    private var tempRecordingURL: URL?
    
    init() {
        setupBindings()
        loadRecordings()
    }
    
    private func setupBindings() {
        recorderManager.$isRecording
            .combineLatest(recorderManager.$isPaused)
            .sink { [weak self] isRecording, isPaused in
                if isRecording && !isPaused {
                    self?.recorderStatus = 1
                } else if isRecording && isPaused {
                    self?.recorderStatus = 2
                } else {
                    self?.recorderStatus = 0
                }
            }
            .store(in: &cancellables)
        
        recorderManager.$recordingTime
            .assign(to: &$recordingTime)
        
        recorderManager.$audioLevels
            .assign(to: &$audioLevels)
        
        recordingStore.$recordings
            .assign(to: &$recordings)
    }
    
    func toggleRecording() {
        switch recorderStatus {
        case 0:
            requestPermissionAndStartRecording()
        case 1:
            pauseRecording()
        case 2:
            resumeRecording()
        default:
            break
        }
    }
    
    private func requestPermissionAndStartRecording() {
        recorderManager.requestMicrophonePermission { [weak self] granted in
            if granted {
                self?.startRecording()
            } else {
                print("❌ Microphone permission denied")
            }
        }
    }
    
    private func startRecording() {
        recorderManager.startRecording()
    }
    
    private func pauseRecording() {
        recorderManager.pauseRecording()
    }
    
    private func resumeRecording() {
        recorderManager.resumeRecording()
    }
    
    func cancelRecording() {
        recorderManager.stopRecording()
        recorderManager.resetForNewRecording()
        isSavingRecording = false
        recordingName = "Record \(Int.random(in: 1...999))"
        tempRecordingURL = nil
    }
    
    func saveRecording() {
        guard let url = recorderManager.stopRecording() else {
            print("❌ Failed to stop recording - no URL returned")
            return
        }
        
        tempRecordingURL = url
        
         DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { [weak self] in
            self?.finalizeSaveRecording(url: url)
        }
    }
    
    private func finalizeSaveRecording(url: URL) {
         guard FileManager.default.fileExists(atPath: url.path) else {
            print("❌ Temp recording file does not exist at: \(url.path)")
            return
        }
        
        let fileSize = (try? FileManager.default.attributesOfItem(atPath: url.path)[.size] as? Int64) ?? 0
        print("✅ Temp file size: \(fileSize) bytes")
        
        guard fileSize > 0 else {
            print("❌ Recording file is empty")
            return
        }
        
         let recordingsFolder = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!.appendingPathComponent("Recordings")
        try? FileManager.default.createDirectory(at: recordingsFolder, withIntermediateDirectories: true)
        
        let finalURL = recordingsFolder.appendingPathComponent("\(recordingName).m4a")
        
         try? FileManager.default.removeItem(at: finalURL)
        
         do {
            try FileManager.default.moveItem(at: url, to: finalURL)
            print("✅ Recording moved to: \(finalURL.path)")
        } catch {
            print("❌ Failed to move recording: \(error)")
            return
        }
        
         guard FileManager.default.fileExists(atPath: finalURL.path) else {
            print("❌ Final recording file does not exist at: \(finalURL.path)")
            return
        }
        
         let recording = Recording(
            name: recordingName,
            filePath: finalURL.path,
            duration: recordingTime
        )
        recordingStore.addRecording(name: recording.name, filePath: recording.filePath, duration: recording.duration)
        
         recorderManager.resetForNewRecording()
        isSavingRecording = false
        recordingName = "Record \(Int.random(in: 1...999))"
        tempRecordingURL = nil
        
        print("✅ Recording saved successfully: \(recording.name) - Duration: \(recordingTime)s")
    }
    
    func loadRecordings() {
        recordingStore.load()
    }
    
    func formatTime(_ time: TimeInterval) -> String {
        recorderManager.formatTime(time)
    }
    
    func shuffleRecordings() {
        recordingStore.shuffleRecordings()
    }
}
