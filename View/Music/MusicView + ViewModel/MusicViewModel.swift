import SwiftUI
import AVFoundation
import Combine

class MusicViewModel: NSObject, ObservableObject {
    @Published var isPlaying = false
    @Published var currentTime: Double = 0
    @Published var duration: Double = 0
    @Published var hasMusic = false
    @Published var selectedTrack: String?
    @Published var trackSinger: String = "Unknown".localized
    @Published var currentPreset: String = "Custom".localized
    @Published var equalizerValues: [String: Double] = [
        "32": 0,
        "64": 0,
        "200": 0,
        "500": 0,
        "1k": 0,
        "4k": 0,
        "16k": 0
    ]
    @Published var isAutoEnabled: Bool = false
    @Published var autoGain: Double = 0
    @Published var airplaySelected: Bool = false
    
    private var currentSongIndex: Int = 0
    private var cancellables = Set<AnyCancellable>()
    
    private var audioEngine: AVAudioEngine?
    private var audioPlayerNode: AVAudioPlayerNode?
    private var equalizerNode: AVAudioUnitEQ?
    private var audioFile: AVAudioFile?
    private var timer: Timer?
    private var audioFilePath: URL?
    private var nodeStartTime: Double = 0
    
    override init() {
        super.init()
        setupAudioEngine()
        
        SongsStore.shared.$songs
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.initializeFirstSongIfAvailable()
            }
            .store(in: &cancellables)
        
        initializeFirstSongIfAvailable()
    }
    
    private func setupAudioEngine() {
        let audioSession = AVAudioSession.sharedInstance()
        try? audioSession.setCategory(.playback, mode: .default, options: .duckOthers)
        try? audioSession.setActive(true)
        
        audioEngine = AVAudioEngine()
        audioPlayerNode = AVAudioPlayerNode()
        
        guard let engine = audioEngine, let playerNode = audioPlayerNode else { return }
        
        engine.attach(playerNode)
        
        equalizerNode = AVAudioUnitEQ(numberOfBands: 7)
        guard let eqNode = equalizerNode else { return }
        
        engine.attach(eqNode)
        
        engine.connect(playerNode, to: eqNode, format: nil)
        engine.connect(eqNode, to: engine.mainMixerNode, format: nil)
        
        let frequencies: [Float] = [32, 64, 200, 500, 1000, 4000, 16000]
        for (index, freq) in frequencies.enumerated() {
            if index < eqNode.bands.count {
                eqNode.bands[index].frequency = freq
                eqNode.bands[index].bandwidth = 1.0
                eqNode.bands[index].gain = 0
                eqNode.bands[index].bypass = false
            }
        }
        
        do {
            try engine.start()
            print("✅ Audio engine initialized")
        } catch {
            print("❌ Error starting audio engine: \(error)")
        }
    }
    
    func initializeFirstSongIfAvailable() {
        let songs = SongsStore.shared.songs

        guard let firstSong = songs.first else {
            print("⚠️ No songs available in store – disabling music state")
            hasMusic = false
            return
        }

        if let currentPath = audioFilePath {
            if let index = songs.firstIndex(where: { $0.url == currentPath }) {
                currentSongIndex = index
            } else {
                currentSongIndex = 0
            }
        } else {
            currentSongIndex = 0
        }

        let song = songs[currentSongIndex]
        print("🎵 Loading initial song: \(song.title) by \(song.artist)")
        load(url: song.url)
        hasMusic = true
    }

    
    func playPause() {
        guard hasMusic else { return }
        
        if isPlaying {
            pauseAudio()
        } else {
            startPlayback()
        }
    }
    
    private func startPlayback() {
        guard let playerNode = audioPlayerNode, let audioFile = audioFile else { return }
        
        if playerNode.isPlaying {
            return
        }
        
        do {
            let sampleRate = Double(audioFile.processingFormat.sampleRate)
            let startFrame = AVAudioFramePosition(currentTime * sampleRate)
            let frameCount = AVAudioFrameCount(audioFile.length - startFrame)
            
            guard frameCount > 0 else {
                print("⚠️ No frames left to play")
                return
            }
            
            playerNode.scheduleSegment(
                audioFile,
                startingFrame: startFrame,
                frameCount: frameCount,
                at: nil,
                completionHandler: nil
            )
            
            nodeStartTime = currentTime
            
            playerNode.play()
            isPlaying = true
            startTimer()
            print("✅ Playback started from \(String(format: "%.2f", currentTime))s")
        } catch {
            print("❌ Error starting playback: \(error)")
            isPlaying = false
        }
    }
    
    func pauseAudio() {
        guard let playerNode = audioPlayerNode else { return }
        playerNode.pause()
        isPlaying = false
        stopTimer()
        print("✅ Playback paused at \(String(format: "%.2f", currentTime))s")
    }
    
    func skipForward() {
        playNextSong()
    }
    
    func skipBackward() {
        playPreviousSong()
    }
    
    private func playNextSong(autoPlay: Bool = false) {
        let songs = SongsStore.shared.songs
        guard !songs.isEmpty else { return }
        
        let wasPlaying = isPlaying || autoPlay
        
        currentSongIndex = (currentSongIndex + 1) % songs.count
        
        let nextSong = songs[currentSongIndex]
        load(url: nextSong.url)
        
        if wasPlaying {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                self.startPlayback()
            }
        }
    }
    
    private func playPreviousSong() {
        let songs = SongsStore.shared.songs
        guard !songs.isEmpty else { return }
        
        let wasPlaying = isPlaying
        
        if currentTime > 3.0 {
            seek(to: 0)
            return
        }
        
        currentSongIndex = (currentSongIndex - 1 + songs.count) % songs.count
        
        let prevSong = songs[currentSongIndex]
        load(url: prevSong.url)
        
        if wasPlaying {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
                self.startPlayback()
            }
        }
    }
    
    func seek(to percentage: Double) {
        let newTime = (percentage / 100) * duration
        currentTime = max(0, min(newTime, duration))
        
        guard let playerNode = audioPlayerNode, let audioFile = audioFile else { return }
        
        let wasPlaying = playerNode.isPlaying
        
        playerNode.stop()
        stopTimer()
        isPlaying = false
        
        print("🔍 Seeking to \(String(format: "%.2f", currentTime))s (was playing: \(wasPlaying))")
        
        if wasPlaying {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.05) {
                self.startPlayback()
            }
        }
    }
    
    func updateEqualizerValue(for frequency: String, to value: Double) {
        equalizerValues[frequency] = value
        applyEQGain(frequency: frequency, gain: Float(value))
    }
    
    private func applyEQGain(frequency: String, gain: Float) {
        guard let eqNode = equalizerNode else { return }
        
        let bandIndex: Int
        switch frequency {
        case "32": bandIndex = 0
        case "64": bandIndex = 1
        case "200": bandIndex = 2
        case "500": bandIndex = 3
        case "1k": bandIndex = 4
        case "4k": bandIndex = 5
        case "16k": bandIndex = 6
        default: return
        }
        
        if bandIndex < eqNode.bands.count {
            eqNode.bands[bandIndex].gain = gain
        }
    }
    
    func resetEqualizer() {
        let frequencies = ["32", "64", "200", "500", "1k", "4k", "16k"]
        for freq in frequencies {
            equalizerValues[freq] = 0
            applyEQGain(frequency: freq, gain: 0)
        }
        autoGain = 0
        isAutoEnabled = false
        print("✅ Equalizer reset")
    }

    func toggleAuto() {
        isAutoEnabled.toggle()
        applyAutoGain(autoGain)
    }

    func applyAutoGain(_ value: Double) {
        autoGain = min(12, max(-12, value))
        guard let eqNode = equalizerNode else { return }
        if isAutoEnabled {
            for band in eqNode.bands {
                band.gain = Float(autoGain)
            }
            for key in equalizerValues.keys {
                equalizerValues[key] = autoGain
            }
        }
    }
    
    private func extractMetadata(from url: URL) {
        let asset = AVAsset(url: url)
        
        if let titleItem = asset.commonMetadata.first(where: { $0.commonKey == .commonKeyTitle }) {
            selectedTrack = titleItem.stringValue ?? "Unknown Song".localized
        } else {
            selectedTrack = url.deletingPathExtension().lastPathComponent
        }
        
        if let artistItem = asset.commonMetadata.first(where: { $0.commonKey == .commonKeyArtist }) {
            trackSinger = artistItem.stringValue ?? "unknown_artist".localized
        } else {
            trackSinger = "unknown_artist".localized
        }
    }
    
    func importMusic() {
        hasMusic = true
        isPlaying = false
        currentTime = 0
        stopTimer()
        loadAudioFile()
    }
    
    private func loadAudioFile() {
        guard let url = Bundle.main.url(forResource: "Jazz-Instrumental", withExtension: "mp3") else {
            print("❌ Audio file not found")
            return
        }
        
        audioFilePath = url
        
        guard let playerNode = audioPlayerNode else { return }
        
        do {
            let audioFile = try AVAudioFile(forReading: url)
            self.audioFile = audioFile
            
            let sampleRate = Double(audioFile.processingFormat.sampleRate)
            duration = Double(audioFile.length) / sampleRate
            currentTime = 0
            nodeStartTime = 0
            
            playerNode.stop()
            
            playerNode.scheduleFile(audioFile, at: nil)
            
            extractMetadata(from: url)
            
            print("✅ Audio file loaded - Duration: \(String(format: "%.2f", duration))s - \(selectedTrack ?? "Unknown") by \(trackSinger)")
            
        } catch {
            print("❌ Error loading audio: \(error)")
        }
    }

    func load(url: URL) {
        guard FileManager.default.fileExists(atPath: url.path) else {
            print("❌ Audio file not found at path: \(url.path)")
            hasMusic = false
            return
        }

        let accessGranted = url.startAccessingSecurityScopedResource()
        defer { if accessGranted { url.stopAccessingSecurityScopedResource() } }

        do {
            let attrs = try FileManager.default.attributesOfItem(atPath: url.path)
            if let size = attrs[.size] as? UInt64, size == 0 {
                print("❌ Audio file is empty (0 bytes): \(url.lastPathComponent)")
                hasMusic = false
                return
            }
        } catch {
            print("⚠️ Failed to read file attributes: \(error)")
        }

        do {
            let audioFile = try AVAudioFile(forReading: url)
            self.audioFile = audioFile
            self.audioFilePath = url

            let sampleRate = Double(audioFile.processingFormat.sampleRate)
            duration = Double(audioFile.length) / sampleRate
            currentTime = 0
            nodeStartTime = 0

            let songs = SongsStore.shared.songs
            if let index = songs.firstIndex(where: { $0.url == url }) {
                currentSongIndex = index
                let song = songs[index]
                selectedTrack = song.title
                trackSinger = song.artist
                print("🎵 Using stored metadata: \(song.title) by \(song.artist)")
            } else {
                currentSongIndex = 0
                // Fallback to extracting metadata if not found in store
                extractMetadata(from: url)
            }

            audioPlayerNode?.stop()
            audioEngine?.stop()
            audioEngine?.reset()

            if let audioEngine,
               let audioPlayerNode,
               let eqNode = equalizerNode {

                if !audioEngine.attachedNodes.contains(audioPlayerNode) {
                    audioEngine.attach(audioPlayerNode)
                }
                if !audioEngine.attachedNodes.contains(eqNode) {
                    audioEngine.attach(eqNode)
                }

                audioEngine.connect(audioPlayerNode, to: eqNode, format: audioFile.processingFormat)
                audioEngine.connect(eqNode, to: audioEngine.mainMixerNode, format: audioFile.processingFormat)

                try audioEngine.start()
            }

            audioPlayerNode?.scheduleFile(audioFile, at: nil)

            hasMusic = true
            isPlaying = false
            stopTimer()

            print("✅ Loaded external file successfully: \(url.lastPathComponent)")
 
        } catch {
            print("❌ Error loading external audio: \(error.localizedDescription)")
            hasMusic = false
        }
    }
    
    private func startTimer() {
        stopTimer()
        
        timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            
            if let playerNode = self.audioPlayerNode, playerNode.isPlaying {
                self.currentTime += 0.1
                
                // When song finishes, play next song automatically
                if self.currentTime >= self.duration {
                    print("🎵 Song finished, playing next...")
                    self.isPlaying = false
                    self.stopTimer()
                    self.playNextSong(autoPlay: true)
                }
            }
        }
    }
    
    private func stopTimer() {
        timer?.invalidate()
        timer = nil
    }
    
    func formatTime(_ seconds: Double) -> String {
        let mins = Int(seconds) / 60
        let secs = Int(seconds) % 60
        return String(format: "%02d:%02d", mins, secs)
    }
    
    func applyPreset(named name: String, values: [String: Double]) {
        print("🎚 Applying preset: \(name)")
        currentPreset = name
        for (freq, val) in values {
            updateEqualizerValue(for: freq, to: val)
        }
    }
    
    deinit {
        stopTimer()
        audioPlayerNode?.stop()
        try? audioEngine?.stop()
    }
}
