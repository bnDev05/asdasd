
import SwiftUI
import AVFoundation

final class AudioTestManager: NSObject {
    static let shared = AudioTestManager()
    private var audioPlayer: AVAudioPlayer?
    
    private override init() {
        super.init()
    }

    func playTone(for channel: String = "both", volume: Float) {
        guard let url = Bundle.main.url(forResource: "Jazz-Instrumental", withExtension: "mp3") else {
            print("❌ Tone file not found in bundle")
            return
        }
        do {
            let player = try AVAudioPlayer(contentsOf: url)
            player.volume = volume
            player.pan = (channel == "left") ? -1.0 : (channel == "right" ? 1.0 : 0.0)
            player.prepareToPlay()
            player.play()
            audioPlayer = player
        } catch {
            print("❌ Error playing tone: \(error)")
        }
    }
    
    func stopTone() {
        audioPlayer?.stop()
        audioPlayer = nil
    }
}
