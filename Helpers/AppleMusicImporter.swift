import Foundation
import MediaPlayer
import AVFoundation

class AppleMusicImporter {
    
    static func importSongs(_ items: [MPMediaItem], completion: @escaping (Int, Int) -> Void) {
        var successCount = 0
        var failCount = 0
        let totalCount = items.count
        
        DispatchQueue.global(qos: .userInitiated).async {
            for item in items {
                if self.importSong(item) {
                    successCount += 1
                } else {
                    failCount += 1
                }
            }
            
            DispatchQueue.main.async {
                completion(successCount, failCount)
            }
        }
    }
    
    private static func importSong(_ item: MPMediaItem) -> Bool {
        let title = item.title ?? "Unknown Song"
        let artist = item.artist ?? "Unknown Artist"
        
        guard let assetURL = item.safeAssetURL else {
            print("❌ Cannot import '\(title)' - Not downloaded locally or DRM protected")
            return false
        }
        
        print("🎵 Importing: \(title) by \(artist)")
        
        let asset = AVAsset(url: assetURL)
        guard asset.isPlayable else {
            print("❌ '\(title)' is not playable")
            return false
        }
        
        do {
            let filename = "\(UUID().uuidString).m4a"
            let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            let destinationURL = documentsPath.appendingPathComponent("Songs").appendingPathComponent(filename)
            
            try? FileManager.default.createDirectory(
                at: documentsPath.appendingPathComponent("Songs"),
                withIntermediateDirectories: true
            )
            
            let exportSession = AVAssetExportSession(asset: asset, presetName: AVAssetExportPresetAppleM4A)
            exportSession?.outputURL = destinationURL
            exportSession?.outputFileType = .m4a
            
            let semaphore = DispatchSemaphore(value: 0)
            var exportSuccess = false
            
            exportSession?.exportAsynchronously {
                if exportSession?.status == .completed {
                    do {
                        _ = try SongsStore.shared.addSong(
                            from: destinationURL,
                            suggestedTitle: title,
                            suggestedArtist: artist
                        )
                        exportSuccess = true
                        print("✅ Successfully imported '\(title)'")
                    } catch {
                        print("❌ Failed to add '\(title)' to store: \(error)")
                        try? FileManager.default.removeItem(at: destinationURL)
                    }
                } else {
                    print("❌ Export failed for '\(title)': \(exportSession?.error?.localizedDescription ?? "Unknown error")")
                }
                semaphore.signal()
            }
            
            semaphore.wait()
            return exportSuccess
            
        } catch {
            print("❌ Error importing '\(title)': \(error)")
            return false
        }
    }
}
