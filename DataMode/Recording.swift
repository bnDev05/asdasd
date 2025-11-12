
import Foundation
import AVFoundation
import Combine

struct Recording: Identifiable, Codable, Equatable {
    let id: UUID
    var name: String
    var filePath: String
    var duration: TimeInterval
    var createdAt: Date
    var fileSize: Int64
    
    var url: URL { URL(fileURLWithPath: filePath) }
    
    init(name: String, filePath: String, duration: TimeInterval, createdAt: Date = Date()) {
        self.id = UUID()
        self.name = name
        self.filePath = filePath
        self.duration = duration
        self.createdAt = createdAt
        self.fileSize = 0
    }
}

final class RecordingStore: ObservableObject {
    static let shared = RecordingStore()
    
    @Published private(set) var recordings: [Recording] = []
    
    private let storageURL: URL
    private let recordingsFolderURL: URL
    
    private init() {
        let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first!
        recordingsFolderURL = docs.appendingPathComponent("Recordings", isDirectory: true)
        storageURL = docs.appendingPathComponent("recordings.json")
        try? FileManager.default.createDirectory(at: recordingsFolderURL, withIntermediateDirectories: true)
        load()
    }
    
    func load() {
        if let data = try? Data(contentsOf: storageURL) {
            if let decoded = try? JSONDecoder().decode([Recording].self, from: data) {
                recordings = decoded.sorted { $0.createdAt > $1.createdAt }
            }
        }
    }
    
    private func save() {
        if let data = try? JSONEncoder().encode(recordings) {
            try? data.write(to: storageURL, options: .atomic)
        }
    }
    
    @discardableResult
    func addRecording(name: String, filePath: String, duration: TimeInterval) -> Recording {
        let recording = Recording(name: name, filePath: filePath, duration: duration)
        recordings.insert(recording, at: 0)
        save()
        return recording
    }
    
    func deleteRecording(_ recording: Recording) {
        recordings.removeAll { $0.id == recording.id }
        try? FileManager.default.removeItem(atPath: recording.filePath)
        save()
    }
    
    func shuffleRecordings() {
        recordings.shuffle()
        save()
    }
}
