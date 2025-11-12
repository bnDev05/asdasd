
import SwiftUI
import Combine

final class RecordsHistoryViewModel: ObservableObject {
    @Published var recordings: [Recording] = []
    @Published var selectedRecording: Recording?
    @Published var isPlaying = false
    @Published var currentTime: TimeInterval = 0
    @Published var duration: TimeInterval = 0
    @Published var volume: Float = 0.5
    
    private let playerManager = AudioPlayerManager.shared
    private let recordingStore = RecordingStore.shared
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        setupBindings()
    }
    
    private func setupBindings() {
        recordingStore.$recordings
            .assign(to: &$recordings)
        
        playerManager.$isPlaying
            .assign(to: &$isPlaying)
        
        playerManager.$currentTime
            .assign(to: &$currentTime)
        
        playerManager.$duration
            .assign(to: &$duration)
        
        playerManager.$currentRecording
            .assign(to: &$selectedRecording)
        
        playerManager.$volume
            .assign(to: &$volume)
    }
    
    func loadRecordings() {
        recordingStore.load()
    }
    
    func togglePlayback(for recording: Recording) {
        if selectedRecording?.id == recording.id {
            if isPlaying {
                playerManager.pausePlayback()
            } else {
                playerManager.resumePlayback()
            }
        } else {
            playerManager.playRecording(recording)
        }
    }
    
    func seek(to progress: Double) {
        let time = progress * duration
        playerManager.seek(to: time)
    }
    
    func setVolume(_ newVolume: Float) {
        playerManager.setVolume(newVolume)
    }
    
    func deleteRecording(_ recording: Recording) {
        playerManager.stopPlayback()
        recordingStore.deleteRecording(recording)
    }
    
    func shuffleRecordings() {
        recordingStore.shuffleRecordings()
    }
}
